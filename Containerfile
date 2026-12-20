ARG BASE_IMAGE
FROM scratch AS ctx
COPY build_files /build_files
COPY system_files /system_files

FROM ${BASE_IMAGE} AS runtime
# Meson checks the same modules that UWSM imports at runtime.
RUN --mount=type=cache,target=/var/cache \
    --mount=type=tmpfs,target=/var/lib/dnf \
    --mount=type=tmpfs,target=/var/log \
    --mount=type=tmpfs,target=/run \
    --mount=type=tmpfs,target=/tmp \
    dnf5 -y --repo=fedora --repo=updates --setopt=install_weak_deps=False install python3-dbus python3-pyxdg

FROM runtime AS uwsm
COPY build_files/uwsm.sh /tmp/uwsm.sh
RUN --mount=type=cache,target=/var/cache bash /tmp/uwsm.sh

FROM runtime
COPY --from=uwsm /stage/usr/ /usr/
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,target=/var/cache \
    --mount=type=tmpfs,target=/var/lib/dnf \
    --mount=type=tmpfs,target=/var/log \
    --mount=type=tmpfs,target=/run \
    --mount=type=tmpfs,target=/tmp \
    bash /ctx/build_files/build.sh
RUN bootc container lint --fatal-warnings
