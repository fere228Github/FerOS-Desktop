#!/usr/bin/env bash
# QEMU-прогон ISO: проверка бута Live + Calamares. ISO не ставится на хост.
set -euo pipefail
ISO="${1:?укажи ISO: ./scripts/verify.sh out/feros-desktop-full-*.iso}"
DISK="${2:-out/feros-test.qcow2}"
[[ -f "$DISK" ]] || qemu-img create -f qcow2 "$DISK" 25G
exec qemu-system-x86_64 -m 4096 -smp 2 -boot d -cdrom "$ISO" \
  -drive file="$DISK",format=qcow2,if=virtio -netdev user,id=net0 -device virtio-net-pci,netdev=net0 \
  -vga virtio "$@"
