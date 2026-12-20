# M2: offline boot check

For post-M2 persistent-overlay diagnostics and the blocked signature/update
test, see [foundation validation](FOUNDATION-VALIDATION.md). The snapshot
commands below remain the original M1/M2 tests, not persistence checks.

Use a non-root x86_64 account with KVM, rootless Podman, QEMU, OVMF,
virtiofsd, Bash, Just and Cosign. Allow 4 GiB guest RAM during installation
and room for a 24 GiB sparse disk under the user's cache. No libvirt domain,
host partition, forwarded port, guest password or physical device is needed.

## Prepare a fresh VM disk

The owner approved [bcvk 0.22.0](https://github.com/bootc-dev/bcvk/releases/tag/v0.22.0)
for temporary M1 and M2 installers only. Its [ephemeral boot](https://github.com/bootc-dev/bcvk/blob/v0.22.0/crates/kit/src/run_ephemeral.rs)
uses `selinux=0` and relaxes confinement of a rootless Podman helper. The
helper uses host virtualization binaries and exposes local image storage
read-only to the installer. Only run this with the verified publication
or a reviewed local build of this project.
Never use this installer guest to assess runtime SELinux or boot success.

Run in Bash from the checkout. The checksum pins the upstream release
asset using GitHub release metadata; this trusts the publisher and GitHub.

```bash
set -euo pipefail
umask 077
vm=$(mktemp -d "$HOME/.cache/niri-vm.XXXXXXXX")
echo "$vm"
curl -fLsS https://github.com/bootc-dev/bcvk/releases/download/v0.22.0/bcvk-x86_64-unknown-linux-gnu.tar.gz -o "$vm/bcvk.tar.gz"
echo "eb72198c0d36fab75bfcadbb6794a87afa6f496a4da6b1b34d27728243fa6474  $vm/bcvk.tar.gz" | sha256sum -c -
tar -C "$vm" -xzf "$vm/bcvk.tar.gz" bcvk-x86_64-unknown-linux-gnu
```

In that shell, run the [first publication verification](BOOTSTRAP.md#first-publication)
to set `ref` and authenticate it. Then:

```bash
test "$(podman info --format '{{.Host.Security.Rootless}}')" = true
podman pull "$ref"
local_image="localhost/fedora-atomic-niri:vm-${vm##*.}"
podman tag "$ref" "$local_image"
test "$(podman image inspect --format '{{.Digest}}' "$local_image")" = "${ref##*@}"
"$vm/bcvk-x86_64-unknown-linux-gnu" to-disk --filesystem btrfs \
  --disk-size 24G --memory 4G --vcpus 2 --karg console=ttyS0 \
  "$local_image" "$vm/disk.raw"
```

Direct digest installation failed because the installer's container copy
needed to change layer representation. The temporary local tag above
identifies the verified input. The installed deployment has a local origin;
the check requires its digest to match the signed manifest. This test cannot
validate registry updates or trust policy. Keep the disk and serial logs outside Git.

## Boot separately

```bash
just vm-smoke "$vm/disk.raw" "${ref##*@}"
```

The defaults use openSUSE's raw OVMF firmware pair. Override `OVMF_CODE`
and `OVMF_VARS` together for other distributions. QEMU runs offline with
snapshot writes to both disk and firmware variables. A temporary systemd
unit injected via [SMBIOS](https://systemd.io/CREDENTIALS/) checks the
installed deployment. Inspect the printed serial log on failure.

## Evidence and limitations (2026-12-20)

The first signed image reached `multi-user.target` on QEMU 11.1.3/KVM
with UEFI, kernel `7.3.9-300.fc45.x86_64` and SELinux enforcing.
`/` was an overlay; the backing `/sysroot` was Btrfs on `/dev/vda3`.
`bootc status` reported the expected digest and the check printed
`VM_SMOKE_OK`. A second run with an all-zero digest failed as expected.

The journal on serial showed `chcon` denials for
`invalid_bootcinstall_testlabel_t` during bootc's deliberate `test_install_t`
capability probe. No policy exception was added. Shutdown repeatedly reported
`/etc` busy before powering off. Investigate before relying on persistent
shutdown or rollback. Snapshot writes are discarded; persistence, Secure Boot,
graphical login and session lifecycle were not tested.

## M2: local Niri test

Use the fresh `$vm` directory and checked bcvk tool from the first block
above. Skip the M1 registry and installation commands. Work from a clean
reviewed checkout. Local test builds are unsigned and must stay local.

```bash
test "$(podman info --format '{{.Host.Security.Rootless}}')" = true
just build
local_image="localhost/fedora-atomic-niri:vm-${vm##*.}"
podman tag localhost/fedora-atomic-niri:testing "$local_image"
digest=$(podman image inspect --format '{{.Digest}}' "$local_image")
"$vm/bcvk-x86_64-unknown-linux-gnu" to-disk --filesystem btrfs \
  --disk-size 24G --memory 4G --vcpus 2 --karg console=ttyS0 \
  "$local_image" "$vm/desktop.raw"
just vm-smoke "$vm/desktop.raw" "$digest"
just vm-session "$vm/desktop.raw" "$digest"
```

The session test uses Python 3, OpenSSL, QEMU with SPICE GL on a private
Unix socket, `virtio-vga-gl` and an accessible host render node. No TCP
listener or display client is required. Plain VirtIO without GL started Niri but
left no usable display because Niri skipped software EGL. No driver overrides
are applied. Snapshot mode discards writes, including a temporary unprivileged
account. A transient unit checks SELinux and the deployment digest before
creating the account. The test sends a random password through the emulated
keyboard and checks guest journal messages, not pixels. Keep logs private.

Expected sequence: PAM login on tty1 via tuigreet, UWSM Niri plugin,
`Virtual-1` output, graphical session, **Super+Alt+L** to lock, PAM unlock,
**Super+Shift+E** to stop UWSM, greeter return, second login and logout.
The fallback `/etc/niri/config.kdl` also binds **Super+Q** to close and
**Super+O** to overview. User config takes precedence. No terminal, launcher,
panel, automatic idle lock or personal defaults are configured at this stage.

## M2 results

On 2026-12-20, local revision `32cbfe9` produced
`sha256:9234c940bb196160b6d3937ac00fbccf289a6f45d70c3623389a0bdbf8debf1f`
with 694 RPMs and UWSM 0.27.3. Strict bootc lint passed 14 checks and
skipped one. `vm-smoke` confirmed this digest, Btrfs `/sysroot` and
SELinux enforcing. `vm-session` observed both login/logout cycles, Niri's
virtual output and the lock/unlock sequence. Adding `dbus-tools` resolved
the environment import failure observed on the preceding build.

Open issues:

- QEMU 11.1.3 with `egl-headless` exited with SIGSEGV at shutdown,
  reproducible with an empty paused VM. SPICE GL exited successfully but
  logged surface teardown warnings. The test checks QEMU's exit status.
- The `/etc` shutdown warning from M1 persisted. The guest also logged
  `bootupctl` AVCs for `/sysroot/.bootc-aleph.json` (`default_t`,
  `permissive=1` for `bootupd_t` despite global enforcing mode). Investigate
  before testing updates. No policy or labeling exception was added.
- These journal checks depend on the tested versions' log wording. They
  do not assess visual quality, security against lock bypass, suspend,
  persistent changes, keyring, portals, audio or physical GPUs.
