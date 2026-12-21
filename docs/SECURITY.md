# Security

SELinux enforcing; package signature checks enabled. No credentials in image or repository. Least-privilege CI, SHA-pinned third-party actions, no secrets or publishing on untrusted PRs. Sign published digests with Cosign using a documented trust model; verify signatures and configure host verification. Keep Tailscale and Syncthing identities in persistent storage. Review uinput permissions for Kanata and ydotool; do not grant broad input access unnecessarily. Public artifacts must not contain personal data. Disk encryption is not required by the owner.

[ADR 0008](decisions/0008.md) records the owner's explicit acceptance of
Terra Espanso's `cap_dac_override=ep`. It bypasses normal filesystem DAC
(not SELinux), is broader than device access and must not be generalized
to other software. Espanso runs as the user, never as a root service.

Host pull-time enforcement is not yet configured in the image. The
[isolated guest trust test](FOUNDATION-VALIDATION.md#guest-pull-time-trust-test)
rejected an out-of-scope image and a wrong key, booted signed M1 and rolled back
to local M3. Production enforcement and a forward upgrade remain unverified.
