# Scoped M3 source validation

M3 is still partial: this pass implements the approved external sources,
not the full application inventory. See [ADR 0007](decisions/0007.md).
No release, deployment or physical hardware validation is implied.

## Local container build

On 2026-12-20, `just build` at revision `d5b8338` succeeded using Fedora
45 amd64 base
`sha256:5d2fe31a798dbbaf40d70d5dba92da194b52fe92879f60a07a0fdd8e12cdcd79`.
This is newer than M2's base, as allowed by the moving major tag policy.
The locally built image digest was
`sha256:14b17fcb0fa6946b6e72b94477e498098d4ac7abf6aa6ac17c095aded521210b`.
Do not equate a rebuild or CI image with this VM input without checking digests.

- 823 RPMs; `output/rpms.txt` SHA-256
  `416b58eecdebbcbd4d501aae1d0a4618bd6ba908a5ada252519a20e348e80822`.
- UWSM 0.27.3, Yazi/Ya 26.9.1 and Kanata 1.13.0 are separately recorded.
- All four WezTerm RPMs passed hash and RPM signature checks.
- Strict bootc lint: 14 passed, one skipped.
- Software round-trips passed: H.264, H.265, VP9, AV1, AAC, Opus,
  Vorbis, MP3 and FLAC.
- GStreamer registered `avdec_h264`, `avdec_h265`, `avdec_aac`,
  `opusdec`, `vorbisdec`, `flacdec`, `vp9dec`, `dav1ddec`, `mpg123audiodec`.
  Registration alone is not end-to-end GStreamer playback.
- The installed i965 driver is present; freeworld Mesa uses its separate
  directory and ldconfig selection. GPU decode is not tested in containers.
- No Kanata unit, input udev rule or global VA-API override was installed.
- Kanata `--check --cfg-stdin` accepted a basic mapping and rejected a
  command-enabled mapping because this binary lacks the `cmd` feature.
  No input devices were opened.
- Meson and Ninja remain absent from the final image.

Commands:

```sh
just check
actionlint
just build
cat output/build.txt output/codecs.txt
cat output/external.json
```

The build exports external provenance and codec results alongside RPMs for
CI artifact collection. General SPDX completeness remains an M6 task.
Yazi's optional preview dependencies are not all installed; no SVG/PDF/image
preview or WezTerm visual compatibility claim is made.

## Pending validation

The owner approved a new disposable Btrfs disk and offline VM tests under the
same constrained installer exception. Boot/session results and stacked PR CI
evidence will be recorded after completion. Browser playback, actual input
remapping, host signature policy, reboot persistence, rollback and hardware
decode remain separate work. Existing M2 shutdown/SELinux findings remain open.
