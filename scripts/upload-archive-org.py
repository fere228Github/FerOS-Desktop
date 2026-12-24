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

IDENTIFIER = os.environ.get("FEROS_ARCHIVE_IDENTIFIER", "feros-desktop-1.1")
ROOT = Path(__file__).resolve().parent.parent
DEFAULT_ISO = ROOT / "out/feros-desktop-full-2026-12-24.iso"


def _pick_iso() -> Path:
    if DEFAULT_ISO.exists():
        return DEFAULT_ISO
    candidates = sorted((ROOT / "out").glob("feros-desktop-*.iso"), key=lambda x: x.stat().st_mtime, reverse=True)
    if candidates:
        return candidates[0]
    return DEFAULT_ISO


def main():
    iso = Path(sys.argv[1]) if len(sys.argv) > 1 else _pick_iso()
    if not iso.exists():
        print(f"нет файла: {iso}")
        sys.exit(1)
    # ia.upload() без явных ключей игнорирует конфиг сессии (auth из параметров) — читаем сами:
    # env IA_ACCESS_KEY_ID/IA_SECRET_ACCESS_KEY или [s3] в ~/.config/internetarchive/ia.ini
    access = os.environ.get("IA_ACCESS_KEY_ID")
    secret = os.environ.get("IA_SECRET_ACCESS_KEY")
    if not (access and secret):
        import configparser

        ini = Path.home() / ".config/internetarchive/ia.ini"
        if ini.exists():
            cp = configparser.ConfigParser()
            cp.read(ini)
            access = access or cp.get("s3", "access", fallback=None)
            secret = secret or cp.get("s3", "secret", fallback=None)
    if not (access and secret):
        print("Нет ключей archive.org. Возьми Access/Secret здесь: https://archive.org/account/s3.php")
        print("Дальше либо env IA_ACCESS_KEY_ID/IA_SECRET_ACCESS_KEY, либо ia configure (создаст ~/.config/internetarchive/ia.ini, секция [s3])")
        sys.exit(2)
    import internetarchive as ia

    metadata = {
        "title": "FerOS Desktop 1.1",
        "description": (
            "FerOS Desktop 1.1 - experimental live operating system based on Debian 13 (trixie) amd64 ISO. "
            "Custom Calamares installer, anonymity stack (Tor/I2P), gaming (Steam/Wine/Lutris/Gamescope), "
            "Android apps via Waydroid, built-in Telegram MTProto proxy (mtg). "
            "SHA256 fea217cf39eadb1a91f3eb46a84ee878690e2386f645a359b3d605f924b2edb3. "
            "Source: https://github.com/fere228Github/FerOS-Desktop"
        ),
        "creator": "fere228Github",
        "mediatype": "software",
        "collection": "opensource",
        "licenseurl": "https://www.gnu.org/licenses/gpl-3.0.html",
        "subject": "feros;debian;live-iso;linux;anonymity;gaming",
    }
    print(f"Заливаю {iso} ({iso.stat().st_size} bytes) в item {IDENTIFIER} ...")
    result = ia.upload(IDENTIFIER, files=str(iso), metadata=metadata, access_key=access, secret_key=secret, retries=3, verify=True)
    print("готово:", result)
    print(f"Страница: https://archive.org/details/{IDENTIFIER}")
    print(f"Файл: https://archive.org/download/{IDENTIFIER}/{iso.name}")


if __name__ == "__main__":
    main()
