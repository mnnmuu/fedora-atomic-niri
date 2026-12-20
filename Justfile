default:
    @just --list

check:
    just --unstable --fmt --check
    shellcheck -x build_files/*.sh scripts/*.sh
    for script in build_files/*.sh scripts/*.sh; do bash -n "$script" || exit 1; done
    python3 -m ast scripts/vm-session.py > /dev/null
    python3 -m ast build_files/external.py > /dev/null
    python3 -m json.tool build_files/external.json > /dev/null

build: check
    bash scripts/build.sh

# Offline boot check of a disposable raw disk prepared per docs/VM.md
vm-smoke $disk $digest:
    bash scripts/vm-smoke.sh "$disk" "$digest"

# Test two Niri logins and a manual lock cycle in offline QEMU
vm-session $disk $digest:
    python3 scripts/vm-session.py "$disk" "$digest"
