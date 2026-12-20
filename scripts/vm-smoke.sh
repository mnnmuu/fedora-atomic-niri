#!/usr/bin/env bash
set -euo pipefail

# Boot an existing VM file with throwaway writes and no network or host shares.
disk=${1:?Expected a raw VM disk file}
digest=${2:?Expected the verified SHA-256 image digest}
[[ $digest =~ ^sha256:[a-f0-9]{64}$ ]] || { echo 'Invalid image digest' >&2; exit 1; }
[[ $disk = /* ]] || disk=$PWD/$disk
if [[ ! -f $disk || -L $disk || $disk = *,* || $EUID = 0 ]]; then
    echo 'Run unprivileged with a regular raw disk file (no symlinks or commas).' >&2
    exit 1
fi
[[ -r /dev/kvm && -w /dev/kvm ]] || { echo 'KVM access required' >&2; exit 1; }
firmware=${OVMF_CODE:-/usr/share/qemu/ovmf-x86_64-4m-code.bin}
vars=${OVMF_VARS:-/usr/share/qemu/ovmf-x86_64-4m-vars.bin}
if [[ ! -f $firmware || ! -f $vars || $firmware = *,* || $vars = *,* ]]; then
    echo 'Set OVMF_CODE and OVMF_VARS to matching raw firmware files.' >&2
    exit 1
fi
umask 077
log=$(mktemp "${disk%/*}/boot.XXXXXXXX")
echo "Serial log: $log"
trap 'tail -n 30 "$log" >&2' ERR

# Only this boot receives the test unit. No password, SSH or autologin needed.
unit=$(base64 -w0 <<EOF
[Unit]
ConditionPathExists=!/etc/initrd-release
After=multi-user.target
SuccessAction=poweroff
FailureAction=poweroff
[Service]
Type=oneshot
StandardOutput=tty
StandardError=tty
TTYPath=/dev/ttyS0
ExecStart=/usr/bin/uname -r
ExecStart=/usr/bin/getenforce
ExecStart=/usr/bin/grep -qx 1 /sys/fs/selinux/enforce
ExecStart=/usr/bin/findmnt -n -o FSTYPE -T /
ExecStart=/usr/bin/findmnt -n -o TARGET,SOURCE,FSTYPE -t btrfs -M /sysroot
ExecStart=/usr/bin/bootc status
ExecStart=/usr/bin/bash -o pipefail -c 'bootc status --json | jq -er .status.booted.image.imageDigest | grep -Fx $digest'
ExecStart=/usr/bin/echo -e "\\\\nVM_SMOKE_OK"
EOF
)
target=$(printf '[Unit]\nWants=vm-smoke.service\n' | base64 -w0)
timeout 180 qemu-system-x86_64 \
    -machine q35,accel=kvm -cpu host -smp 2 -m 2048 \
    -drive "if=pflash,format=raw,readonly=on,file=$firmware" \
    -drive "if=pflash,format=raw,snapshot=on,file=$vars" \
    -no-reboot -display none -monitor none -nic none \
    -serial stdio -drive "file=$disk,format=raw,if=virtio,snapshot=on" \
    -smbios "type=11,value=io.systemd.credential.binary:systemd.extra-unit.vm-smoke.service=$unit" \
    -smbios "type=11,value=io.systemd.credential.binary:systemd.unit-dropin.multi-user.target=$target" \
    > "$log" 2>&1
tr -d '\r' < "$log" | grep -x VM_SMOKE_OK
