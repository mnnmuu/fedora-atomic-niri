default:
    @just --list

check:
    just --unstable --fmt --check
    shellcheck -x build_files/*.sh scripts/*.sh
    for script in build_files/*.sh scripts/*.sh; do bash -n "$script" || exit 1; done

build: check
    bash scripts/build.sh

# Offline boot check of a disposable raw disk prepared per docs/VM.md
vm-smoke $disk $digest:
    bash scripts/vm-smoke.sh "$disk" "$digest"
