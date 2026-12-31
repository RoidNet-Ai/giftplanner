# -*- coding: utf-8 -*-
"""Canvas layouts per store: Apple 6.7in 1290x2796, Google Play 1080x1920 (9:16)."""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from framelib import fonts_css, icon, MOTIFS, darken

PROFILES = {
    # Every number of the frame lives here: change a canvas by changing these,
    # never by editing the CSS strings below.
    "apple": dict(W=1290, H=2796, screen_w=396, brand_top=104, brand_size=34, dot=64, icon=34, inset=96,
                  head_top=250, steps=(104, 92, 84, 76), sub=44, sub_small=40, sub_w=1000,
                  sub_gap=84, head_gap=110, phone_inset=66, phone_w=1158,
                  phone_scale=2.9242, dot_radius=20, screen_min=700, floor=1700, radius=66, cap_lo=660, cap_hi=1120,
                  bottom=2650),
    "play": dict(W=1080, H=1920, screen_w=396, brand_top=74, brand_size=26, dot=48, icon=26, inset=70,
                 head_top=170, steps=(84, 74, 68, 62), sub=33, sub_small=29, sub_w=817,
                 sub_gap=56, head_gap=77, phone_inset=48, phone_w=790,
                 phone_scale=790/396.0, dot_radius=14, screen_min=440, floor=980, radius=46, cap_lo=540, cap_hi=800,
                 bottom=1760),
    # The iPad canvas: App Store 13-inch portrait, 2064x2752. Not a phone frame
    # enlarged - a 3:4 canvas holding a 3:4 card, with the capture's own tablet
    # width (1032 logical px) inside it, and a headline with room to breathe.
    "ipad": dict(W=2064, H=2752, screen_w=1032, brand_top=150, brand_size=46, dot=88,
                 icon=48, inset=152, head_top=372, steps=(150, 136, 122, 108), sub=58,
                 sub_small=52, sub_w=1560, sub_gap=70, head_gap=120, phone_inset=232,
                 phone_w=1600, phone_scale=1600/1032.0, dot_radius=26, screen_min=1180,
                 floor=1900, radius=44, cap_lo=980, cap_hi=1560, bottom=2500),
}


def canvas_html(p, lang, app_name, headline, sub, phone_inner, motif="list",
                phone_top="auto", phone_scale=None, headline_size=None, profile="apple",
                phone_h=None, phone_bottom=None, meta=None):
    pr = PROFILES[profile]
    W, H = pr["W"], pr["H"]
    if phone_scale is None:
        phone_scale = pr["phone_scale"]
    rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    hlen = len(headline) * (0.95 if rtl else 1.0)
    hlen = max(hlen, 12)
    steps = pr["steps"]
    if headline_size is not None:
        size = headline_size
    elif hlen > 56:
        size = steps[3]
    elif hlen > 44:
        size = steps[2]
    elif hlen > 34:
        size = steps[1]
    else:
        size = steps[0]
    sub_size = pr["sub"] if len(sub or "") < 78 else pr["sub_small"]
    nlines = headline.count("\n") + 1
    sub_top = pr["head_top"] + int(size * 1.09) * nlines + int(pr["inset"] * 0.42)
    text_w = pr["sub_w"]
    sub_html = ""
    lines = 0
    if sub:
        per_line = max(16, int(text_w / (sub_size * 0.52)))
        lines = max(1, -(-len(sub) // per_line))
        sub_html = (f"<div class='sub' style='top:{sub_top}px;font-size:{sub_size}px;"
                    f"max-width:{text_w}px;color:rgba(255,255,255,.88)'>{sub}</div>")
    if sub:
        auto_top = sub_top + int(lines * sub_size * 1.38) + pr["sub_gap"]
    else:
        auto_top = pr["head_top"] + int(size * 1.09) * nlines + pr["head_gap"]
    if phone_top == "auto":
        phone_top = min(pr["cap_hi"], max(pr["cap_lo"], auto_top))
    cap = H - phone_top + int(30 * W / 1290)
    # Card height: the build fills this in from a measurement pass. Left as the
    # frame-bottom cap here so the HTML renders sensibly on its own.
    if phone_bottom is True:
        phone_bottom = pr["bottom"]
    if phone_bottom is not None:
        # The set is read as one design and the eye reads the bottom line: every
        # frame ends at the same y, and the crop offset is solved per screen so
        # the cut still lands in a band with no card pixel and no ink.
        phone_h = int(phone_bottom) - phone_top
    # A requested height is the height of the crop the card holds, so it is used
    # as given. The floor and the cap are what this canvas has room for, and
    # neither may override the crop: the floor left blank paper under the Apple
    # cards, and the cap clipped the bottom fifth off every Play frame in the
    # fleet - real pixels of a screen nobody could see all of. A card that does
    # not fit is a composition error, so it is refused here and the profile's
    # phone width is what has to change.
    if phone_h is None:
        phone_h = cap
    else:
        phone_h = int(phone_h)
        if phone_h > cap:
            raise SystemExit(
                "card height: the crop needs %d px, this canvas has %d at this "
                "caption - narrow the profile's phone_w to %d px"
                % (phone_h, cap, int(pr["phone_w"] * cap / phone_h)))

    if meta is not None:
        # The composer is the only place that knows these numbers. Anything that
        # wants to judge the cut reads them from here rather than deriving the
        # layout a second time and drifting.
        meta['phone_top'] = int(phone_top)
        meta['phone_h'] = int(phone_h)
    k = W / 1290.0
    return f"""<!doctype html><html lang="{lang}" dir="{'rtl' if rtl else 'ltr'}"><head>
<meta charset="utf-8"><style>{fonts_css(rtl)}
*{{box-sizing:border-box;margin:0;padding:0}}
body{{width:{W}px;height:{H}px;overflow:hidden;background:{p.deep}}}
.canvas{{position:relative;width:{W}px;height:{H}px;overflow:hidden;
  background:linear-gradient(163deg, {p.primary} 0%, {p.deep} 62%, {darken(p.deep,0.25)} 100%);
  font-family:{fam};color:#fff}}
.glow{{position:absolute;border-radius:50%;
  background:radial-gradient(circle, rgba(255,255,255,.18) 0%, rgba(255,255,255,0) 70%)}}
.brand{{position:absolute;top:{pr['brand_top']}px;inset-inline-start:{pr['inset']}px;
  inset-inline-end:{pr['inset']}px;display:flex;align-items:center;gap:{int(24*k)}px;
  font-size:{pr['brand_size']}px;font-weight:700;letter-spacing:.06em;text-transform:uppercase}}
.brand .dot{{width:{pr['dot']}px;height:{pr['dot']}px;border-radius:{pr['dot_radius']}px;
  display:flex;align-items:center;justify-content:center;flex:0 0 auto}}
.headline{{position:absolute;top:{pr['head_top']}px;inset-inline-start:{pr['inset']}px;
  inset-inline-end:{pr['inset']}px;font-weight:800;line-height:1.09;letter-spacing:-0.01em}}
.sub{{position:absolute;inset-inline-start:{pr['inset']}px;inset-inline-end:{pr['inset']}px;
  font-weight:400;line-height:1.36}}
.phone{{position:absolute;inset-inline-start:{pr['phone_inset']}px;width:{pr['phone_w']}px;
  top:{phone_top}px;height:{phone_h}px;border-radius:{pr['radius']}px;overflow:hidden;background:{p.paper};
  box-shadow:0 50px 130px rgba(0,0,0,.34)}}
.scaler{{position:absolute;top:0;left:0;width:{pr['screen_w']}px;transform-origin:top left;transform:scale({phone_scale})}}
.screen{{width:{pr['screen_w']}px;min-height:{pr['screen_min']}px;position:relative}}
</style></head><body data-card-scale="{phone_scale}" data-card-floor="{pr['floor']}" data-card-cap="{cap}"><div class="canvas">
<div class="glow" style="width:{int(1200*k)}px;height:{int(1200*k)}px;top:-{int(520*k)}px;inset-inline-end:-{int(380*k)}px"></div>
<div class="glow" style="width:{int(900*k)}px;height:{int(900*k)}px;top:{int(120*k)}px;inset-inline-start:-{int(420*k)}px;opacity:.55"></div>
<div class="brand" style="color:rgba(255,255,255,.94)">
  <span class="dot" style="background:rgba(255,255,255,.16)">{icon(MOTIFS.get(motif,'list'),pr['icon'],'#fff')}</span>
  <span>{app_name}</span>
</div>
<div class="headline" style="font-size:{size}px">{headline}</div>
{sub_html}
<div class="phone"><div class="scaler">
<div class="screen" style="background:{p.paper}">{phone_inner}</div>
</div></div>
</div>

</body></html>"""
