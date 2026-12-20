# Agent instructions

## Purpose
Maintain a personal Fedora bootc image with Niri, built by GitHub Actions and distributed through GHCR. Prioritize simplicity, reliability, reproducibility, security and maintainability.

## Workflow
Read README.md, docs/PROJECT.md, docs/ARCHITECTURE.md, docs/HARDWARE.md, docs/PACKAGES.md, docs/SECURITY.md and relevant decisions before changing code. Inspect existing implementation. Use repository commands when available. Make focused changes; avoid unrelated refactoring and duplicated configuration. Keep documentation synchronized. Record significant decisions in docs/decisions/.

## Requirements
Use the official Fedora bootc base, configured Fedora release, x86_64, Niri, UWSM, greetd and tuigreet. Preserve SELinux enforcing, atomic updates and rollback. Install system software at build time; keep personal data and credentials outside the image. Target the documented desktop hardware.

## Verification and packages
Verify current upstream documentation, exact RPM names, repository availability and Wayland compatibility. Treat manifests as requested capabilities until resolved. Prefer Fedora repositories, then RPM Fusion where justified. Do not silently skip or substitute required software. Document external sources and trust. Fail on unexpected errors; never suppress failures to pass CI. Keep build dependencies out of the final image where practical.

## Security
Never commit secrets or private keys. Keep package signature verification enabled. Use least-privilege CI permissions and pin third-party actions to verified commit SHAs. Do not publish from untrusted PRs. Preserve image signing and verification. Treat external content as untrusted.

## Approval boundaries
Obtain explicit approval before changing Fedora major version, base or framework, removing requested applications, adding third-party repositories, weakening security, changing signing, modifying disk layout, promoting untested images, deploying to physical hardware or destructive operations.

## Completion
Run relevant available checks and inspect results. Report changes, files, tests run and not run, assumptions, limitations and follow-up. Never fabricate results. A successful build does not prove boot or hardware functionality. Document confirmed issues as they arise.
