#!/usr/bin/env bash
# FerOS Desktop: сборка live ISO (Debian trixie, live-build, amd64).
# Запуск на Linux/WSL Debian под root: ./scripts/build-iso.sh [--preset full|anonymity|gaming]
set -euo pipefail

PRESET="full"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --preset) shift; PRESET="${1:-full}" ;;
    --preset=*) PRESET="${1#--preset=}" ;;
    *) echo "неизвестный аргумент: $1" >&2; exit 2 ;;
  esac
  shift
done
case "$PRESET" in full|anonymity|gaming) ;; *) echo "preset: $PRESET (full|anonymity|gaming)" >&2; exit 2;; esac

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
[[ "$(id -u)" == 0 ]] || { echo "нужен root (в WSL: wsl -d Debian -u root)" >&2; exit 1; }
command -v lb >/dev/null || { echo "нет live-build: sudo apt install live-build xorriso syslinux isolinux"; exit 1; }

# Пакетные списки -> config/package-lists/*.list.chroot (формат live-build)
mkdir -p config/package-lists
{
  cat config/packages/desktop.list
  echo "tor torsocks i2pd firejail apparmor ufw macchanger"
  echo "firmware-realtek firmware-iwlwifi firmware-amd-graphics firmware-brcm80211 firmware-atheros firmware-intel-sound firmware-sof-signed"
  echo "intel-microcode amd64-microcode plymouth plymouth-themes"
  echo "grub-efi-amd64-bin shim-signed calamares calamares-settings-debian"
} > config/package-lists/feros-base.list.chroot
if [[ "$PRESET" == gaming || "$PRESET" == full ]]; then
  cat config/packages/gaming.list >> config/package-lists/feros-base.list.chroot
fi
if [[ "$PRESET" == anonymity || "$PRESET" == full ]]; then
  cat config/packages/anonymity.list >> config/package-lists/feros-base.list.chroot
fi

# Live-конфиг: trixie, contrib+non-free-firmware (firmware/Steam), hybrid ISO (USB+UEFI)
lb config noauto \
  --distribution trixie \
  --archive-areas "main contrib non-free non-free-firmware" \
  --architectures amd64 \
  --binary-image iso-hybrid \
  --iso-application "FerOS Desktop" \
  --iso-volume "FEROS" \
  --bootappend-live "boot=live components quiet splash" \
  --debian-installer none \
  --security true --updates true --backports true \
  --apt apt
lb build

mkdir -p out
# pipefail: ls с несуществующей маской feros-*.iso давал exit 2 — только фиксированное имя lb
ISO="$(ls -t live-image-amd64.hybrid.iso 2>/dev/null | head -1 || true)"
[[ -n "$ISO" ]] || { echo "ISO не найден после lb build" >&2; exit 1; }
mv -v "$ISO" "out/feros-desktop-${PRESET}-$(date +%F).iso"
echo "готово: out/ -> $(ls -1 out/)"
echo "проверка: ./scripts/verify.sh out/feros-desktop-${PRESET}-*.iso"
