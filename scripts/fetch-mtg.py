#!/usr/bin/env python3
"""Скачать mtg (9seconds/mtg) для linux-amd64 без GitHub API (rate limit).
Тег берём редиректом /releases/latest, ассеты — expanded_assets HTML.
python scripts/fetch-mtg.py -> .../feros-pkgs/mtg (ELF, если ассет .tar.gz — распаковать и положить бинарь)
"""
import io
import re
import tarfile
import urllib.request
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "config/includes.chroot/usr/local/share/feros-pkgs/mtg"


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "FerOS-build"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.geturl(), r.read()


latest_url, _ = get("https://github.com/9seconds/mtg/releases/latest")
tag = latest_url.rstrip("/").split("/")[-1]
_, html = get(f"https://github.com/9seconds/mtg/releases/expanded_assets/{tag}")
names = sorted(set(re.findall(r"/9seconds/mtg/releases/download/" + re.escape(tag) + r"/([^\"?#<]+)", html.decode())))
asset = next(n for n in names if "linux" in n and "amd64" in n)
print("tag:", tag, "asset:", asset)
_, data = get(f"https://github.com/9seconds/mtg/releases/download/{tag}/{asset}")
OUT.parent.mkdir(parents=True, exist_ok=True)
if asset.endswith((".tar.gz", ".tgz")):
    tf = tarfile.open(fileobj=io.BytesIO(data), mode="r:gz")
    member = next(m for m in tf.getmembers() if m.isfile() and m.name.rstrip("/").endswith("mtg"))
    data = tf.extractfile(member).read()
OUT.write_bytes(data)
print("saved", OUT, len(data), "bytes, magic:", data[:4])
