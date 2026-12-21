"""Fetch only reviewed artifacts, verify before reading archives or installing RPMs."""

import hashlib
import io
import json
from pathlib import Path
import subprocess
import urllib.request
import zipfile


def fetch(url, expected):
    with urllib.request.urlopen(url, timeout=120) as response:
        data = response.read()
    if hashlib.sha256(data).hexdigest() != expected:
        raise RuntimeError(f"SHA-256 mismatch: {url}")
    return data


def write(path, data, mode=0o644):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    path.chmod(mode)


lock = json.loads(Path("/ctx/build_files/external.json").read_text())
for name, key in lock["keys"].items():
    path = f"/usr/share/pki/rpm-gpg/niri-{name}.gpg"
    write(path, fetch(key["url"], key["sha256"]))
    subprocess.run(["rpm", "--import", path], check=True)

rpms = []
for name, digest in lock["wezterm"]["rpms"].items():
    filename = f'{name}-{lock["wezterm"]["version"]}.x86_64.rpm'
    path = f"/tmp/external/{filename}"
    write(path, fetch(lock["wezterm"]["base"] + filename, digest))
    rpms.append(path)
espanso = lock["espanso"]
path = "/tmp/external/espanso-wayland.rpm"
write(path, fetch(espanso["url"], espanso["sha256"]))
rpms.append(path)
subprocess.run(["rpmkeys", "--checksig", *rpms], check=True)
subprocess.run([
    "dnf5", "-y", "--repo=fedora", "--repo=updates",
    "--setopt=install_weak_deps=False", "--setopt=localpkg_gpgcheck=True",
    "install", *rpms,
], check=True)

yazi = lock["yazi"]
with zipfile.ZipFile(io.BytesIO(fetch(yazi["url"], yazi["sha256"]))) as archive:
    prefix = "yazi-x86_64-unknown-linux-gnu/"
    # Read exact members only; never extract arbitrary paths or symlinks.
    for binary in ("yazi", "ya"):
        write(f"/usr/bin/{binary}", archive.read(prefix + binary), 0o755)
    write("/usr/share/licenses/yazi/LICENSE", archive.read(prefix + "LICENSE"))
    for shell in ("bash", "fish", "zsh"):
        for binary in ("yazi", "ya"):
            member = f"_{binary}" if shell == "zsh" else f"{binary}.{shell}"
            directory = {
                "bash": "/usr/share/bash-completion/completions",
                "fish": "/usr/share/fish/vendor_completions.d",
                "zsh": "/usr/share/zsh/site-functions",
            }[shell]
            target = member if shell != "bash" else binary
            write(f"{directory}/{target}", archive.read(prefix + "completions/" + member))

kanata = lock["kanata"]
with zipfile.ZipFile(io.BytesIO(fetch(kanata["url"], kanata["sha256"]))) as archive:
    write("/usr/bin/kanata", archive.read("kanata_linux_x64"), 0o755)
write("/usr/share/licenses/kanata/LICENSE", fetch(kanata["license_url"], kanata["license_sha256"]))
write("/usr/share/fedora-atomic-niri/external.json", json.dumps(lock, indent=2).encode() + b"\n")
