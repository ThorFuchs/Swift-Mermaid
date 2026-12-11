# SPDX-License-Identifier: Apache-2.0
"""Pixel comparison of renderings against the Chromium reference.

diff% = share of "content" pixels (non-white in either image) whose colour differs by more
than THRESHOLD in any channel, after cropping both images to the common size. Antialiasing
differences alone typically give a few percent; missing or misplaced text gives far more.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

THRESHOLD = 64
root = Path(sys.argv[1])
out, rust = root / (sys.argv[2] if len(sys.argv) > 2 else "out"), root / (sys.argv[3] if len(sys.argv) > 3 else "rust")


def load(path):
    image = Image.open(path).convert("RGBA")
    white = Image.new("RGBA", image.size, (255, 255, 255, 255))
    return np.asarray(Image.alpha_composite(white, image).convert("RGB")).astype(np.int16)


def diff(a_path, b_path):
    if not a_path.exists() or not b_path.exists():
        return None
    a, b = load(a_path), load(b_path)
    h, w = min(a.shape[0], b.shape[0]), min(a.shape[1], b.shape[1])
    size_delta = (abs(a.shape[0] - b.shape[0]), abs(a.shape[1] - b.shape[1]))
    a, b = a[:h, :w], b[:h, :w]
    content = (a.min(axis=2) < 250) | (b.min(axis=2) < 250)
    changed = (np.abs(a - b).max(axis=2) > THRESHOLD) & content
    return round(100 * changed.sum() / max(content.sum(), 1), 1), size_delta


rows = []
names = sorted({p.name.split(".")[0] for p in out.glob("*.raw.svg")})
for name in names:
    ref = out / f"{name}.raw.chrome.png"
    row = {"name": name}
    if name.startswith("echarts-"):
        row["resvg"] = diff(ref, rust / f"{name}.raw.resvg.png")
        row["pdf"] = diff(ref, rust / f"{name}.raw.pdf.png")
    else:
        row["raw.resvg"] = diff(ref, rust / f"{name}.raw.resvg.png")
        row["flat.chrome"] = diff(ref, out / f"{name}.flat.chrome.png")
        row["flat.resvg"] = diff(ref, rust / f"{name}.flat.resvg.png")
        row["flat.pdf"] = diff(ref, rust / f"{name}.flat.pdf.png")
        row["native.chrome"] = diff(ref, out / f"{name}.native.chrome.png")
        native_ref = out / f"{name}.native.chrome.png"
        row["native.pdf vs native.chrome"] = diff(native_ref, rust / f"{name}.native.pdf.png")
    rows.append(row)

json.dump(rows, open(root / "compare.json", "w"), indent=1)
columns = [c for c in rows[0].keys() if c != "name"] if rows else []
for group in (["echarts"], ["mermaid"]):
    subset = [r for r in rows if r["name"].startswith("echarts-") == (group == ["echarts"])]
    if not subset:
        continue
    cols = [c for c in subset[0].keys() if c != "name"]
    print(f"{'':28}" + "".join(f"{c:>18}" for c in cols))
    for r in subset:
        cells = []
        for c in cols:
            v = r[c]
            cells.append(f"{'—':>18}" if v is None else f"{(str(v[0]) + '%' + ('*' if max(v[1]) > 4 else '')):>18}")
        print(f"{r['name']:28}" + "".join(cells))
    print()
print("* = image sizes differ by more than 4 px (layout/size mismatch)")
