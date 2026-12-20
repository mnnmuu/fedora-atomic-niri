# Architecture

Use the Universal Blue image template with the official Fedora bootc base, subject to compatibility verification. Pin the Fedora major version in one authoritative location. Build with DNF and a Containerfile; publish via GitHub Actions to GHCR. Keep system defaults in system_files/ and build logic in build_files/ following the template conventions. Use Justfile as the task interface. Niri session via UWSM and greetd/tuigreet; validate PAM, keyring, portals, audio and service activation. Keep user data persistent and outside the image.

Build on PRs (no publication), main, manual dispatch and daily schedule. Publish signed testing images; promote tested digests to stable with user approval. Record commit, base digest, RPM inventory and SBOM. Do not assume a signature alone enforces verification on the host. Verify host policy separately. Use bootc-image-builder for installation media after boot testing.
