# Security

SELinux enforcing; package signature checks enabled. No credentials in image or repository. Least-privilege CI, SHA-pinned third-party actions, no secrets or publishing on untrusted PRs. Sign published digests with Cosign using a documented trust model; verify signatures and configure host verification. Keep Tailscale and Syncthing identities in persistent storage. Review uinput permissions for Kanata and ydotool; do not grant broad input access unnecessarily. Public artifacts must not contain personal data. Disk encryption is not required by the owner.

Host pull-time enforcement is not yet configured in the image. The
[isolated guest trust test](FOUNDATION-VALIDATION.md#guest-pull-time-trust-test-blocked)
rejected an out-of-scope image, but the signed-image switch aborted before
staging; update/rollback validation remains blocked. Do not treat CI signing
or the partial negative test as completed host enforcement.
