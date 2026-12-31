# -*- coding: utf-8 -*-
"""Solve each frame's bottom by rendering candidates and measuring the result.

The geometry can be derived on paper and still disagree with the rule the set is
judged by, so this does what the gap detector does: it renders a candidate, reads
the row the frame actually cut from the sidecar, and keeps the first candidate
whose row falls inside an inter-card gap.

    python3 cut_ladder.py apple [max_frames]
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from PIL import Image

import card_gaps
import render
import set_config as cfg

CAP = {"apple": "store/captures", "play": "store/captures_play", "ipad": "store/captures_tablet"}
FOLDER = {"apple": "app-store", "play": "google-play", "ipad": "app-store-ipad"}
LISTS = {"apple": "APPLE", "play": "PLAY", "ipad": "IPAD"}
PW = {"apple": 1158, "play": 790, "ipad": 1600}
H = {"apple": 2760, "play": 1890, "ipad": 2720}


def sidecar(path):
    j = path.replace(".png", ".json")
    if not os.path.exists(j):
        return None
    with open(j) as fh:
        return json.load(fh)


def in_gap(row, gaps):
    return any(a - 2 <= row <= b + 2 for a, b in gaps)


def persist(prof, results):
    """Write the accepted bottoms back into set_config, so a re-render keeps them."""
    path = os.path.join(HERE, "set_config.py")
    s = open(path, encoding="utf-8").read()
    name = LISTS[prof]
    a = s.index(name + " = [")
    e = s.index("]", a)
    seg = s[a:e]
    ents = list(re.finditer(r"\('(\w+)', \((\d+), (\d+)\),\s*(\"[^\"]*\"|'[^']*'),\s*(\"[^\"]*\"|'[^']*'),\s*None, \((\d+), (\d+)\)\),", seg))
    for idx, lang, bottom in results:
        m = ents[idx - 1]
        bots = [int(m.group(6)), int(m.group(7))]
        bots[0 if lang == "en" else 1] = bottom
        old = m.group(0)
        new = "('%s', (%d, %d),\n     %s,\n     %s,\n     None, (%d, %d))," % (
            m.group(1), int(m.group(2)), int(m.group(3)), m.group(4), m.group(5), bots[0], bots[1])
        seg = seg.replace(old, new, 1)
        ents = list(re.finditer(r"\('(\w+)', \((\d+), (\d+)\),\s*(\"[^\"]*\"|'[^']*'),\s*(\"[^\"]*\"|'[^']*'),\s*None, \((\d+), (\d+)\)\),", seg))
    s = s[:a] + seg + s[e:]
    open(path, "w", encoding="utf-8").write(s)


def main():
    prof = sys.argv[1]
    limit = int(sys.argv[2]) if len(sys.argv) > 2 else 99
    render.ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
    entries = getattr(cfg, LISTS[prof])
    fixed = 0
    accepted = []
    for idx, e in enumerate(entries, start=1):
        if fixed >= limit:
            break
        cap = e[0]
        for lang in ("en", "ar"):
            out = os.path.join(render.ROOT, "store", "screenshots", FOLDER[prof], lang, "%02d.png" % idx)
            j = sidecar(out)
            if not j:
                continue
            p = os.path.join(render.ROOT, CAP[prof], cap + ("_ar" if lang == "ar" else "") + ".png")
            if not os.path.exists(p):
                continue
            _, gaps = card_gaps.analyse(p)
            if not gaps or in_gap(j.get("capture_row_at_cut"), gaps):
                continue
            w = Image.open(p).width
            sc = w / float(PW[prof])
            off = e[1][0 if lang == "en" else 1]
            mids = sorted(((gs + ge) // 2 for gs, ge in gaps), reverse=True)
            cur = j["bottom"]
            got = None
            for mid in mids[:int(sys.argv[3]) if len(sys.argv)>3 else 4]:
                if mid <= off:
                    continue
                cand = int(round(cur + (mid - j["capture_row_at_cut"]) / sc))
                if cand > H[prof] or cand < 200:
                    continue
                ent = list(e)
                bot = list(ent[5])
                bot[0 if lang == "en" else 1] = cand
                ent[5] = tuple(bot)
                try:
                    render.frame(tuple(ent), lang, out, profile=prof)
                except SystemExit:
                    continue
                jj = sidecar(out)
                if jj and in_gap(jj.get("capture_row_at_cut"), gaps):
                    got = cand
                    break
            print(("fixed" if got else "UNFIXED"), prof, lang, "%02d" % idx, cap, "row", j.get("capture_row_at_cut"), "->", got)
            fixed += 1
            if got:
                accepted.append((idx, lang, got))
    if accepted:
        persist(prof, accepted)
        print("persisted", len(accepted))


if __name__ == "__main__":
    main()
