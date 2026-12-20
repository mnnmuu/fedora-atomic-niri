#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=image-template.env
source image-template.env
[[ $FEDORA_VERSION =~ ^[0-9]+$ ]]
[[ $(uname -m) == x86_64 ]]
repo=quay.io/fedora/fedora-bootc
image=localhost/fedora-atomic-niri:testing
revision=$(git rev-parse HEAD)
mkdir -p output

# Resolve the moving release tag once. Build the exact recorded platform image.
skopeo inspect --raw "docker://$repo:$FEDORA_VERSION" > output/base-index.json
digest=$(jq -er '[.manifests[] | select(.platform.os == "linux" and .platform.architecture == "amd64")]
    | if length == 1 then .[0].digest else error("expected one linux/amd64 base") end' output/base-index.json)
[[ $digest =~ ^sha256:[a-f0-9]{64}$ ]]
podman build --platform linux/amd64 --pull=always \
    --build-arg "BASE_IMAGE=$repo@$digest" \
    --label "org.opencontainers.image.base.name=$repo:$FEDORA_VERSION" \
    --label "org.opencontainers.image.base.digest=$digest" \
    --label "org.opencontainers.image.revision=$revision" \
    --label org.opencontainers.image.source=https://github.com/mnnmuu/fedora-atomic-niri \
    -t "$image" -f Containerfile .

podman run --rm --network=none --entrypoint /usr/bin/bash "$image" \
    -ec 'source /etc/os-release; test "$ID" = fedora; test "$VERSION_ID" = "$1"' bash "$FEDORA_VERSION"
podman run --rm --network=none --entrypoint /usr/bin/rpm "$image" \
    -qa --qf '%{NAME}-%{EPOCHNUM}:%{VERSION}-%{RELEASE}.%{ARCH}\n' | LC_ALL=C sort > output/rpms.txt
test -s output/rpms.txt
# UWSM is staged from source and is absent from the RPM inventory.
uwsm=$(podman run --rm --network=none --entrypoint /usr/bin/uwsm "$image" --version)
podman run --rm --network=none --entrypoint /usr/bin/cat "$image" \
    /usr/share/fedora-atomic-niri/external.json > output/external.json
podman run --rm -i --network=none --entrypoint /usr/bin/bash "$image" \
    < scripts/check-codecs.sh > output/codecs.txt
printf 'revision=%s\nbase=%s:%s\nplatform_digest=%s\nsource_install=%s\n' \
    "$revision" "$repo" "$FEDORA_VERSION" "$digest" "$uwsm" | tee output/build.txt
