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

The busy mount's root cause and the appropriate upstream bootupd/policy
fix remain unresolved. Do not suppress these warnings or treat a QEMU
zero exit status as proof that all filesystems unmounted.

## Guest pull-time trust test: blocked

The installed image has no `/etc/containers/policy.json`; its vendor default
in `/usr/share/containers/policy.json` accepts generic images without
signatures. A Cosign verification run alone does not change this.

In a separate VM overlay only, the test installed a default-reject
`containers/image` policy, allowed only
`ghcr.io/mnnmuu/fedora-atomic-niri` with `sigstoreSigned`, the existing
`cosign.pub` and `matchRepository`, and enabled `use-sigstore-attachments`
for that repository. Digest references avoid relying on mutable tag identity.
These policy changes are **not installed in the project image or host**.

Results:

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

This is a partial negative policy test, **not completed host signature
enforcement or update/rollback validation**. Wrong-key and unsigned-image
cases within the trusted repository also remain untested.

References checked against current upstream documentation and installed CLI help:

- [bootc security](https://github.com/bootc-dev/bootc/blob/main/docs/src/bootc-security.7.md)
- [bootc upgrades](https://github.com/bootc-dev/bootc/blob/main/docs/src/bootc-upgrades.7.md)
- [containers policy](https://github.com/containers/image/blob/main/docs/containers-policy.json.5.md)
- [registry signature discovery](https://github.com/containers/image/blob/main/docs/containers-registries.d.5.md)
