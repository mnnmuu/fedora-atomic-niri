ARG BASE_IMAGE
FROM scratch AS ctx
COPY build_files /build_files
COPY system_files /system_files

FROM ${BASE_IMAGE}
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    bash /ctx/build_files/build.sh
RUN bootc container lint
