#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Recompose a frame by moving its offset until both edges land on a boundary.

The captures are full-page screenshots, so a frame's offset chooses which part
of the page sits in the card. A frame that fails the band test is usually a
frame whose offset happens to leave a card's worth of empty canvas below the
card, and the fix is a different offset, not a shorter set.

Both edges are scored, because moving the offset moves the top as well as the
bottom:

  bottom  the twelve rows above the card's bottom border must be paper, read
          from the rendered frame. Not from a sidecar: the sidecar's cut row was
          computed from a mapping the renderer does not use, and on the
          13ee251e set it reported rows inside real gaps while the frame cut
          through a card.
  top     the offset itself must be a row the capture has nothing on - a gap
          between two cards, or the page above the first one. A frame whose
          bottom lands in a gap but whose top opens mid-box is broken in a
          place that is harder to see, so a candidate has to pass both.

A frame with no offset that satisfies both is reported as having none, and that
is the honest answer rather than a frame that trades one defect for another.

    python3 offset_solve.py --profile apple --only 02,03,06
"""
import argparse, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import render, set_config as cfg, canvas2, card_gaps
from PIL import Image
import numpy as np

PAPER = np.array([251, 245, 241])
PROFILES = {"apple": (cfg.APPLE, "apple"), "play": (cfg.PLAY, "play"), "ipad": (cfg.IPAD, "ipad")}


def paper_above_edge(png, inset, bottom, rows=12, tol=18):
    a = np.array(Image.open(png).convert("RGB")).astype(int)
    strip = a[max(0, bottom - rows - 6):max(0, bottom - 6), inset + 12:a.shape[1] - inset - 12, :]
    return float((np.abs(strip - PAPER).max(axis=2) > tol).mean())


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--profile", required=True, choices=list(PROFILES))
    ap.add_argument("--langs", default="en,ar")
    ap.add_argument("--only", default="")
    ap.add_argument("--out", default="/tmp/offset_solve")
    ap.add_argument("--report", default="/tmp/offset_report.json")
    args = ap.parse_args()

    items, profile = PROFILES[args.profile]
    pr = canvas2.PROFILES[profile]
    H, floor, inset = pr["H"], pr["bottom"], pr["inset"]
    render.ROOT = render.repo_root()
    fonts = os.path.join(render.ROOT, "assets", "fonts", "almarai")
    if os.path.isdir(fonts):
        os.environ["APP_FONT_DIR"] = fonts
    os.makedirs(args.out, exist_ok=True)
    only = [int(x) for x in args.only.split(",") if x.strip()]
    report = {}
    for lang in [x for x in args.langs.split(",") if x]:
        for i, shot in enumerate(items, start=1):
            if only and i not in only:
                continue
            name = "%s|%s|%02d" % (profile, lang, i)
            cap = render.capture_path(shot[0], lang, profile)
            gaps = card_gaps.analyse(cap)[1]
            cands = [0] + [g[0] for g in gaps]
            best = None
            for off in cands:
                trial = list(shot)
                while len(trial) < 6:
                    trial.append(None)
                trial[1] = (off, off)
                trial[5] = (floor, floor)
                png = os.path.join(args.out, "%s_%02d_%d.png" % (lang, i, off))
                try:
                    render.frame(tuple(trial), lang, png, profile=profile)
                except SystemExit as e:
                    print("refused %s offset=%d: %s" % (name, off, e), flush=True)
                    continue
                ink = paper_above_edge(png, inset, floor)
                band = round(100.0 * (H - floor) / H, 1)
                if ink <= 0.02:
                    best = dict(offset=off, ink=round(ink, 3), band=band, png=png)
                    break
            report[name] = best or dict(offset=None, ink=None, band=None)
            r = report[name]
            print("%-16s offset=%s ink=%s band=%s" % (name, r["offset"], r["ink"], r["band"]), flush=True)
            json.dump(report, open(args.report, "w"), indent=1)
    print("solved %d of %d" % (sum(1 for v in report.values() if v["offset"] is not None), len(report)))


if __name__ == "__main__":
    main()
