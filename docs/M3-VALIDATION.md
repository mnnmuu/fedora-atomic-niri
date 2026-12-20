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

## VM and CI evidence

The owner approved a new disposable Btrfs disk and offline VM tests under the
same constrained installer exception. The image digest above passed
`just vm-smoke` and `just vm-session`: SELinux enforcing, Btrfs sysroot,
expected bootc deployment, two PAM login/logout cycles, UWSM/Niri with
`Virtual-1`, manual swaylock lock/unlock and successful QEMU exit.
SPICE surface teardown warnings, busy `/etc` at shutdown and the previously
documented bootupctl labeling AVCs persisted. No security exception was added.

[Stacked PR #4](https://github.com/mnnmuu/fedora-atomic-niri/pull/4)
[CI run 50642019080](https://github.com/mnnmuu/fedora-atomic-niri/actions/runs/50642019080)
passed in 3m20s at head `e1f102d`, test merge `10e3dee`.
The downloaded 823-RPM inventory hash, base digest, external-source manifest
and all codec results matched the local records. This does not prove binary
identity with the VM image. Only read-only validation ran; publication was
skipped. The SPDX 2.3 file had 6,251 entries but did not identify UWSM,
Yazi or Kanata as standalone packages; keep the supplemental provenance.

Browser playback, actual input remapping, WezTerm GUI/Yazi previews,
host signature policy, reboot persistence, rollback and hardware decode
remain separate work. M3's full inventory is not complete.

## Post-M2 integration review

After the owner merged M2 through PR #3, PR #4 was retargeted to `main`.
Merge commit `4c5dcf1` reconciled the squash-merge ancestry without changing
the previous M3 head's tracked file contents. No history rewrite, PR merge,
publication approval or signing change was performed.

[CI run 50645744260](https://github.com/mnnmuu/fedora-atomic-niri/actions/runs/50645744260)
passed in 2m45s at head `4c5dcf1`, test merge
`4debea1918c0a119a4213b4532ec3b88db6d27af`. Publication was skipped.
Downloaded build records matched the previously recorded base digest,
823-RPM inventory hash, external manifest and all codec results. This is
not evidence of binary identity with the VM input.

Local `just check`, `actionlint` and `git diff --check` passed. Nine cached
external inputs matched the manifest's SHA-256 pins; this did not recheck
current upstream availability. Review confirmed exact ZIP-member reads,
mandatory RPM signatures, `localpkg_gpgcheck=True`, disabled-by-default
allowlisted RPM Fusion Free repositories and unchanged CI publication gates.

See the [foundation follow-up](FOUNDATION-VALIDATION.md) for persistent-VM
diagnostics and the blocked guest pull-time trust/update test. Publication
remains unapproved.
