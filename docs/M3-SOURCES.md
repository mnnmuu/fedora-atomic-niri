# M3 external-source investigation

Research snapshot, 2026-12-20. Subsequent owner approval and implementation
scope are recorded in [ADR 0007](decisions/0007.md).
No repository was enabled, package installed, service activated or device
permission changed. M2 remains in draft PR #3. Versions below are observations,
not install inputs. Revalidate metadata and transactions before implementation.

## Findings and recommendations

| Requirement | Verified option | Recommendation needing approval |
|---|---|---|
| WezTerm | Upstream COPR has Fedora 45 x86_64 RPMs | Use narrowly scoped, signed COPR packages pinned to a reviewed build |
| Yazi | Community COPR and official release binaries | Prefer a pinned official release archive to avoid another repository; include `yazi` and `ya` |
| Kanata | Official v1.13.0 Linux release binaries | Pin ordinary non-command-enabled binary; install inactive until device access design is approved |
| Haswell VA-API | RPM Fusion Free `libva-intel-driver` | Use signed RPM Fusion package, not the newer iHD driver |
| FFmpeg | Fedora `ffmpeg-free`; RPM Fusion Free `ffmpeg` | Choose full RPM Fusion variant if the requested codec coverage needs it; review explicit replacement transaction |
| Multimedia codecs | Depends on application and hardware paths | Approve a codec matrix, not an unrestricted package group |

### WezTerm

[Upstream installation](https://wezterm.org/install/linux.html) recommends
its [COPR](https://copr.fedorainfracloud.org/coprs/wezfurlong/wezterm-nightly/).
The COPR API and release metadata confirmed `fedora-45-x86_64`; newest
observed `wezterm` was `20261218_131945_e832d45d-0.x86_64`.
The meta-package requires `wezterm-common`, `wezterm-gui` and
`wezterm-mux-server`; inspect all before accepting its transaction.

The latest non-prerelease GitHub release is still
`20240203-110809-5046fc22`, with RPMs for Fedora 37–39, not 45.
Do not silently install an old distribution's RPM. Building a pinned newer
source revision is possible but requires Rust, native libraries and recursive
submodules, with appreciably more maintenance.
[Wayland is enabled by default](https://github.com/wezterm/wezterm/blob/main/docs/config/lua/config/enable_wayland.md);
actual launch, fonts, clipboard, GPU rendering and Yazi previews need tests.
Flatpak is not an equivalent default: upstream documents sandbox limitations
on process inspection and CLI behavior, and it changes the build-time host
application plan.

COPR is not an official Fedora package source. Restrict any approved repo to
the intended package family, keep GPG verification on and set
`skip_if_unavailable=False` (the generated COPR config defaults to true).
Pin reviewed versions/digests and review upstream commit changes rather than
accepting unreviewed moving nightlies.

### Yazi

[Upstream](https://yazi-rs.github.io/docs/installation/) identifies the
`lihaohong/yazi` COPR as **unofficial**. Its Fedora 45 metadata contains
`yazi-26.9.1-1.fc45.x86_64`; hard dependencies include `file` and glibc.
Weak dependencies include FFmpeg, resvg, ImageMagick, search tools and archive
tools. Disabling weak dependencies requires deliberate feature resolution.

The official `v26.9.1` GNU x86_64 ZIP includes both binaries, completions and
license. Downloaded bytes matched GitHub's SHA-256:
`a02fe91d3304294048c681f010f1100856872a4e98ecf6927328e888d40a6ad2`.
Tag commit: `8dd895c695a5950330c2623eb43debf323b60654`.
This trusts upstream GitHub publication, not an independent signature.
An archive installation needs explicit version, license and SBOM tracking.
No release binary was executed in this investigation.

Only `file` is mandatory upstream. Previews/search add dependencies; Fedora
queries confirmed `7zip`, `poppler-utils`, `ImageMagick`, `fd-find`, `jq`,
`ripgrep`, `fzf` and `zoxide`. No Fedora `resvg` was found in the queried
metadata; the community COPR does provide it. Do not silently promise SVG,
PDF, archive, video or image previews without resolving their tools and
testing them in WezTerm.

### Kanata

[Official release](https://github.com/jtroo/kanata/releases/tag/v1.13.0)
commit `a8f541695c405f49488d5cb0f7694b1da3ebcb7f` provides
`linux-binaries-x64.zip`. Download matched GitHub SHA-256
`8b8ac0345bf2d4376b41366e4aa6b93dee6ff3af0d98f7a0848941440ecde6ef`.
It contains `kanata_linux_x64` and a separate command-enabled variant.
Prefer the first unless command execution is specifically required.
Source builds with locked Rust dependencies are another option.

The [Linux setup guide](https://github.com/jtroo/kanata/blob/main/docs/setup-linux.md)
uses evdev and uinput, so it does not depend on X11. Its example grants
the login user broad `input` group access; do not copy this automatically.
Input readers can observe passwords, and uinput can inject events.
Before activation, select keyboard device paths, service identity, config
ownership and SELinux policy; keep command execution and TCP control
disabled unless explicitly requested. Never make input world-readable or
run a root service with user-writable command-capable configuration.
Installing the binary is distinct from authorizing these privileges.

### Intel Haswell and AMD video acceleration

[Intel's legacy driver](https://github.com/intel/intel-vaapi-driver) lists HSW
(Haswell). The repository is archived. RPM Fusion Free release metadata
contains `libva-intel-driver-2.4.1^20241027gitd30e013-4.fc45.x86_64`;
its file list contains `/usr/lib64/dri/i965_drv_video.so`.
[The newer media driver](https://github.com/intel/media-driver#supported-platforms)
starts at Broadwell, so Fedora's `libva-intel-media-driver` is not a
replacement for the documented Haswell GPU.

Legacy upstream claims Haswell H.264, MPEG-2, VC-1 and JPEG decode;
HEVC/VP9 hardware support starts on later generations. Do not promise
HEVC/VP9/AV1 acceleration on Haswell. Use per-device `vainfo` tests and
software fallback. Do not set `LIBVA_DRIVER_NAME` globally on this dual-GPU host.

Fedora's M2 Mesa already includes `radeonsi_drv_video.so`, but a file's
presence does not prove codec coverage. RPM Fusion updates list
`mesa-va-drivers-freeworld-26.3.2-1.fc45`; it requires
`mesa-filesystem(x86-64) = 26.3.2` and uses `/usr/lib64/dri-freeworld/`.
Old generic instructions to swap `mesa-va-drivers` cannot be assumed valid
for this Fedora release. Inspect its loader integration and full transaction.
Mismatched Fedora/RPM Fusion Mesa updates can block builds; fail rather than
downgrade silently. Actual Lexa codec support remains a physical hardware test.

### FFmpeg and codec scope

Fedora queried `ffmpeg-free-9.0.3-1.fc45`. RPM Fusion updates list full
`ffmpeg-9.0.3-1.fc45` and `ffmpeg-libs` of the same version.
The downloaded full CLI RPM explicitly conflicts with `ffmpeg-free`.
Inspect library replacements and dependent applications in a disposable
resolver before any install. Do not blanket `--allowerasing` unrelated packages.
An alternative is Fedora's CLI plus `libavcodec-freeworld`, but its coverage
must meet the chosen feature matrix; it is not automatically equivalent.

Proposed minimum matrix for owner review:

- Local MP4/MKV playback and thumbnails: H.264/H.265 video, AAC audio.
- Web and common audio: VP9/AV1, Opus/Vorbis, MP3, FLAC.
- Separate decode, encode, browser playback, GStreamer consumers and VA-API
  hardware paths. FFmpeg alone does not enable every application backend.

RPM Fusion Free metadata also contains `libavcodec-freeworld`,
`gstreamer1-plugins-bad-freeworld` and `gstreamer1-plugins-ugly`.
No need for RPM Fusion Nonfree was established in this investigation.
Codec patents and redistribution obligations depend on jurisdiction and use;
this is not a legal assessment.

## Verification, trust and limitations

Read Fedora 45 metadata, both COPR project APIs and their release metadata,
and RPM Fusion Free release and updates metadata over HTTPS. Checked primary
metadata hashes against repomd, inspected five sample RPM headers, requirements
and payload paths, and verified their signatures in a disposable container
RPM database. No keys were imported into the host or project image.

Observed COPR key fingerprints:

- WezTerm: `FD909B6288A84250AD58020FA69891C5CEA2757D`
- Yazi: `FA32FC04C04FD33AE5924F4CBC2926706C3C5E76`

The RPM Fusion key came from its HTTPS release RPM; signatures validated
against that bundled key. Its full fingerprint was subsequently confirmed
on RPM Fusion's published key page (ADR 0007). Signatures verified with co-hosted keys establish consistency,
not independent proof of ownership. No complete external dependency transaction,
binary runtime compatibility, preview or physical GPU test was performed.

RPM Fusion Howto pages returned a bot challenge; their prose was not
verified. Package conclusions here use actual release metadata and RPMs:

- [Free release metadata](https://download1.rpmfusion.org/free/fedora/releases/45/Everything/x86_64/os/repodata/repomd.xml)
- [Free updates metadata](https://download1.rpmfusion.org/free/fedora/updates/45/x86_64/repodata/repomd.xml)

## Approval gates

Before implementing, choose and approve WezTerm COPR versus source build,
Yazi archive versus community COPR, Kanata binary versus source build, and
RPM Fusion Free for i965/codec requirements. Clarify required previews,
codec/encoding coverage and keyboard devices before enabling services.
Keep this research separate from the M2 review; no manifest substitutions
or package removals are implied.
