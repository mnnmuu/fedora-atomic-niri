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
devices, root execution of user-controlled commands, a permissive SELinux
domain, or granting Espanso a filesystem-wide capability.

## Espanso findings

Research date: 2026-12-20. No package installed, input device opened,
repository added, capability granted or service activated.

- [Upstream Linux installation](https://espanso.org/docs/install/linux/#install-on-wayland)
  describes **Espanso built with Wayland features**, not a separate fork.
  The native command remains `espanso`; `espanso-wayland` is an RPM name.
- GitHub's [latest release](https://github.com/espanso/espanso/releases/tag/v2.4.1)
  is v2.4.1 (2026-09-02). Assets include a Wayland Debian package, but no
  Fedora RPM or Wayland AppImage. Do not substitute the X11 AppImage or
  install the Debian package on this image.
- The Fedora 45 Fedora/Updates metadata used in the inventory audit has no
  Espanso package. Upstream points Fedora users to third-party **Terra**
  or a source build. Terra is not already approved for this project.
- Terra's [Fedora 45 spec](https://github.com/terrapkg/packages/blob/f45/anda/tools/espanso-wayland/espanso-wayland.spec)
  names `espanso-wayland` 2.4.1-2, conflicts with `espanso-x11`, requires
  libxkbcommon, D-Bus, libnotify, wxGTK and wl-clipboard, and applies
  `%caps(cap_dac_override=pe)` to the executable. A spec is not proof of
  current published Fedora 45 RPM availability, signatures or solvability.
  Those have not been verified here.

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
sets both permitted and effective capability bits. Neither is adopted here.

The [worker initialization](https://github.com/espanso/espanso/blob/v2.4.1/espanso/src/cli/worker/engine/mod.rs)
can continue without that capability if device access is otherwise available.
That is a source-inspection finding, not a tested SELinux-compatible setup.
Prefer testing scoped device permissions before considering any capability.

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

## Recommendation and approval gate

Prefer a **pinned upstream Wayland source build in a separate build stage**,
subject to source approval, rather than adding Terra and inheriting its broad
file capability. Review dependencies, locked Rust inputs, source hashes,
license and supplemental provenance; keep compiler tools out of the final
image. A scoped signed Terra RPM remains an alternative requiring separate
repository/source and capability review.

Do not promise all three programs work together until an enforcing VM tests:

- Config-only user setup and service enable/start without system-file edits.
- Multiple keyboards and hotplug, including Kanata's virtual output.
- Espanso expansion in WezTerm and Firefox, layouts and app-specific filters.
- Both injection and clipboard backends with the session clipboard manager.
- ydotool socket ownership, cross-user denial, reboot and service ordering.
- Lock/unlock, logout, and absence of unexpected SELinux denials.

This investigation approves no external source, service activation or security
exception. It does not expand the inventory audit's tested transaction.
