#!/usr/bin/env bash
# FerOS Online Installer (Linux/macOS)
# Основной источник: archive.org (один файл). Fallback: GitHub Release (2 части <2ГБ).
# Скачивает образ, сверяет SHA256 и при --write пишет флешку.
#   ./install-online.sh                 # только скачать + проверить
#   sudo ./install-online.sh --write /dev/sdX
set -uo pipefail

ARCHIVE_URL="https://archive.org/download/feros-desktop-1.0/feros-desktop-full-2026-12-11.iso"
RELEASE_BASE="https://github.com/fere228Github/FerOS-Desktop/releases/download/v1.0"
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

check_hash() { [[ "$(sha256sum "$ISO_NAME" 2>/dev/null | awk '{print $1}')" == "$EXPECTED" ]]; }

echo "Пробую archive.org (один файл) ..."
curl -L -C - --retry 5 --retry-delay 3 -o "$ISO_NAME" "$ARCHIVE_URL" || true
if ! check_hash; then
  echo "archive.org не дал целый файл - беру части с GitHub Release ..."
  rm -f "$ISO_NAME"
  for p in "${ISO_NAME}.001" "${ISO_NAME}.002"; do
    curl -L -C - --retry 5 --retry-delay 3 -o "$p" "$RELEASE_BASE/$p" || exit 1
  done
  cat "${ISO_NAME}.001" "${ISO_NAME}.002" > "$ISO_NAME"
fi
check_hash || { echo "SHA256 не сошёлся: $OUT_DIR/$ISO_NAME" >&2; exit 1; }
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
