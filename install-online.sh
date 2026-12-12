#!/usr/bin/env bash
# FerOS Online Installer (Linux/macOS): скачивает образ с GitHub Release (2 части),
# склеивает, сверяет SHA256 и при --write пишет на выбранное устройство (флешку).
#   ./install-online.sh                 # только скачать + проверить
#   sudo ./install-online.sh --write /dev/sdX
set -euo pipefail

BASE="https://github.com/fere228Github/FerOS-Desktop/releases/download/v1.0"
EXPECTED="db442b1f334017a7b6cdbf3200516231d8700def77fdc5525924aa56bdf41aa3"
ISO_NAME="feros-desktop-full-2026-12-11.iso"
OUT_DIR="${HOME}/Downloads/FerOS"
WRITE_DEV=""

for a in "$@"; do
  case "$a" in
    --write) shift; WRITE_DEV="${1:-}" ;;
    --write=*) WRITE_DEV="${a#--write=}" ;;
  esac
done

mkdir -p "$OUT_DIR"
cd "$OUT_DIR"
for p in "${ISO_NAME}.001" "${ISO_NAME}.002" "SHA256SUMS.txt"; do
  echo "Скачиваю $p ..."
  curl -L -C - --retry 5 --retry-delay 3 -o "$p" "$BASE/$p"
done

echo "Склеиваю образ ..."
cat "${ISO_NAME}.001" "${ISO_NAME}.002" > "$ISO_NAME"

echo "Проверяю SHA256 ..."
actual="$(sha256sum "$ISO_NAME" | awk '{print $1}')"
[[ "$actual" == "$EXPECTED" ]] || { echo "хеш не сошёлся: $actual" >&2; exit 1; }
echo "OK: $OUT_DIR/$ISO_NAME (SHA256 совпал)"

if [[ -n "$WRITE_DEV" ]]; then
  [[ -b "$WRITE_DEV" ]] || { echo "не блочное устройство: $WRITE_DEV" >&2; exit 1; }
  lsblk "$WRITE_DEV"
  read -r -p "ВСЁ на $WRITE_DEV будет стёрто. Введи ERASE для подтверждения: " confirm
  [[ "$confirm" == "ERASE" ]] || { echo отменено; exit 1; }
  sudo dd if="$ISO_NAME" of="$WRITE_DEV" bs=4M status=progress conv=fsync
  sync
  echo "Готово. Загружайся с $WRITE_DEV (UEFI) и ставь FerOS."
fi
