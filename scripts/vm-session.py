"""Exercise a disposable Fedora desktop with QEMU keyboard input and guest logs."""

import base64
import json
import os
from pathlib import Path
import re
import secrets
import string
import subprocess
import sys
import tempfile
import time


def credential(name, text):
    encoded = base64.b64encode(text.encode()).decode()
    return ["-smbios", f"type=11,value=io.systemd.credential.binary:systemd.{name}={encoded}"]


def guest_units(password, digest):
    # No autologin. The temporary password only works inside this snapshot.
    hashed = subprocess.check_output(
        ["openssl", "passwd", "-6", "-stdin"], input=password, text=True
    ).strip().replace("$", "$$")
    setup = f"""[Unit]
ConditionPathExists=!/etc/initrd-release
Before=greetd.service
[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/bin/grep -qx 1 /sys/fs/selinux/enforce
ExecStart=/usr/bin/bash -o pipefail -c 'bootc status --json | jq -er .status.booted.image.imageDigest | grep -Fx {digest}'
ExecStart=/usr/sbin/useradd -m -p '{hashed}' vmuser
"""
    observer = """[Unit]
ConditionPathExists=!/etc/initrd-release
Before=greetd.service
[Service]
ExecStart=/usr/bin/journalctl -f -n 50 --no-pager -o cat
StandardOutput=tty
TTYPath=/dev/ttyS1
"""
    return (
        credential("extra-unit.vmuser.service", setup)
        + credential("extra-unit.observe.service", observer)
        + credential("unit-dropin.greetd.service", "[Unit]\nRequires=vmuser.service observe.service\n")
    )


def exercise(vm, journal, password):
    def command(name, **args):
        vm.stdin.write(json.dumps({"execute": name, "arguments": args}) + "\n")
        vm.stdin.flush()
        for line in vm.stdout:
            reply = json.loads(line)
            if "error" in reply:
                raise RuntimeError(reply["error"])
            if "return" in reply:
                return
        raise RuntimeError("QEMU exited before the test finished")

    def keys(sequence):
        for key in sequence:
            command("human-monitor-command", **{"command-line": f"sendkey {key} 50"})
            time.sleep(0.13)

    def expect(*events):
        # Independent processes may log in either order within a transition.
        missing = set(events)
        deadline = time.monotonic() + 45
        while time.monotonic() < deadline and vm.poll() is None:
            line = journal.readline()
            if not line:
                time.sleep(0.2)
                continue
            if not line.endswith(b"\n"):
                journal.seek(-len(line), 1)
                time.sleep(0.2)
                continue
            if b"import environment shell exited" in line:
                raise RuntimeError("Niri environment import failed")
            for event in events:
                if event not in missing or event.encode() not in line:
                    continue
                print("Observed:", event, flush=True)
                missing.remove(event)
            if not missing:
                return
        raise RuntimeError(f"Missing guest events: {missing}")

    command("qmp_capabilities")
    greeter = "pam_unix(greetd-greeter:session): session opened"
    expect(greeter)
    for attempt in range(2):
        time.sleep(2)  # PAM opens before tuigreet starts reading the keyboard.
        keys([*"vmuser", "ret"])
        time.sleep(1)
        keys([*password, "ret"])
        expect(
            "pam_unix(greetd:session): session opened for user vmuser",
            'Loading plugin "/usr/share/uwsm/plugins/niri_session.sh"',
            "putting output Virtual-1",
            "Started wayland-wm@niri.desktop.service",
            "Reached target graphical-session.target",
        )
        if attempt == 0:
            keys(["meta_l-alt-l"])
            expect(" locking session", "Started app-niri-swaylock-")
            time.sleep(1)
            keys([*password, "ret"])
            expect(" unlocking session")
        keys(["meta_l-shift-e"])
        expect(
            "Stopped wayland-wm@niri.desktop.service",
            "pam_unix(greetd:session): session closed for user vmuser",
            greeter,
        )
    command("system_powerdown")


def main():
    disk = Path(sys.argv[1]).absolute()
    digest = sys.argv[2]
    if os.geteuid() == 0 or not disk.is_file() or disk.is_symlink() or "," in str(disk):
        sys.exit("Use a regular raw disk file as an unprivileged user")
    if not re.fullmatch(r"sha256:[0-9a-f]{64}", digest):
        sys.exit("Invalid image digest")
    code = os.getenv("OVMF_CODE", "/usr/share/qemu/ovmf-x86_64-4m-code.bin")
    nvram = os.getenv("OVMF_VARS", "/usr/share/qemu/ovmf-x86_64-4m-vars.bin")
    if any("," in path or not Path(path).is_file() for path in (code, nvram)):
        sys.exit("Set OVMF_CODE and OVMF_VARS to matching raw firmware files")
    os.umask(0o077)
    work = Path(tempfile.mkdtemp(prefix="session-", dir=disk.parent))
    print("Private guest logs:", work, flush=True)
    password = "".join(secrets.choice(string.ascii_lowercase) for _ in range(24))
    args = [
        "qemu-system-x86_64", "-machine", "q35,accel=kvm", "-cpu", "host",
        "-smp", "2", "-m", "3072", "-nic", "none", "-no-reboot",
        # Keep SPICE local to the private work directory; no TCP listener.
        "-display", "none", "-spice", "unix=on,addr=display.sock,gl=on",
        "-vga", "none", "-device", "virtio-vga-gl",
        "-monitor", "none", "-qmp", "stdio", "-serial", "file:boot.log",
        "-serial", "file:journal.log",
        "-drive", f"if=virtio,format=raw,snapshot=on,file={disk}",
        "-drive", f"if=pflash,format=raw,readonly=on,file={code}",
        "-drive", f"if=pflash,format=raw,snapshot=on,file={nvram}",
    ] + guest_units(password, digest)
    with (work / "journal.log").open("w+b") as journal:
        vm = subprocess.Popen(args, cwd=work, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        try:
            exercise(vm, journal, password)
            status = vm.wait(timeout=60)
            if status:
                raise RuntimeError(f"QEMU exited with status {status} during shutdown")
        except subprocess.TimeoutExpired:
            sys.exit("VM shutdown timed out")
        finally:
            if vm.poll() is None:
                vm.terminate()
                vm.wait()
    print("VM_SESSION_OK")


if __name__ == "__main__":
    main()
