#!/usr/bin/env python3
"""Скачать waydroid_1.6.3_all.deb с repo.waydro.id чанками (зеркало режет длинные коннекты).
python scripts/fetch-waydroid.py -> config/includes.chroot/usr/local/share/feros-pkgs/waydroid_1.6.3_all.deb
"""
import urllib.request
from pathlib import Path

URL = "https://repo.waydro.id/dists/noble/waydroid_1.6.3_all.deb"
OUT = Path(__file__).resolve().parent.parent / "config/includes.chroot/usr/local/share/feros-pkgs/waydroid_1.6.3_all.deb"
CHUNK = 20_000

OUT.parent.mkdir(parents=True, exist_ok=True)
total = None
pos = 0
with open(OUT, "wb") as f:
    while total is None or pos < total:
        end = pos + CHUNK - 1
        req = urllib.request.Request(URL, headers={"Range": f"bytes={pos}-{end}"})
        with urllib.request.urlopen(req, timeout=60) as r:
            if total is None:
                cr = r.headers.get("Content-Range", "")
                total = int(cr.split("/")[-1]) if "/" in cr else None
            data = r.read()
        if not data:
            break
        f.write(data)
        pos += len(data)
        print(f"{pos}/{total}")
print(f"done {pos} bytes -> {OUT}")
