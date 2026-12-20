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
