#!/usr/bin/env python3
"""Режет образ ISO на части <2 ГБ для GitHub Release-ассетов + считает SHA256 частей.
Использование: python scripts/split-iso.py out\\feros-desktop-full-2026-12-11.iso [chunk_bytes]
Сборка обратно: Linux/macOS: cat feros-*.iso.001 feros-*.iso.002 > feros.iso
                Windows: copy /b feros-*.iso.001+feros-*.iso.002 feros.iso
"""
import hashlib
import sys
from pathlib import Path

src = Path(sys.argv[1])
chunk = int(sys.argv[2]) if len(sys.argv) > 2 else 1_500_000_000
out_sum = src.with_name("SHA256SUMS.txt")

h_all = hashlib.sha256()
lines = []
with src.open("rb") as f:
    idx = 1
    while True:
        buf = f.read(chunk)
        if not buf:
            break
        h_all.update(buf)
        part = src.with_name(f"{src.name}.{idx:03d}")
        part.write_bytes(buf)
        h = hashlib.sha256(buf).hexdigest()
        lines.append(f"{h}  {part.name}")
        print(f"{part.name} {len(buf)} {h}")
        idx += 1
full = h_all.hexdigest()
lines.append(f"{full}  {src.name}")
out_sum.write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"FULL {src.name} sha256={full}")
print(f"parts={idx - 1} sums={out_sum}")
