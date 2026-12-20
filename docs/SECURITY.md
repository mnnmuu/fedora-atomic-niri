# Security

SELinux enforcing; package signature checks enabled. No credentials in image or repository. Least-privilege CI, SHA-pinned third-party actions, no secrets or publishing on untrusted PRs. Sign published digests with Cosign using a documented trust model; verify signatures and configure host verification. Keep Tailscale and Syncthing identities in persistent storage. Review uinput permissions for Kanata and ydotool; do not grant broad input access unnecessarily. Public artifacts must not contain personal data. Disk encryption is not required by the owner.
