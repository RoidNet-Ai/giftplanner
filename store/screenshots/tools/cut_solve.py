#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Solve each frame's offset so the card fills the canvas and ends in a gap.

The defect this fixes is not a cut that is too high - it is a bottom line set
too high. giftplanner's tablet frames declare bottoms of 1763, 1621 and 1807 on
a 2752 canvas, so 35.9%, 41.1% and 34.3% of the frame is canvas below the card
before anything is drawn. `fill_solve.py` cannot fix that: it searches for a
bottom to cut *upward* to, which only makes the canvas gap larger.

So the bottom goes to the frame's edge and the offset is what gets solved. The
card then shows the capture from the chosen row down; the offset is picked so a
page boundary - a real gap between one card's bottom border and the next card's
top border - sits just above the frame's bottom edge, and the top of the crop
sits in a gap of its own so the card's top edge does not slice a card.

Two things make this cheap, and both matter because a render here costs 4.9s:

  * a cut only truncates - the capture is drawn from the card's top, and the
    card's top comes from the caption rather than the card's height, so nothing
    above the cut moves. The search is a scan of the capture's own ink profile,
    not a search over renders.
  * the layout numbers come from the composer (canvas2.canvas_html fills them
    into meta without drawing anything), so this tool never re-derives the
    geometry and cannot drift from the renderer.


Three corrections this tool had to make to its own first design, kept here because
the next person will make the same two mistakes in the same order:

  1. Snapping the crop's top into a gap after choosing the bottom breaks the
     alignment, and the composer says so: "CUT ar_01.png row=3993 is not paper".
     Both edges have to be chosen together, so the search is over every offset.
  2. "No ink" is not the edge rule. render._paper_row wants the app's paper all
     the way across, so a row between two text lines inside a white card passes
     an ink test and still slices the card. Judged with the composer's own rule,
     the legal count on the tablet set fell from ten of twelve to four: those
     pages are card-dense to their own bottom.
  3. The bottoms the set declares (1763, 1621 on a 2752 canvas) are not numbers
     somebody set too high - they are the last legal places to end. The fix for
     the frames that remain is to change where the page ends, not to find a
     better row on the same page.

    python3 cut_solve.py --profile ipad            # solve and render
    python3 cut_solve.py --profile ipad --dry-run  # the table, no renders
"""
import argparse, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import render, set_config as cfg, canvas2
from PIL import Image

SETS = {"apple": lambda: cfg.APPLE, "play": lambda: cfg.PLAY,
        "ipad": lambda: getattr(cfg, "IPAD", cfg.APPLE)}

MIN_GAP = 24      # a page boundary, in capture rows
MIN_TOP_GAP = 8   # the crop's top edge must land in a gap too
SLACK = 12        # rows of gap left below the last card at the frame's edge


def gaps(ink, min_rows=MIN_GAP):
    """(start, end) of every run of ink-free rows at least min_rows long."""
    out, i, h = [], 0, len(ink)
    while i < h:
        if ink[i] == 0:
            j = i
            while j < h and ink[j] == 0:
                j += 1
            if j - i >= min_rows:
                out.append((i, j - 1))
            i = j
        else:
            i += 1
    return out


def last_ink(ink, lo, hi):
    """The last row carrying ink in [lo, hi], or lo if the window is bare."""
    for y in range(min(hi, len(ink) - 1), lo - 1, -1):
        if ink[y] > 0:
            return y
    return lo


def solve(shot, lang, profile, pal, name):
    capture = shot[0]
    cap_en, cap_ar = shot[2], shot[3]
    caption = cap_en if lang == "en" else cap_ar
    src = render.capture_path(capture, lang, profile)
    im = Image.open(src)
    paper = cfg.APP["palette"]["paper"]
    # The composer's own edge rule, not a nearby one: a row is a legal cut only
    # when it is the app's paper all the way across. "No ink" is not enough -
    # a cut between two text lines inside a white card carries no ink and still
    # slices the card - and the composer checks this itself after every render,
    # so a solver with a looser test produces offsets the composer refuses.
    # Same rule and same tolerance as render._paper_row, vectorised: calling it
    # per row over a 3096x4128 capture does not finish inside a minute.
    import numpy as np
    want = tuple(int(paper[i:i + 2], 16) for i in (1, 3, 5))
    rgba = im.convert("RGBA")
    flat = Image.new("RGB", rgba.size, want)
    flat.paste(rgba, (0, 0), rgba)
    a = np.asarray(flat, dtype=np.int16)[:, ::5, :]
    ok = (np.abs(a - np.array(want, dtype=np.int16)).max(axis=2) <= 6).all(axis=1)
    ink = [0 if bool(v) else 1 for v in ok]
    # The top edge is judged by the composer's own crop test, which is the ink
    # rule at a stride of four - a thinner line than the paper test's stride of
    # five can slip past the paper scan and the composer then refuses the crop:
    # "crop top at row 712 cuts through a line". Both tests are the composer's,
    # used where the composer uses them.
    ink_top = render._ink_rows(im)
    pr = canvas2.PROFILES[profile]
    meta = {}
    canvas2.canvas_html(pal, lang, name, caption, "", "", motif=cfg.APP["motif"],
                        profile=profile, meta=meta)
    phone_top = meta["phone_top"]
    bleed = int(30 * pr["W"] / 1290)
    phone_h = pr["H"] + bleed - phone_top
    k = pr["screen_w"] * pr["phone_scale"] / float(im.width)
    rows = phone_h / k
    all_gaps = gaps(ink, 8)
    page_gaps = gaps(ink)
    best = None
    # Every offset, not only the gap starts: the two edges have to be chosen
    # together, and a coarse grid of candidate offsets misses the pairs that
    # line up. 606 rows of search here costs nothing because none of them is a
    # render.
    top_ok = [False] * len(ink)
    for y in range(1, len(ink) - 1):
        top_ok[y] = not (ink_top[y - 1] > 0 and ink_top[y] > 0)
    # Row zero is the capture's own top edge, not a cut.
    if top_ok:
        top_ok[0] = True
    bottom_ok = [False] * len(ink)
    for gs, ge in page_gaps:
        for y in range(gs, min(ge + 1, len(ink))):
            bottom_ok[y] = True
    best = None
    for off in range(0, max(1, int(im.height - rows) + 1)):
        if not top_ok[off]:
            continue
        brow = min(int(round(off + rows)), im.height)
        # The capture's own last row is not a cut - the composer's rule says so -
        # and on a 9:16 Play canvas the card shows the whole capture, so that
        # edge is the only bottom there is.
        if brow > im.height:
            continue
        if brow < im.height - 1 and not bottom_ok[brow]:
            continue
        end = last_ink(ink, off, brow)
        band = (brow - end) / rows
        if band > 0.25:
            continue
        score = (band, -off)
        if best is None or score < best[0]:
            best = (score, off, brow, band)
    if best is not None:
        _, off, brow, band = best
        gap = next((g for g in page_gaps if g[0] <= brow <= g[1]), (brow, brow))
        return dict(capture=capture, lang=lang, offset=int(off),
                    gap=[int(gap[0]), int(gap[1])], rows=int(round(rows)),
                    phone_top=int(phone_top), phone_h=int(phone_h),
                    dead_band=round(100 * band, 1))
    if best is None:
        # No page boundary low enough: the screen is card-dense to its own
        # bottom. Then the frame ends on the capture's own last row, which is
        # not a cut at all - the composer's rule says so - and the page reads as
        # running off the bottom edge rather than stopping in the middle of a
        # card. This is what the band mechanism exists for, but here it needs no
        # crop: the offset alone puts the screen's own end at the frame's edge.
        off = int(round(im.height - rows))
        if off >= 0 and off < im.height:
            end = last_ink(ink, off, int(off + rows))
            band = (off + rows - end) / rows
            if band <= 0.25:
                best = ((band, 0), off, im.height - 1, im.height - 1, band)
    if best is None:
        return None
    _, off, gs, ge, band = best
    return dict(capture=capture, lang=lang, offset=int(off),
                gap=[int(gs), int(ge)], rows=int(round(rows)),
                phone_top=int(phone_top), phone_h=int(phone_h),
                dead_band=round(100 * band, 1))
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--profile", required=True, choices=list(SETS))
    ap.add_argument("--langs", default="en,ar")
    ap.add_argument("--out", default="/tmp/cut_solve")
    ap.add_argument("--table", default="/tmp/cut_table.json")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()
    profile = args.profile
    items = SETS[profile]()
    render.ROOT = render.repo_root()
    fonts = os.path.join(render.ROOT, "assets", "fonts", "almarai")
    if os.path.isdir(fonts):
        os.environ["APP_FONT_DIR"] = fonts
    pal, name_en, name_ar = render.pal(), cfg.APP["name_en"], cfg.APP["name_ar"]
    pr = canvas2.PROFILES[profile]
    edge = pr["H"] + int(30 * pr["W"] / 1290)
    os.makedirs(args.out, exist_ok=True)
    table = []
    for lang in [x for x in args.langs.split(",") if x]:
        for i, shot in enumerate(items, start=1):
            name = name_en if lang == "en" else name_ar
            r = solve(shot, lang, profile, pal, name)
            if r is None:
                print("%02d %s  no legal offset" % (i, lang), flush=True)
                table.append(dict(frame="%02d" % i, lang=lang, solved=False))
                continue
            r["frame"] = "%02d" % i
            r["config_bottom"] = (shot[5] if len(shot) > 5 else None)
            if not args.dry_run:
                trial = list(shot)
                while len(trial) < 6:
                    trial.append(None)
                trial[1] = (r["offset"], r["offset"])
                trial[4] = None
                trial[5] = (edge, edge)
                png = os.path.join(args.out, "%s_%02d.png" % (lang, i))
                render.frame(tuple(trial), lang, png, profile=profile)
                r["png"] = png
            table.append(r)
            print("%02d %-2s offset=%-5d gap=%s rows=%d dead_band=%.1f%%"
                  % (i, lang, r["offset"], r["gap"], r["rows"], r["dead_band"]),
                  flush=True)
            json.dump(table, open(args.table, "w"), indent=1)
    json.dump(table, open(args.table, "w"), indent=1)
    print("solved %d of %d" % (len([t for t in table if t.get("offset") is not None]),
                               len(table)))


if __name__ == "__main__":
    main()
