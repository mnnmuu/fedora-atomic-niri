# Post-M2 foundation validation

Tests on 2026-12-20 use the previously reviewed local scoped-M3 image:
`sha256:14b17fcb0fa6946b6e72b94477e498098d4ac7abf6aa6ac17c095aded521210b`
(revision `d5b8338`). This is not a newly published image or a claim that
the post-retarget CI image is binary-identical. See [CI evidence](M3-VALIDATION.md#post-m2-integration-review).

## Isolation

Separate QCOW2 overlays use the existing M3 raw disk as a read-only backing
file. Only the overlays and copied OVMF variables receive persistent writes;
the original disk, host partitions and image configuration are unchanged.
No installer exception was reused. Diagnostic units are supplied through
SMBIOS credentials. Guest logs, screenshots and credentials stay outside Git
in private directories under `/tmp/opencode`.

The desktop tests run offline. The separate trust VM uses QEMU user-mode
outbound networking, no forwarded ports and no host directory shares.
No signing key was used, publication approved, or physical hardware deployed.

## Desktop visual check

Niri's own screenshot action successfully captured the guest output; QEMU
`screendump` returned `no surface` with this SPICE GL setup. Screenshots
were transferred over a dedicated emulated serial port and inspected.

The first successful visual run showed a readable WezTerm Bash prompt,
keyboard-driven launch of Yazi in `/home/vmuser/fixtures`, its selected
`hello.txt` and the expected two-line text preview. This establishes basic
GUI rendering, keyboard input and text preview only. It does not establish
clipboard integration, font/icon completeness, SVG/PDF/image/video previews,
browser playback or physical GPU acceleration.

An initial second-boot capture failed because the collector raced fixture
cleanup and tried to read a removed screenshot. The harness ordering was
corrected; do not count that aborted run as a complete two-boot pass.
The second boot did independently verify persistent account, configuration,
`/var/lib` and home-file markers before the capture failure.

Initial visual evidence:
`/tmp/opencode/m3-foundation-pzsjqhfa/boot1-{wezterm,yazi}.png`.

## Persistent shutdown and reboot results

The corrected run at `/tmp/opencode/m3-foundation-3hgpxiw0` completed both
desktop boots, both login/logout cycles and both poweroffs with QEMU exit
status zero. The second boot verified the retained account/configuration,
home fixture and `/var/lib` marker, the exact M3 digest and SELinux enforcing.
Both boots' WezTerm and Yazi screenshots were inspected; the text preview
remained readable. The observer was restricted to the current boot's journal.

A separate offline check on the same overlay requested `systemctl reboot`
inside the guest, kept QEMU running across the reboot, then verified the
digest, SELinux enforcing, home/var markers and an additional reboot marker
before powering off. It printed `GUEST_REBOOT_PERSISTENCE_OK` and QEMU
exited zero. Evidence: `reboot.log` in the same private directory.

The busy `/etc` warning and SPICE teardown warnings persisted. These passes
establish the tested persistence and reboot behavior, not clean unmounts,
filesystem integrity under power loss, signature enforcement or rollback.

## Shutdown and SELinux investigation

- `/etc` is a writable Btrfs bind mount of the deployment's `etc` directory;
  its label is `etc_t`.
- Shutdown logs show an attempted read-only remount, followed by failure to
  unmount `/etc`. systemd moves it under `/run/shutdown/mounts/` and still
  reports one busy mount. This is not a clean-unmount result.
- `/sysroot/.bootc-aleph.json` is labeled `default_t`. The installed policy's
  `matchpathcon` also returns `default_t`; `restorecon -n -v` proposes no
  change. An ordinary relabel is therefore not an established fix.
- `bootupctl` reports BIOS and EFI components current and recognizes the
  aleph version. Its `bootupd_t` AVCs remain `permissive=1` despite global
  SELinux enforcing mode. No new permissive domain or allow rule was added.
- The deliberate `invalid_bootcinstall_testlabel_t` probe is separate from
  these file-access AVCs.

### Controlled shutdown tests

Offline QEMU snapshots of the same M3 disk used a separate diagnostic
serial port, SELinux enforcing, systemd 262.2-1.fc45 and glibc 2.44-3.fc45.
The following private evidence directories are under `/tmp/opencode`.

| Snapshot | Change before poweroff | Observed result |
|---|---|---|
| `probe-5qy1blvk` | Baseline with systemd debug logging | `/etc` busy; one mount left |
| `probe-5pm77uek` | Bind `/etc/ld.so.cache` onto itself | Busy mount followed the cache file; one mount left |
| `probe-_odrxql3` | Move cache aside in the disposable snapshot | systemd reported all filesystems detached |

These controls isolate the dynamic loader cache as a trigger. PID 1 mapped
a deleted cache at runtime, but that observation predates shutdown and does
not identify the final holder. The [systemd unmount diagnostic](https://github.com/systemd/systemd/blob/v262.2/src/shutdown/umount.c)
checks open file descriptors; it cannot rule out a memory mapping.
The warning also occurred on the base-only M1 VM. Keep the cache in the
image: Mesa freeworld ships `/etc/ld.so.conf.d/mesa-freeworld-lib64.conf`
and depends on loader selection. No cache removal or shutdown override
is proposed. A normal boot still needs a clean-unmount retest after a fix.

### Bootloader metadata labels

[Fedora 45 file contexts](https://github.com/fedora-selinux/selinux-policy/blob/f45/policy/modules/kernel/files.fc)
map the older `/sysroot/.aleph-version.json` to `root_t`. [Bootupd](https://github.com/coreos/bootupd/blob/main/src/aleph.rs)
reads `/sysroot/.bootc-aleph.json` instead. The [upstream domain policy](https://github.com/fedora-selinux/selinux-policy/blob/rawhide/policy/modules/contrib/bootupd.te)
includes root-file reads, boot-file management and a permissive `bootupd_t`.

In `probe-enhu2_13`, a read-only bind mount of a copy of the aleph file
labeled `root_t` exposed separate `bootupctl status` denials on
`/boot/bootupd-state.json`. Its actual `default_t` differs from the installed
policy's `boot_t`. `restorecon` reported a read-only filesystem in
`probe-e7rusxnd`; check labels even when the command exits successfully.
In `probe-x7mg32qr`, read-only copies with `root_t` for aleph and `boot_t`
for state allowed `bootupctl status` to report the expected aleph version
with no journal AVCs for that invocation's PID. Earlier boot-time AVCs
remained visible. This tests status reads only, with no bootloader writes.

Neither source file nor the image policy was changed. Follow up on the
missing Fedora context and installer labeling separately. Verify a fresh
installation and normal `bootloader-update.service` before calling this
fixed. Do not grant general `default_t` access or suppress warnings.

## Guest pull-time trust test

The installed image has no `/etc/containers/policy.json`; its vendor default
in `/usr/share/containers/policy.json` accepts generic images without
signatures. A Cosign verification run alone does not change this.

In a separate VM overlay only, the test installed a default-reject
`containers/image` policy, allowed only
`ghcr.io/mnnmuu/fedora-atomic-niri` with `sigstoreSigned`, the existing
`cosign.pub` and `matchRepository`, and enabled `use-sigstore-attachments`
for that repository. Digest references avoid relying on mutable tag identity.
These policy changes are **not installed in the project image or host**.

Initial run (shared serial console):

1. `bootc switch --enforce-container-sigpolicy --download-only
   quay.io/fedora/fedora-bootc:45` failed explicitly as rejected by policy.
   The test checked the policy rejection text and absence of a staged
   deployment, not just a nonzero exit.
2. Switching with enforcement to the already-published signed M1 digest
   (`sha256:1d61b485076b79cdccd523e9601fd417eee683d908c9161f8c29b31f68176f70`)
   began fetching missing layers but aborted with SIGABRT before staging.
3. A subsequent offline diagnostic boot confirmed the bootc coredump and
   unchanged M3 deployment, with `staged: null` and `rollback: null`.
   No signed-image boot or rollback was reached.

The failing command was:

```sh
bootc switch --enforce-container-sigpolicy --retain \
  ghcr.io/mnnmuu/fedora-atomic-niri@sha256:1d61b485076b79cdccd523e9601fd417eee683d908c9161f8c29b31f68176f70
```

Recorded versions: bootc `1.17.1-1.fc45`, bootupd `0.3.2-1.fc45`,
SELinux targeted policy `45.33-1.fc45`, containers-common `0.70.0-1.fc45`;
the coredump also lists ostree `2026.4-1.fc45` and glib2 `2.90.2-1.fc45`.
The unsymbolized backtrace does not establish the cause of the abort.
Private evidence: `/tmp/opencode/m3-trust-cs3ue8pq/{boot0,diagnostic}.log`.
Do not publish the core or complete guest logs without reviewing for private data.

### Crash diagnosis and successful retry

Fedora debuginfod supplied symbols for `/usr/bin/bootc` build ID
`b6de95c7102a4d12325589251e67353b9e4f936c`. Mapping the original core's
module offsets with `eu-addr2line` places `0xf99cb0` in Rust's stderr
printing path and `0x602de7` in `deploy::stage` at
[utils.rs:201](https://github.com/bootc-dev/bootc/blob/v1.17.1/crates/lib/src/utils.rs#L201),
an `eprint!` in the progress helper. The last visible download progress
therefore did not identify the crash site. A serial getty took over ttyS0
while the command was running. Loss of stderr is the leading explanation;
the original I/O error was not captured.

On a fresh overlay, move the test unit's stdout and stderr to a dedicated
`ttyS1`, leaving the boot console and getty on `ttyS0`. With
`RUST_BACKTRACE=full RUST_LOG=info`, the same enforced `--retain` switch
passed. Private evidence: `/tmp/opencode/m3-trust-q7bifqmd/test{0,1,2}.log`.
The out-of-scope pull failed by policy. The signed M1 digest staged and
booted with M3 listed as rollback. `bootc rollback` set `rollbackQueued`
to true; the next boot returned to the original M3 digest with M1 listed
as rollback. SELinux was enforcing at each boot.

A second fresh overlay repeated all three boots on `ttyS1` without extra
Rust logging. With an unrelated public key in the guest policy, the same
M1 digest failed with `cryptographic signature verification failed: invalid
signature` and no staged deployment. Restoring the project public key
allowed staging and booting M1, followed by rollback to the exact M3 digest.
Private evidence: `/tmp/opencode/m3-trust-rt11cy66/test{0,1,2}.log`.

This verifies a signed switch to an older published digest and rollback to
the pre-existing local deployment. It does not authenticate that unsigned
local deployment, exercise a forward upgrade to a newer signed release,
or configure production policy. Unsigned in-repository rejection remains
untested. No signature or publication settings were changed.

References checked against current upstream documentation and installed CLI help:

- [bootc security](https://github.com/bootc-dev/bootc/blob/main/docs/src/bootc-security.7.md)
- [bootc upgrades](https://github.com/bootc-dev/bootc/blob/main/docs/src/bootc-upgrades.7.md)
- [containers policy](https://github.com/containers/image/blob/main/docs/containers-policy.json.5.md)
- [registry signature discovery](https://github.com/containers/image/blob/main/docs/containers-registries.d.5.md)
