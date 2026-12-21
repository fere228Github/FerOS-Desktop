#!/usr/bin/env bash
# Конвертирует branding/logo.svg в PNG для Calamares/брендинга.
# Использование: ./scripts/make-logo-png.sh [size_px] [output.png]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SIZE="${1:-512}"
OUT="${2:-$ROOT/branding/logo-${SIZE}.png}"
SVG="$ROOT/branding/logo.svg"

[[ -f "$SVG" ]] || { echo "Нет $SVG" >&2; exit 1; }
mkdir -p "$(dirname "$OUT")"

if command -v rsvg-convert >/dev/null 2>&1; then
  rsvg-convert -w "$SIZE" -h "$SIZE" "$SVG" -o "$OUT"
elif command -v inkscape >/dev/null 2>&1; then
  inkscape "$SVG" --export-type=png --export-filename="$OUT" -w "$SIZE" -h "$SIZE" >/dev/null
elif command -v magick >/dev/null 2>&1; then
  magick -background none -density 384 "$SVG" -resize "${SIZE}x${SIZE}" "$OUT"
else
  echo "Нужен rsvg-convert, inkscape или ImageMagick (magick)" >&2
  exit 1
fi

echo "OK: $OUT"