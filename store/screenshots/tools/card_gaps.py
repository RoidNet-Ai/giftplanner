#!/usr/bin/env python3
"""Rows that lie between two cards: the only legal place to cut a frame.

A page gap cannot be found by colour alone. In this app the card fill and the
page background are the same cream, so a row between two lines of text inside a
card is just as uniform as the row between two cards - which is how a cut landed
through the top of the next legend chip and through a row of the timeline.

The difference is the card's own border. A card's top edge is a long horizontal
run of the border colour, and so is its bottom edge. A legal cut is a uniform
row that sits between a card's bottom border and the next card's top border -
close to both, so it cannot be a text gap deep inside one card.

  python3 card_gaps.py capture.png [--json]
"""
import json
import sys
from collections import Counter

import numpy as np
from PIL import Image


def analyse(path, tol=2, border_tol=14, border_share=0.55, gap_max=26):
    # A capture with an alpha channel converts to black, and a black page makes
    # every row "not paper" - the detector then reports no gaps at all. Composite
    # over white before anything is read.
    im = Image.open(path)
    if im.mode in ("RGBA", "LA", "P"):
        im = im.convert("RGBA")
        base = Image.new("RGB", im.size, (255, 255, 255))
        base.paste(im, (0, 0), im)
    else:
        base = im.convert("RGB")
    a = np.array(base).astype(int)
    h, w, _ = a.shape
    flat = a.reshape(h, -1, 3)
    uniform = (flat.max(axis=1) == flat.min(axis=1)).all(axis=1)
    counts = Counter(map(tuple, flat[uniform][:, 0])) if uniform.any() else Counter()
    paper = np.array(counts.most_common(1)[0][0] if counts else a[2, 2])

    is_paper = (np.abs(a - paper).max(axis=2) <= tol).all(axis=1)
    # A border row: a long run of pixels that are not paper but are close to it -
    # the card's hairline, not text. Text is far from paper in luminance and
    # never spans most of the card's width on its own.
    diff = np.abs(a - paper).max(axis=2)
    borderish = (diff > tol) & (diff < 46)
    border_rows = borderish.sum(axis=1) > w * border_share

    gaps = []
    start = None
    for y in range(h):
        if is_paper[y] and start is None:
            start = y
        elif not is_paper[y] and start is not None:
            end = y - 1
            above = next((yy for yy in range(start - 1, max(-1, start - gap_max - 1), -1)
                          if border_rows[yy]), None)
            below = next((yy for yy in range(end + 1, min(h, end + gap_max + 1))
                          if border_rows[yy]), None)
            if above is not None and below is not None:
                gaps.append((start, end))
            start = None
    return tuple(int(v) for v in paper), gaps


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args:
        raise SystemExit(__doc__)
    paper, gaps = analyse(args[0])
    if "--json" in sys.argv:
        print(json.dumps({"paper": paper, "gaps": gaps}))
        return 0
    print(f"{args[0]}: page {paper}, {len(gaps)} inter-card gap(s)")
    for s, e in gaps:
        if e > 1000:
            print(f"  {s}..{e} (mid {(s + e) // 2}, height {e - s + 1})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
