#!/usr/bin/bash
set -euo pipefail

test "$(uname -m)" = x86_64
rpm -q bootc

dnf5 -y --repo=fedora --repo=updates --setopt=install_weak_deps=False install \
    niri greetd greetd-selinux tuigreet swaylock dbus-tools \
    mesa-dri-drivers mesa-libEGL libglvnd-gles

install -Dm0644 /ctx/system_files/etc/greetd/config.toml /etc/greetd/config.toml
install -Dm0644 /ctx/system_files/etc/niri/config.kdl /etc/niri/config.kdl
install -Dm0644 /ctx/system_files/usr/lib/tmpfiles.d/niri-greetd.conf /usr/lib/tmpfiles.d/niri-greetd.conf
systemctl enable greetd.service
systemctl is-enabled greetd.service
test "$(systemctl get-default)" = graphical.target
getent passwd greetd
test -s /usr/lib/pam.d/greetd
test -s /etc/pam.d/swaylock
test -s /usr/share/wayland-sessions/niri.desktop
test -x /usr/bin/dbus-update-activation-environment
python3 -c 'import dbus, xdg.DesktopEntry'
uwsm --version
niri validate -c /etc/niri/config.kdl

# Owner-approved M3 sources; do not consume candidate manifests wholesale.
python3 /ctx/build_files/external.py
install -Dm0644 /ctx/system_files/etc/yum.repos.d/niri-rpmfusion-free.repo \
    /etc/yum.repos.d/niri-rpmfusion-free.repo
# M2 contains no Fedora FFmpeg libraries. Fail rather than erase unexpected packages.
dnf5 -y --repo=fedora --repo=updates --repo=niri-rpmfusion-free \
    --repo=niri-rpmfusion-free-updates --setopt=install_weak_deps=False install \
    ffmpeg libva-intel-driver mesa-va-drivers-freeworld \
    gstreamer1-plugin-libav gstreamer1-plugin-dav1d gstreamer1-plugins-good \
    gstreamer1-plugins-bad-freeworld gstreamer1-plugins-ugly file
test -f /usr/lib64/dri/i965_drv_video.so
test -f /usr/lib64/dri-freeworld/radeonsi_drv_video.so
wezterm --version
yazi --version
ya --version
kanata --version
ffmpeg -version

# ADR 0008: owner-approved Terra package and its file capability.
install -Dm0644 /ctx/system_files/etc/yum.repos.d/niri-terra.repo \
    /etc/yum.repos.d/niri-terra.repo
install -Dm0644 /ctx/system_files/usr/lib/systemd/user/espanso.service \
    /usr/lib/systemd/user/espanso.service
install -Dm0644 /ctx/system_files/usr/lib/modules-load.d/niri-uinput.conf \
    /usr/lib/modules-load.d/niri-uinput.conf
test "$(rpm -q --qf '%{VERSION}-%{RELEASE}' espanso-wayland)" = \
    "$(python3 -c 'import json; print(json.load(open("/ctx/build_files/external.json"))["espanso"]["version"])')"
test "$(getcap /usr/bin/espanso)" = '/usr/bin/espanso cap_dac_override=ep'
rpm --verify espanso-wayland
test "$(espanso --version)" = \
    "$(python3 -c 'import json; print(json.load(open("/ctx/build_files/external.json"))["espanso"]["reported_version"])')"
# This directory and generated unit-verification state are on the build's tmpfs.
runtime=$(mktemp -d)
XDG_RUNTIME_DIR="$runtime" systemd-analyze --user verify /usr/lib/systemd/user/espanso.service

# Opt-in input services run as their named owner, not root or the login user's groups.
dnf5 -y --repo=fedora --repo=updates --setopt=install_weak_deps=False install ydotool
install -Dm0644 /ctx/system_files/usr/lib/sysusers.d/niri-input.conf \
    /usr/lib/sysusers.d/niri-input.conf
systemd-sysusers /usr/lib/sysusers.d/niri-input.conf
install -Dm0644 /ctx/system_files/usr/lib/udev/rules.d/80-niri-input.rules \
    /usr/lib/udev/rules.d/80-niri-input.rules
for service in kanata ydotool; do
    install -Dm0644 "/ctx/system_files/usr/lib/systemd/system/$service@.service" \
        "/usr/lib/systemd/system/$service@.service"
done
install -Dm0644 /ctx/system_files/usr/lib/environment.d/60-niri-ydotool.conf \
    /usr/lib/environment.d/60-niri-ydotool.conf
# The packaged daemon is a root service with a shared default socket. Use the template.
systemctl mask ydotool.service
test "$(systemctl is-enabled ydotool.service)" = masked
test -z "$(getcap /usr/bin/kanata /usr/bin/ydotool /usr/bin/ydotoold)"
udevadm verify /usr/lib/udev/rules.d/80-niri-input.rules
systemd-analyze verify /usr/lib/systemd/system/kanata@.service /usr/lib/systemd/system/ydotool@.service
