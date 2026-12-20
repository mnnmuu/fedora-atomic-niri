#!/usr/bin/bash
set -euo pipefail

# UWSM v0.27.3. Check the archive before unpacking or executing build code.
commit=67eda20a4821b2351e0abe929480e9101e751aca
curl --fail --location --silent --show-error --retry 3 \
    "https://codeload.github.com/Vladimir-csp/uwsm/tar.gz/$commit" -o /tmp/uwsm.tar.gz
echo '3a6f3c242310e3a9e40ff991b20c84474a515e63812893d9018bbc3f45d6d8e7  /tmp/uwsm.tar.gz' | sha256sum -c -
dnf5 -y --repo=fedora --repo=updates --setopt=install_weak_deps=False install meson ninja-build
tar -xzf /tmp/uwsm.tar.gz -C /tmp
meson setup /tmp/build "/tmp/uwsm-$commit" --prefix=/usr -Dman-pages=disabled
meson install -C /tmp/build --destdir /stage
