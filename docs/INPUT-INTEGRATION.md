# Input integration and Espanso source investigation

## Owner requirements

On 2026-12-20 the owner requested image-provided Kanata and ydotool system
integration: copy personal configs, enable/start services, and use them
without editing system files. Kanata must cover all keyboards, not a
hardware allowlist. Activation remains user-controlled, not enabled by
default. The owner also requested Espanso's Wayland build as required
software, now recorded in `packages/desktop.txt`.

Device rules, module loading, service units, socket permissions and any
necessary SELinux integration must be supplied by the image. Keep personal
configs outside it. Cover hotplug and service restart behavior, not just
devices present at boot. Determine how services opt into keyboard access
without granting the login user unrestricted access to unrelated input
devices. All-keyboard readers can observe passwords; input injectors can
act as the user. Session locking and session termination need explicit tests.
Account/group provisioning for a newly installed user also needs validation.

These requirements do not authorize broad `input` membership, world-readable
devices, root execution of user-controlled commands or a permissive SELinux
domain. The owner subsequently approved Terra and Espanso's file capability
specifically; see [ADR 0008](decisions/0008.md).

## Espanso findings

Initial research date: 2026-12-20. The initial investigation installed nothing;
subsequent approved implementation is recorded below.

- [Upstream Linux installation](https://espanso.org/docs/install/linux/#install-on-wayland)
  describes **Espanso built with Wayland features**, not a separate fork.
  The native command remains `espanso`; `espanso-wayland` is an RPM name.
- GitHub's [latest release](https://github.com/espanso/espanso/releases/tag/v2.4.1)
  is v2.4.1 (2026-09-02). Assets include a Wayland Debian package, but no
  Fedora RPM or Wayland AppImage. Do not substitute the X11 AppImage or
  install the Debian package on this image.
- The Fedora 45 Fedora/Updates metadata used in the inventory audit has no
  Espanso package. Upstream points Fedora users to third-party **Terra**
  or a source build. Terra was not approved at the time of that investigation.
- Terra's [Fedora 45 spec](https://github.com/terrapkg/packages/blob/f45/anda/tools/espanso-wayland/espanso-wayland.spec)
  names `espanso-wayland` 2.4.1-2, conflicts with `espanso-x11`, requires
  libxkbcommon, D-Bus, libnotify, wxGTK and wl-clipboard, and applies
  `%caps(cap_dac_override=pe)` to the executable. A spec is not proof of
  current published Fedora 45 RPM availability, signatures or solvability.
  These were subsequently checked for the approved package; see ADR 0008.

### Niri and user configuration

The [v2.4.1 app-info provider](https://github.com/espanso/espanso/blob/v2.4.1/espanso-info/src/wayland/mod.rs)
calls `niri msg focused-window` and derives title, app ID and executable.
Its [selection logic](https://github.com/espanso/espanso/blob/v2.4.1/espanso-info/src/lib.rs)
recognizes `niri` in the desktop environment. This is stronger evidence than
the installation page's KDE-focused description, but parsing and actual
app-specific matches still need tests against the installed Niri.

Use a graphical-session user service with the UWSM-imported environment,
personal matches under `~/.config/espanso/`, and correct keyboard-layout
settings. Upstream's [service template](https://github.com/espanso/espanso/blob/v2.4.1/espanso/src/res/linux/systemd.service)
runs `espanso launcher` and targets `default.target`; review session lifetime
rather than copying it unchanged. Do not run personal shell/script matches
inside a root service.

### Permissions, hotplug and Kanata

Espanso detects triggers using evdev and injects through `/dev/uinput`;
Wayland support is not permission-free. Upstream recommends
`cap_dac_override+p`, temporarily raised for device initialization and then
cleared. This capability bypasses filesystem DAC, not SELinux. Terra's spec
sets both permitted and effective capability bits. The owner subsequently
approved retaining the Terra RPM's `cap_dac_override=ep`.

The [worker initialization](https://github.com/espanso/espanso/blob/v2.4.1/espanso/src/cli/worker/engine/mod.rs)
can continue without that capability if device access is otherwise available.
That is a source-inspection finding, not a tested SELinux-compatible setup.
The approved capability removes the need for DAC input-group grants for
Espanso, but does not guarantee SELinux access.

The [evdev detector](https://github.com/espanso/espanso/blob/v2.4.1/espanso-detect/src/evdev/mod.rs)
enumerates devices at initialization and removes disconnected devices from
its event loop. Upstream explicitly documents restarting Espanso after
connecting a keyboard. Consequently, unrestricted device access alone does
**not** provide seamless hotplug.

Kanata grabs physical keyboards and emits a virtual keyboard. Test Espanso
against that output, with startup/restart ordering and prevention of duplicate
triggers or feedback. If image-managed hotplug restarts are necessary, exclude
self-created virtual devices so restarting Espanso does not trigger a loop.
These Linux interactions have not been established by the Windows-specific
Kanata issues in Espanso's tracker.

## Source decision

The owner chose **Terra's signed RPM with its existing file capability** over
the proposed source build. [ADR 0008](decisions/0008.md) documents this explicit
exception, trust, pins and repository scope. The image installs Espanso with
Fedora dependencies and supplies an unenabled graphical-session user unit.
After copying personal configs, enable/start it from a Niri session:

```sh
systemctl --user enable --now espanso.service
```

Do not also register a second service or compositor autostart for the same
process. The image unit stops with `graphical-session.target`; its service
must be allowed to gain the approved file capability. Do not run it as root.
This is separate from Kanata/ydotool integration, which remains unfinished.

## Kanata and ydotool service setup

[ADR 0009](decisions/0009.md) defines opt-in system templates running as the
named owner with service-only device groups. After booting an image that
contains this integration, copy your config to
`~/.config/kanata/kanata.kbd`, then enable the instances:

```sh
sudo systemctl enable --now "kanata@$USER.service" "ydotool@$USER.service"
```

No login-account group changes or system-file edits are needed. The packaged
root `ydotool.service` is intentionally masked; use the per-owner instance.
The Niri session's environment supplies `YDOTOOL_SOCKET` automatically.
For an unrelated TTY/non-graphical environment, pass it per invocation:

```sh
YDOTOOL_SOCKET="/run/ydotool-$USER/socket" ydotool type example
```

Keep Kanata's default `kanata` output name and omit device allowlists for
all-keyboard discovery. Its standard output and Espanso/ydotool output are
excluded from the service's keyboard group to avoid feedback.
Start/restart Espanso **after** Kanata creates its output keyboard.

Unlike Espanso, these system services can run at boot before login and remain
active through logout/lock. This is not per-seat isolation or a claim of
safe operation with mutually untrusted simultaneous users. Both remain
disabled until explicitly enabled; an invalid personal config is not replaced
silently. To stop and disable them:

```sh
sudo systemctl disable --now "kanata@$USER.service" "ydotool@$USER.service"
```

Do not promise all three programs work together until an enforcing VM tests:

- Config-only user setup and service enable/start without system-file edits.
- Multiple keyboards and hotplug, including Kanata's virtual output.
- Espanso expansion in WezTerm and Firefox, layouts and app-specific filters.
- Both injection and clipboard backends with the session clipboard manager.
- ydotool socket ownership, cross-user denial, reboot and service ordering.
- Lock/unlock, logout, and absence of unexpected SELinux denials.

No service activation, publication or deployment is approved by this source
decision. The initial inventory transaction did not include Espanso.

## Terra implementation validation

At revision `785c497`, `just build` passed using the same Fedora 45 amd64
base as scoped M3:
`sha256:5d2fe31a798dbbaf40d70d5dba92da194b52fe92879f60a07a0fdd8e12cdcd79`.
The local image digest is
`sha256:ff91ba4af7f01861af2e70051903fc21acd612bd5f80de647af389712c30c811`.
This is an unsigned local test image, not a publication.

- Espanso's pinned RPM validated in an isolated RPM database with only the
  pinned Terra 45 key. The key bytes matched the signed Terra key RPM.
- Final `rpm --verify espanso-wayland` passed; `getcap` reported the approved
  `cap_dac_override=ep`. Both RPM and self-reported versions matched the
  manifest, including the upstream version discrepancy recorded in ADR 0008.
- The user unit passed `systemd-analyze --user verify`. A temporary runtime
  directory was needed inside the build container; its generated files
  remain on the build's temporary filesystem, not in the image.
- No global user-service enablement links were present in the final image.
  No service was started on the host.
- An explicit DNF query of `niri-terra` returned only `espanso-wayland`;
  the default enabled-repository list did not include Terra.
- Strict bootc lint passed 14 checks, skipped one. All existing software
  codec round-trips and GStreamer registration checks passed.
- Inventory grew from 823 to 834 entries: Espanso, nine Fedora dependencies
  and the Terra public-key RPM-database entry. No previous RPM was removed.
  Inventory SHA-256:
  `1ec5efc88cd9628e894d5d4fe6ad027d46f577cf1b0c98e6309f5af9befecba7`.
- `just check`, `actionlint` and `git diff --check` passed.

The first full build failed because cleanup tried to remove a nonempty
unit-verification directory. The corrected build uses the existing tmpfs
lifetime instead; the failure was not suppressed. Private build logs:
`/tmp/opencode/espanso-build{,2}.log`. Repository-check evidence:
`/tmp/opencode/espanso-repo-check.log`.

That build pass did not test runtime readiness. Subsequent
[enforcing-VM checks](INPUT-VM.md) verified WezTerm expansion and session
lifecycle, and confirmed the restart requirement for a hotplugged keyboard.
Combined service results are also recorded there. Browser and lock-time
expansion remain separate checks.
