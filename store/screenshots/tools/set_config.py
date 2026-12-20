# -*- coding: utf-8 -*-
"""The Gift Budget Planner store set, frame by frame.

Every frame is a real capture from store/captures (Apple) or
store/captures_play (Play), written by the app's own widget test
(test/store_shots_test.dart). Nothing here draws an app screen: if a capture is
missing the frame cannot be built, which is the point.

`offset` moves the capture up inside the card, in capture pixels. Every number
below is measured on this app's own captures, never copied from another app's
set. The method is in store/screenshots/MEASUREMENTS.md.

The two stores carry different screens on purpose. Play's window is 9:16 and the
home screen's first card gap sits 722 capture rows down, so a Play home frame
would be a card a third of the canvas tall; Play opens on People instead, which
lands in a real gap. Apple has the room for home and opens on it.
"""

APP = {
    "name_en": "Gift Budget Planner",
    "name_ar": "مخطط ميزانية الهدايا",
    "palette": dict(primary="#8A3B4A", paper="#FBF5F1", accent="#B07A2E", ink="#1D1717"),
    "motif": "checklist",
    "captures_dir": "store/captures",
    "captures_dir_play": "store/captures_play",
    "captures_commit": "5174aae14aa5a31fb1dca09cce44a945c6753a0f",
    "phone_bottom": True,
}

# capture, offset (en, ar), caption en, caption ar, height, bottom (en, ar)
APPLE = [
    # The year: the total, the gifts already given, and the plan against the
    # spend. Ends under the planned card, in the gap before the chart.
    ("home", (0, 0),
     "The year's gifts, and what they add up to",
     "هدايا العام كلها في رقم واحد",
     None, (2251, 2182)),
    # One card per person: what is bought, what is still to buy, when it is due.
    ("people", (0, 0),
     "One card per person: bought, to buy, and when",
     "بطاقة لكل شخص: ما اشتُري، وما بقي، ومتى",
     None, (2488, 2420)),
    # One gift, open: the tea set for her mother, bought and not yet given.
    ("entry", (0, 0),
     "The gift, who it's for, and whether it's given",
     "ما هي، ولمن، وهل أُهديت",
     None, (2529, 2534)),
    # The budget chapter, first rule open so the frame shows the steps.
    ("chapter", (0, 0),
     "A budget without misery, one rule at a time",
     "ميزانية بلا تعاسة، قاعدة بعد قاعدة",
     None, (2653, 2654)),
    # The guide's table of contents, with how far each chapter has got.
    ("library", (0, 0),
     "The guide, forty items, and how far you've got",
     "الدليل: أربعون بنداً، وما أنجزته",
     None, (2429, 2723)),
]

PLAY = [
    # One card per person, three of them in the shorter window.
    ("people", (0, 0),
     "One card per person, and what's due next",
     "بطاقة لكل شخص، وما موعده القادم",
     None, (1884, 1884)),
    # The gift, open: for, what, when, and what it costs. The window ends
    # before the bought and given switches, so the caption does not mention them.
    ("entry", (0, 0),
     "Who it's for, what it is, and what it costs",
     "لمن، وما هي، وكم تكلف",
     None, (1679, 1684)),
    # The budget chapter with its first rule open.
    ("chapter", (0, 0),
     "A budget without misery, one rule at a time",
     "ميزانية بلا تعاسة، قاعدة بعد قاعدة",
     None, (1827, 1759)),
    # The guide, and the progress through it.
    ("library", (0, 0),
     "Forty items, and how far you've got",
     "أربعون بنداً، وما أنجزته منها",
     None, (1767, 1705)),
    # The list itself, with the filters and the year's total.
    ("records", (0, 0),
     # No gift row reaches this window: the first row starts below it in both
     # languages, so the caption counts what the frame shows.
     "Eleven gifts, and the year's total",
     "أحد عشر هدية، وإجمالي العام",
     None, (1623, 1500)),
]

SEARCH = {}
FEATURE = {
    "capture": "home",
    "promise_en": "Every gift, and the whole year's total",
    "promise_ar": "كل هدية، وإجمالي العام كله",
}
