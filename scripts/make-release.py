#!/usr/bin/env python3
"""Подготовка релиза FerOS Desktop: SHA256, резка ISO <2 ГБ, release.json,
обновление констант в install-online.sh / install-online.ps1.

Использование:
  python scripts/make-release.py out/feros-desktop-full-2026-12-24.iso \
      --version 1.1 --tag v1.1.0 --archive-id feros-desktop-1.1
"""
import argparse
import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(8 * 1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("iso", type=Path)
    ap.add_argument("--version", default="1.1")
    ap.add_argument("--tag", default="v1.1.0")
    ap.add_argument("--archive-id", default="feros-desktop-1.1")
    ap.add_argument("--chunk", type=int, default=1_500_000_000)
    args = ap.parse_args()

    iso = args.iso
    if not iso.is_file():
        raise SystemExit(f"Нет ISO: {iso}")

    # Резка на части + SHA256SUMS.txt (как split-iso.py)
    out_sum = iso.with_name("SHA256SUMS.txt")
    h_all = hashlib.sha256()
    lines = []
    parts = []
    with iso.open("rb") as f:
        idx = 1
        while True:
            buf = f.read(args.chunk)
            if not buf:
                break
            h_all.update(buf)
            part = iso.with_name(f"{iso.name}.{idx:03d}")
            part.write_bytes(buf)
            ph = hashlib.sha256(buf).hexdigest()
            lines.append(f"{ph}  {part.name}")
            parts.append({"name": part.name, "sha256": ph, "size": len(buf)})
            print(f"{part.name} {len(buf)} {ph}")
            idx += 1
    full = h_all.hexdigest()
    lines.append(f"{full}  {iso.name}")
    out_sum.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"FULL {iso.name} sha256={full}")

    release = {
        "version": args.version,
        "tag": args.tag,
        "iso": iso.name,
        "sha256": full,
        "size": iso.stat().st_size,
        "archive_id": args.archive_id,
        "archive_url": f"https://archive.org/download/{args.archive_id}/{iso.name}",
        "archive_page": f"https://archive.org/details/{args.archive_id}",
        "release_url": f"https://github.com/fere228Github/FerOS-Desktop/releases/download/{args.tag}",
        "parts": [p["name"] for p in parts],
        "part_hashes": {p["name"]: p["sha256"] for p in parts},
    }
    manifest = ROOT / "release.json"
    manifest.write_text(json.dumps(release, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")

    # Обновление констант онлайн-установщиков
    sh = ROOT / "install-online.sh"
    s = sh.read_text(encoding="utf-8")
    s = re.sub(r'^ARCHIVE_URL=.*$', f'ARCHIVE_URL="{release["archive_url"]}"', s, flags=re.M)
    s = re.sub(r'^RELEASE_BASE=.*$', f'RELEASE_BASE="{release["release_url"]}"', s, flags=re.M)
    s = re.sub(r'^EXPECTED=.*$', f'EXPECTED="{full}"', s, flags=re.M)
    s = re.sub(r'^ISO_NAME=.*$', f'ISO_NAME="{iso.name}"', s, flags=re.M)
    s = s.replace('"${ISO_NAME}.001" "${ISO_NAME}.002"',
                  " ".join(f'"{iso.name}.{i:03d}"' for i in range(1, len(parts) + 1)))
    sh.write_text(s, encoding="utf-8", newline="\n")

    ps1 = ROOT / "install-online.ps1"
    s = ps1.read_text(encoding="utf-8")
    s = re.sub(r'^(\s*\[string\]\$ExpectedHash = ).*$', rf'\1"{full}"', s, flags=re.M)
    s = re.sub(r'^\$IsoName = .*$', f'$IsoName = "{iso.name}"', s, flags=re.M)
    s = re.sub(r'^\$ArchiveUrl = .*$', f'$ArchiveUrl = "{release["archive_url"]}"', s, flags=re.M)
    s = re.sub(r'^\$ReleaseBase = .*$', f'$ReleaseBase = "https://github.com/fere228Github/FerOS-Desktop/releases/download/{args.tag}"', s, flags=re.M)
    s = re.sub(r'^\$Parts = @\(.*\)$', '$Parts = @(' + ", ".join(f'"{p["name"]}"' for p in parts) + ')', s, flags=re.M)
    ps1.write_text(s, encoding="utf-8", newline="\n")

    # Обновление идентификатора archive.org в скрипте загрузки
    up = ROOT / "scripts/upload-archive-org.py"
    s = up.read_text(encoding="utf-8")
    s = re.sub(r'^IDENTIFIER = .*$', f'IDENTIFIER = os.environ.get("FEROS_ARCHIVE_IDENTIFIER", "{args.archive_id}")', s, flags=re.M)
    s = re.sub(r'^DEFAULT_ISO = .*$', f'DEFAULT_ISO = ROOT / "out/{iso.name}"', s, flags=re.M)
    s = re.sub(r'"title": "FerOS Desktop .*?",', f'"title": "FerOS Desktop {args.version}",', s)
    s = re.sub(r'"FerOS Desktop .*? - experimental', f'"FerOS Desktop {args.version} - experimental', s)
    s = re.sub(r'SHA256 [0-9a-f]{64}', f'SHA256 {full}', s)
    up.write_text(s, encoding="utf-8", newline="\n")

    print(f"release.json + installers updated (parts={len(parts)})")


if __name__ == "__main__":
    main()
