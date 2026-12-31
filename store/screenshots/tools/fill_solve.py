#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Find the lowest card bottom whose cut lands in paper, by reading the frame.

Why this reads the frame and not the sidecar: the sidecar's `capture_row_at_cut`
was computed from a mapping the renderer does not use, so on the 13ee251e set it
reported cut rows that sat inside real gaps while the rendered frame cut through
a card. The number was legal on paper and wrong in the picture, and every bottom
"solved against a gap" from it inherited the error. The frame is the only thing
that cannot disagree with itself, so the test is taken from its pixels.

The test: the twelve rows immediately above the card's bottom border must be
paper. The border row itself is excluded - every card has an edge there, so
including it would fail every frame. Content in that strip means the cut went
through a card and the candidate is rejected.

The search starts at the set's shared bottom line and steps upward, because the
failure mode is a cut too low, and it stops at the first paper strip. The cost of
stepping up is fill, so the dead band is recomputed from the accepted bottom and
returned with it; a frame can pass the cut test and still fail the band.

    python3 fill_solve.py --profile apple
    python3 fill_solve.py --profile play --step 6 --max-steps 80
"""
import argparse, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import render, set_config as cfg, canvas2
from PIL import Image
import numpy as np

PAPER = np.array([251, 245, 241])
PROFILES = {
    "apple": (cfg.APPLE, "apple"),
    "play": (cfg.PLAY, "play"),
    "ipad": (cfg.IPAD, "ipad"),
}


def paper_above_edge(png, inset, bottom, rows=12, tol=18):
    """Share of the strip above the card's bottom border that is paper."""
    a = np.array(Image.open(png).convert("RGB")).astype(int)
    strip = a[max(0, bottom - rows - 6):max(0, bottom - 6), inset + 12:a.shape[1] - inset - 12, :]
    ink = (np.abs(strip - PAPER).max(axis=2) > tol).mean()
    return float(ink)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--profile", required=True, choices=list(PROFILES))
    ap.add_argument("--step", type=int, default=8)
    ap.add_argument("--max-steps", type=int, default=80)
    ap.add_argument("--langs", default="en,ar")
    ap.add_argument("--out", default="/tmp/fill_solve")
    ap.add_argument("--report", default="/tmp/fill_report.json")
    args = ap.parse_args()

    items, profile = PROFILES[args.profile]
    pr = canvas2.PROFILES[profile]
    H, floor, inset = pr["H"], pr["bottom"], pr["inset"]
    render.ROOT = render.repo_root()
    fonts = os.path.join(render.ROOT, "assets", "fonts", "almarai")
    if os.path.isdir(fonts):
        os.environ["APP_FONT_DIR"] = fonts
    os.makedirs(args.out, exist_ok=True)

    report = {}
    for lang in [x for x in args.langs.split(",") if x]:
        for i, shot in enumerate(items, start=1):
            name = "%s|%s|%02d" % (profile, lang, i)
            bottom = floor
            best = None
            for step in range(args.max_steps + 1):
                cand = bottom - step * args.step
                if cand <= 400:
                    break
                trial = list(shot)
                while len(trial) < 6:
                    trial.append(None)
                trial[5] = (cand, cand)
                png = os.path.join(args.out, "%s_%02d.png" % (lang, i))
                try:
                    render.frame(tuple(trial), lang, png, profile=profile)
                except SystemExit as e:
                    print("render refused %s: %s" % (name, e))
                    break
                ink = paper_above_edge(png, inset, cand)
                if ink <= 0.02:
                    best = dict(bottom=cand, steps=step, ink=round(ink, 3),
                                band=round(100.0 * (H - cand) / H, 1))
                    break
            report[name] = best or dict(bottom=None, steps=None, ink=None, band=None)
            r = report[name]
            print("%-18s bottom=%s steps=%s ink=%s band=%s" %
                  (name, r["bottom"], r["steps"], r["ink"], r["band"]), flush=True)
            # Written after every frame: a run cut short still leaves the frames
            # it did solve, instead of a report that never existed.
            json.dump(report, open(args.report, "w"), indent=1)
    json.dump(report, open(args.report, "w"), indent=1)
    ok = [k for k, v in report.items() if v["bottom"]]
    print("accepted %d of %d" % (len(ok), len(report)))


if __name__ == "__main__":
    main()
