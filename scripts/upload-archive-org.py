#!/usr/bin/env python3
"""Заливка образа FerOS Desktop на archive.org.

Нужны ключи аккаунта (Access/Secret): https://archive.org/account/s3.php
Задать env: IA_ACCESS_KEY, IA_SECRET_KEY (или положить ~/.config/internetarchive/ia.ini).

  pip install internetarchive
  python scripts/upload-archive-org.py
или свой файл: python scripts/upload-archive-org.py path\\to.iso
Публичная страница: https://archive.org/details/feros-desktop-1.0
Прямая ссылка на файл: https://archive.org/download/feros-desktop-1.0/<имя файла>
"""
import os
import sys
from pathlib import Path

IDENTIFIER = "feros-desktop-1.0"
ROOT = Path(__file__).resolve().parent.parent
DEFAULT_ISO = ROOT / "out/feros-desktop-full-2026-12-11.iso"


def main():
    iso = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_ISO
    if not iso.exists():
        print(f"нет файла: {iso}")
        sys.exit(1)
    if not (os.environ.get("IA_ACCESS_KEY") and os.environ.get("IA_SECRET_KEY")):
        ini = Path.home() / ".config/internetarchive/ia.ini"
        if not ini.exists():
            print("Нет ключей archive.org. Возьми Access/Secret здесь: https://archive.org/account/s3.php")
            print("Дальше либо env IA_ACCESS_KEY/IA_SECRET_KEY, либо ia configure (создаст", ini, ")")
            sys.exit(2)
    import internetarchive as ia

    metadata = {
        "title": "FerOS Desktop 1.0",
        "description": (
            "FerOS Desktop 1.0 - experimental live operating system based on Debian 13 (trixie) amd64 ISO. "
            "Custom Calamares installer, anonymity stack (Tor/I2P), gaming (Steam/Wine/Lutris/Gamescope), "
            "Android apps via Waydroid, built-in Telegram MTProto proxy (mtg). "
            "SHA256 db442b1f334017a7b6cdbf3200516231d8700def77fdc5525924aa56bdf41aa3. "
            "Source: https://github.com/fere228Github/FerOS-Desktop"
        ),
        "creator": "fere228Github",
        "mediatype": "software",
        "collection": "opensource",
        "licenseurl": "https://www.gnu.org/licenses/gpl-3.0.html",
        "subject": "feros;debian;live-iso;linux;anonymity;gaming",
    }
    print(f"Заливаю {iso} ({iso.stat().st_size} bytes) в item {IDENTIFIER} ...")
    result = ia.upload(IDENTIFIER, files=str(iso), metadata=metadata, retries=3, verify=True)
    print("готово:", result)
    print(f"Страница: https://archive.org/details/{IDENTIFIER}")
    print(f"Файл: https://archive.org/download/{IDENTIFIER}/{iso.name}")


if __name__ == "__main__":
    main()
