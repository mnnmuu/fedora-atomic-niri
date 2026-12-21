# Required package audit after PR #4

The 65-entry audit below predates the owner's addition of `espanso-wayland`
(now 66 required entries). That source and the input-integration requirements
are investigated in [input integration](INPUT-INTEGRATION.md); the Espanso
addition is not included in these Fedora solver results.
The [subsequent Espanso build](INPUT-INTEGRATION.md#terra-implementation-validation)
also adds the previously missing `wl-clipboard` as a required dependency;
the table below deliberately retains its original pre-install snapshot.

2026-12-20, Fedora 45 x86_64. Of 65 requested capabilities across eight
manifests, 19 have software present and 46 need packages. All 46 resolved
from Fedora and Updates. Presence includes inactive software and drivers
awaiting hardware tests. No entry from `packages/candidates.txt` was used
as an install request.

[Main validation](https://github.com/mnnmuu/fedora-atomic-niri/actions/runs/50676429378)
passed at `e34ef32`. Its 823-RPM inventory hash, base digest, UWSM version
and external manifest matched the [local M3 records](M3-VALIDATION.md).
Queries used that local image, not a download of the CI image. Publication
is a separate approval.

## Coverage by manifest

Names in the last column are exact Fedora RPM requests. The table is a
snapshot; keep `packages/` authoritative for intent.

| Manifest | Already present | Remaining direct requests |
|---|---|---|
| applications | wezterm, yazi | helix, fish, firefox, Thunar, ristretto, atril, mpv, pavucontrol, yad |
| cli | openssh (including clients), gnupg (gnupg2), ntfs-3g | bat, eza, fastfetch, fd-find, fzf, git, trash-cli, playerctl, ripgrep, wl-clipboard, wtype, ydotool, xclip, xsel, yank, zoxide |
| desktop | niri, uwsm, greetd, tuigreet, swaylock, kanata (inactive) | waybar, rofi, SwayNotificationCenter, wlsunset, copyq |
| fonts | — | google-roboto-fonts, google-roboto-mono-fonts |
| hardware | Mesa-OpenGL, AMD-VAAPI, Intel-i965-VAAPI, GPU-firmware, Intel-microcode | mesa-vulkan-drivers |
| integration | udisks2 | gnome-keyring, xdg-utils, xdg-user-dirs, xdg-desktop-portal, xdg-desktop-portal-gnome, xdg-desktop-portal-gtk, tumbler, ffmpegthumbnailer, gvfs |
| multimedia | FFmpeg, multimedia-codecs (scoped software matrix) | pipewire, wireplumber |
| system | — | syncthing, tailscale |

Hardware evidence: `mesa-dri-drivers`, `mesa-libGL`, `mesa-libEGL`,
`mesa-va-drivers-freeworld`, `libva-intel-driver`, `amd-gpu-firmware`,
`intel-gpu-firmware` and `microcode_ctl`. Mesa-Vulkan maps to
`mesa-vulkan-drivers`. Actual codec and GPU selection remain M5 tests.
For non-Fedora inputs and codec scope see [package policy](PACKAGES.md).

## Solver results

Run in a disposable container on the audited image, using space-separated
names from the last column for each group:

```sh
dnf5 --repo=fedora --repo=updates repoquery --available --latest-limit=1 \
  --arch=x86_64,noarch --queryformat '%{name}\t%{evr}\t%{repoid}\n'
dnf5 --repo=fedora --repo=updates --setopt=install_weak_deps=False \
  --assumeno install "${packages[@]}"
```

Each independent run reached a transaction summary with only installs,
then declined the transaction (`--assumeno`, exit 1). No removals, swaps,
downgrades or FFmpeg-free conflicts appeared. These are estimates before
RPM download, scriptlets, bootc lint and VM testing.

| Requests against the same baseline | New RPMs including dependencies | Download | Added size |
|---|---:|---:|---:|
| Applications, CLI and fonts (27) | 201 | 201 MiB | 681 MiB |
| All 46 | 264 | 308 MiB | 1 GiB |
| All 46 plus five optional integration probes below | 278 | 313 MiB | 1 GiB |

The first group already pulls `gvfs`, `tumbler` and `xdg-desktop-portal`.
Recheck the resulting inventory before planning the next group.

## Implementation checks and decisions

- Fedora `helix` provides `hx`, `fd-find` provides `fd`, and
  `SwayNotificationCenter` provides `swaync` and `swaync-client`.
  `Thunar` is case-sensitive. The Roboto and Roboto-Mono requests map to
  the two Google font RPMs above.
- Fedora's [yank](https://github.com/mptre/yank) clipboard selector ships
  **`yank-cli`**. `/usr/bin/yank` resolves to unrelated `EMBOSS`.
  Use the named RPM and test `yank-cli -- wl-copy`; keep any personal
  alias in dotfiles. `xclip` and `xsel` require X11/XWayland.
- [Yazi](https://yazi-rs.github.io/docs/installation/) already has `file`,
  FFmpeg, `7zip` and `jq`. The CLI group adds search tools. The optional
  probe included `7zip`, `poppler-utils` and `ImageMagick`. No Fedora
  provider for `/usr/bin/resvg` was found. Verify SVG support separately;
  adding a source requires approval.
- `pipewire-libs` alone does not provide audio services. The other two
  optional probes were `pipewire-alsa` and `pipewire-pulseaudio`. Neither
  appeared in the 46-request solve. Review `gnome-keyring-pam` separately
  for greetd unlock; it is available but absent from that solve.
- Fedora [rofi](https://github.com/davatorium/rofi#wayland-support) 2.1.2
  requires Wayland client libraries. [Niri 26.04](https://github.com/YaLTeR/niri/blob/v26.04/src/niri.rs)
  registers virtual keyboard, data control and gamma control interfaces.
  Test `wtype`, [CopyQ limitations](https://github.com/hluk/CopyQ/blob/master/docs/known-issues.rst)
  and `wlsunset` in session; the prior VM output lacked a gamma LUT.
- Include `ydotool` in the input integration work: it includes a system
  service and `ydotoold`. Inspect presets and device rules before installation.
  The owner requests image-provided integration, all keyboards for Kanata,
  and user-controlled enable/start with personal configs. This does not
  approve a broad input group, elevated file capability or security exception.
  Fedora provides
  `tailscale` including `tailscaled.service`; keep its identity and
  Syncthing state outside the image. No vendor repository is needed.
