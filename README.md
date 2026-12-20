# Fedora Atomic Niri

Personal Fedora bootc desktop image. Public source and GHCR image; x86_64. AI-first maintenance.

**Status:** M1 complete. The [first signed testing image](docs/BOOTSTRAP.md#first-publication)
contains the official Fedora bootc base only. Its offline VM boot passed.
Desktop login, host signature
enforcement, rollback and hardware remain untested.

Start with AGENTS.md and docs/PROJECT.md. See docs/ROADMAP.md and tasks/001-bootstrap.md for implementation. Package files are candidate manifests, not verified DNF inputs.

Run `just check` or `just build` on Linux x86_64. See [bootstrap instructions](docs/BOOTSTRAP.md)
for dependencies, CI, testing publication and digest verification.
See [VM testing](docs/VM.md) for the isolated M2 boot check.
The [Universal Blue template](https://github.com/ublue-os/image-template) workflows
are retained inactive in `.github/template/` pending validation.
