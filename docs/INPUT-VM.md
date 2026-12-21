# Espanso enforcing-VM checks

Local tests on 2026-12-20 used the image built at `785c497`, with Terra's
approved RPM/capability and the image's unmodified Espanso user unit.
This is partial integration evidence, not permission to publish.

## Isolation and image identity

Export the reviewed local image as an OCI archive with `podman save`.
Attach it to offline QEMU as a read-only second block device, copy it
inside the guest and check its SHA-256 before an offline
`bootc switch --transport oci-archive`. Use a fresh QCOW2 overlay over
the existing M3 disk and a copy of its firmware variables; no installer,
host partition, device passthrough, port forwarding or host share is needed.

The original local manifest digest was
`sha256:ff91ba4af7f01861af2e70051903fc21acd612bd5f80de647af389712c30c811`.
OCI export changed the manifest representation; `skopeo inspect` on that
archive reports
`sha256:eae284594473d3ff4ed577da770908e32d82fa36fc89317df2c64bfeda685129`.
The VM check requires this latter deployment digest, SELinux enforcing,
the expected file capability and `/dev/uinput`. The initial harness used
the pre-export digest and incorrectly failed its post-staging assertion;
the switch itself completed. No signature policy was weakened.

Create a temporary unprivileged guest account with personal Niri and Espanso
fixtures. Log in normally through tuigreet/UWSM. Only guest configs and
user service enablement are changed for Espanso; its tests add no device
rules, group membership or policy exception. Privileged diagnostic code
creates a synthetic keyboard later to test hotplug; it never runs on the host.
Private artifacts: `/home/mnnmuu/.cache/niri-espanso.jcet7owm`.
Do not publish passwords or complete guest logs.

## Observed results

- `systemctl --user enable --now espanso.service` succeeds with personal
  matches under `~/.config/espanso/`. The first start opens a welcome wizard;
  dismiss it before testing the intended application. The enabled unit
  persists and starts on later guest boots/logins.
- With `backend: Inject`, a typed `;vmtest` becomes `espansovmok` in WezTerm.
  Screenshots were obtained through Niri and visually inspected.
- A normal swaylock lock/password-unlock cycle succeeds, and expansion still
  works afterward. Espanso remains active during lock. This does **not**
  prove password-field exclusion, lock bypass resistance or safe expansion
  behavior while locked.
- Creating a synthetic keyboard after Espanso starts leaves its trigger
  unexpanded (`hotplug-before-restart.png`). After restarting the user
  service, the same device's events expand (`hotplug-after-restart.png`).
  This is a real limitation, not seamless hotplug support.
- With `backend: Clipboard`, the trigger is removed but the default paste
  shortcut does not paste into WezTerm. Adding personal
  `paste_shortcut: CTRL+SHIFT+V` makes expansion succeed (`clipboard.png`).
  Do not impose that shortcut globally for nonterminal applications.
- `uwsm stop` stops Espanso with the graphical session and returns to the
  greeter; the final run powered off with QEMU exit status zero.
- No Espanso/evdev/uinput AVC was observed in the captured current-boot
  journal. Known bootupd/test-label AVCs, screenshot-notification errors
  (no notification service yet) and SPICE teardown warnings remain.

Earlier harness iterations lost input when switching QEMU's active keyboard,
typed a tilde incorrectly, and mistook an earlier service-restart message
for logout. One attempt suspended instead of powering off while still in
session. The final synthetic-input run used absolute guest paths and waited
for the compositor's actual stop event; those earlier runs are not counted
as successful hotplug, clipboard or shutdown tests.

Firefox is absent from this image, so browser expansion/app filters are not
tested. Kanata/ydotool combinations, socket isolation, physical/Bluetooth
hotplug and lock-time expansion behavior remain separate checks.

## Combined input services, revision `9420e2a`

An enforcing guest booted the exported archive at
`sha256:4f99ab22492b2077ef022b359702cb2bcf907c61402c6ba299ccaa279aa6e300`.
The guest fixture mapped `q` to `z`. WezTerm received `z` from the emulated
keyboard and `q` from `ydotool type --file` using the session environment.
Espanso expanded through Kanata after restarting Espanso. Kanata registered
the synthetic hotplug keyboard, and its trigger expanded **before** another
Espanso restart. This relies on Kanata keeping its output device alive.
Lock/unlock and logout completed; lock-time injection safety remains untested.

Both services ran as UID 1000 with zero effective capabilities and
NoNewPrivileges. An ordinary owner process was denied direct reads of
`/dev/uinput` and the keyboard (`event1`). A second account received
PermissionError connecting to the 0600 socket in its 0700 directory.
An initial probe raced socket creation; the repeat waited for the socket.
No input-service AVC appeared in the captured journal.

On cold boot and again after a guest-requested reboot, both system instances
were active, the private socket permissions persisted, the packaged daemon
was masked and Espanso was enabled but absent before login. The earlier
interactive harness reissued `enable --now`; that alone cannot demonstrate
automatic Espanso startup.
