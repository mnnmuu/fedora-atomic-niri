# Package policy

See the [post-merge M3 inventory](M3-INVENTORY.md) for the complete
manifest mapping, Fedora 45 dry runs and remaining integration checks.

Files under packages/ describe requested software or capabilities, not yet verified RPM names. Resolve each against the target release before installing. Keep required and candidate entries separate; candidates need review before inclusion. Prefer official Fedora packages; document RPM Fusion and any approved external source. Verify dependency resolution and record installed RPM inventory. Do not assume a missing package can be replaced by an unrelated one. Resolve multimedia swaps explicitly and test thumbnailers, portals and GPU decoding. Avoid unnecessary host development dependencies; use containers for rapidly changing agent tools.

## M2 resolution

Fedora 45 x86_64 metadata on 2026-12-20 listed `niri` 26.04-5.fc45,
`greetd` and `greetd-selinux` 0.10.3-12.fc45, `tuigreet` 0.9.1-8.fc45
and `swaylock` 1.8.6-1.fc45. These are observations, not version locks.
The transaction in `build_files/build.sh` uses Fedora and Updates with
weak dependencies disabled. It includes the Mesa EGL/DRI and GLES stack,
`dbus-tools` for Niri's activation environment import and UWSM's Python
D-Bus and XDG bindings. Fedora's Niri RPM requires `xwayland-satellite >= 0.7`
even with weak dependencies disabled; it is present as a dependency.
See [ADR 0006](decisions/0006.md)
for the approved UWSM source exception and its separate build dependencies.

Recheck inside the configured Fedora base:

```sh
dnf5 --repo=fedora --repo=updates repoquery --available --latest-limit=1 \
  niri greetd greetd-selinux tuigreet swaylock '*uwsm*'
dnf5 --repo=fedora --repo=updates repoquery --available --whatprovides /usr/bin/uwsm
```

The [M3 source investigation](M3-SOURCES.md) records external-source options,
Haswell driver requirements, codec decisions and outstanding approval gates.
It does not authorize adding repositories or installing the full inventory.

## M3 approved-source implementation

[ADR 0007](decisions/0007.md) records the subsequent owner approval.
`build_files/external.json` pins WezTerm RPMs, Yazi/Kanata archives, licenses
and signing keys. The build installs the scoped FFmpeg, i965, Mesa freeworld
and GStreamer set with signature checks on and no removals. External
repos stay disabled except during that transaction. `output/external.json`
supplements RPM inventory and SBOM; it must accompany audit records.
`output/codecs.txt` records generated software encode/decode round-trips
and GStreamer plugin registration. See [validation evidence](M3-VALIDATION.md).

M3 is **not complete**. Yazi currently has `file`, FFmpeg and its binaries,
not the full optional preview/search tool set. Other requested applications,
CLI tools, portals, audio and services still need installation and integration
tests. Kanata is installed but inactive; device permissions are unchanged.

## Espanso addition

[ADR 0008](decisions/0008.md) approves Terra's pinned Espanso Wayland RPM
and its existing `cap_dac_override=ep`. All nine added dependencies resolve
from Fedora/Updates. Only a disabled Espanso-only Terra repo is provided;
no Terra release package, extra repos or library replacements are installed.
RPM signature verification and local-package checks stay enabled. The
external manifest records the artifact/key pins, and the build verifies the
installed version, RPM contents, file capability and user-unit syntax.
See [input integration](INPUT-INTEGRATION.md) for activation and limitations.
