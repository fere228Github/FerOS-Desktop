#!/usr/bin/env bash
# FerOS Online Installer (Linux/macOS)
# Основной источник: archive.org (один файл). Fallback: GitHub Release (2 части <2ГБ).
# Скачивает образ, сверяет SHA256 и при --write пишет флешку.
#   ./install-online.sh                 # только скачать + проверить
#   sudo ./install-online.sh --write /dev/sdX
set -uo pipefail

ARCHIVE_URL="https://archive.org/download/feros-desktop-1.1/feros-desktop-full-2026-12-24.iso"
RELEASE_BASE="https://github.com/fere228Github/FerOS-Desktop/releases/download/v1.1.0"
EXPECTED="fea217cf39eadb1a91f3eb46a84ee878690e2386f645a359b3d605f924b2edb3"
ISO_NAME="feros-desktop-full-2026-12-24.iso"
OUT_DIR="${HOME}/Downloads/FerOS"
WRITE_DEV=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --write)
      shift
      WRITE_DEV="${1:-}"
      ;;
    --write=*)
      WRITE_DEV="${1#--write=}"
      ;;
    --out-dir)
      shift
      OUT_DIR="${1:-$OUT_DIR}"
      ;;
    --out-dir=*)
      OUT_DIR="${1#--out-dir=}"
      ;;
    -h|--help)
      echo "Usage: $0 [--out-dir DIR] [--write /dev/sdX]"
      exit 0
      ;;
    *)
      echo "Неизвестный аргумент: $1" >&2
      exit 2
      ;;
  esac
  shift
done

mkdir -p "$OUT_DIR"
cd "$OUT_DIR"

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  else
    echo "Нужен sha256sum или shasum" >&2
    return 1
  fi
}

check_hash() { [[ -f "$ISO_NAME" ]] && [[ "$(sha256_of "$ISO_NAME")" == "$EXPECTED" ]]; }

echo "Пробую archive.org (один файл) ..."
curl -L -C - --retry 5 --retry-delay 3 -o "$ISO_NAME" "$ARCHIVE_URL" || true
if ! check_hash; then
  echo "archive.org не дал целый файл - беру части с GitHub Release ..."
  rm -f "$ISO_NAME"
  for p in "feros-desktop-full-2026-12-24.iso.001" "feros-desktop-full-2026-12-24.iso.002"; do
    curl -L -C - --retry 5 --retry-delay 3 -o "$p" "$RELEASE_BASE/$p" || { echo "скачивание $p упало" >&2; exit 1; }
  done
  cat "feros-desktop-full-2026-12-24.iso.001" "feros-desktop-full-2026-12-24.iso.002" > "$ISO_NAME"
fi
check_hash || { echo "SHA256 не сошёлся: $OUT_DIR/$ISO_NAME" >&2; exit 1; }
echo "OK: $OUT_DIR/$ISO_NAME (SHA256 совпал)"

if [[ -n "$WRITE_DEV" ]]; then
  [[ -b "$WRITE_DEV" ]] || { echo "не блочное устройство: $WRITE_DEV" >&2; exit 1; }
  if command -v lsblk >/dev/null 2>&1; then
    lsblk "$WRITE_DEV"
  else
    echo "Устройство: $WRITE_DEV"
  fi
  read -r -p "ВСЁ на $WRITE_DEV будет стёрто. Введи ERASE для подтверждения: " confirm
  [[ "$confirm" == "ERASE" ]] || { echo "отменено"; exit 1; }
  if [[ "$(id -u)" -eq 0 ]]; then
    dd if="$ISO_NAME" of="$WRITE_DEV" bs=4M status=progress conv=fsync
  else
    sudo dd if="$ISO_NAME" of="$WRITE_DEV" bs=4M status=progress conv=fsync
  fi
  sync
  echo "Готово. Загружайся с $WRITE_DEV (UEFI) и ставь FerOS."
fi
