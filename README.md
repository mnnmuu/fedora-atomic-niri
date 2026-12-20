# Fedora Atomic Niri

Personal Fedora bootc desktop image. Public source and GHCR image; x86_64. AI-first maintenance.

**Status:** The [first signed testing image](docs/BOOTSTRAP.md#first-publication)
contains the official Fedora bootc base only. M2 is merged; its local build passed
[VM login, lock, unlock and logout tests](docs/VM.md#m2-results). The scoped M3
sources passed [local and post-retarget PR validation](docs/M3-VALIDATION.md);
the full package inventory is not complete.
[Persistent shutdown/reboot and basic WezTerm/Yazi checks](docs/FOUNDATION-VALIDATION.md)
passed locally. A VM also booted signed M1 and rolled back to local M3.
Production signature enforcement, forward upgrades and hardware remain untested.

Start with AGENTS.md and docs/PROJECT.md. See docs/ROADMAP.md and tasks/001-bootstrap.md for implementation. Package files are candidate manifests, not verified DNF inputs.

Run `just check` or `just build` on Linux x86_64. See [bootstrap instructions](docs/BOOTSTRAP.md)
for dependencies, CI, testing publication and digest verification.
See [VM testing](docs/VM.md) for the isolated M2 boot and session checks.
The [Universal Blue template](https://github.com/ublue-os/image-template) workflows
are retained inactive in `.github/template/` pending validation.
