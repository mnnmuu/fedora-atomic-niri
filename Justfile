default:
    @just --list

check:
    just --unstable --fmt --check
    shellcheck -x build_files/*.sh scripts/*.sh
    bash -n build_files/build.sh
    bash -n scripts/build.sh

build: check
    bash scripts/build.sh
