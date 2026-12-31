# -*- coding: utf-8 -*-
"""The Gift Budget Planner store set, frame by frame.

Every frame is a real capture from store/captures (Apple), store/captures_play
(Play) or store/captures_tablet (iPad), written by the app's own widget test
(test/store_shots_test.dart). Nothing here draws an app screen: if a capture is
missing the frame cannot be built, which is the point.

Every bottom below was solved against that screen's own capture in that
language: the cut has to land in a band with no ink, so a row, a card or a
heading is never sliced at the frame edge. Nothing here is a copied number.

The three canvases carry different screens where the window makes it honest:
Play's 9:16 window is shorter, so its captions say only what its card shows.
"""

APP = {
    "name_en": "Gift Budget Planner",
    "name_ar": "مخطط ميزانية الهدايا",
    "palette": dict(primary="#8A3B4A", paper="#FBF5F1", accent="#B07A2E", ink="#1D1717"),
    "motif": "checklist",
    "captures_dir": "store/captures",
    "captures_dir_play": "store/captures_play",
    "captures_dir_tablet": "store/captures_tablet",
    "captures_commit": "9ed0917",
    "phone_bottom": True,
}

# capture, offset (en, ar), caption en, caption ar, height, bottom (en, ar)
APPLE = [
    ('home', (106, 213),
     "The year's gifts, and what they add up to",
     'هدايا العام كلها في رقم واحد',
     None, (2227, 2159)),
    ('records', (199, 210),
     "Every gift in one list, and the year's total",
     'كل الهدايا في قائمة واحدة، ومجموع العام',
     None, (1811, 1677)),
    ('entry', (150, 150),
     "The gift, who it's for, and whether it's given",
     'الهدية ولمن وهل تم إهداؤها',
     None, (1887, 1892)),
    ('library', (216, 210),
     "The guide, forty items, and how far you've got",
     'الدليل: 40 بندا وما أنجزته',
     None, (2411, 2705)),
    ('chapter', (150, 150),
     'A budget without misery, one rule at a time',
     'ميزانية بلا تعاسة، قاعدة بعد قاعدة',
     None, (2393, 2393)),
    ('buying', (150, 150),
     'Buy it, keep it safe, give it on time',
     'اشتر الهدية واحفظها وقدمها في وقتها',
     None, (2393, 2393)),
    ('people', (199, 210),
     "Every person, and what you gave them",
     'كل شخص وما قدمته له',
     None, (2227, 2159)),
    ('calendar', (150, 150),
     "Gift dates through the year",
     'مواعيد الهدايا خلال العام',
     None, (2393, 2393)),
    ('ideas', (150, 150),
     "Gift ideas for every person",
     'أفكار هدايا لكل شخص',
     None, (2393, 2393)),
    ('plan', (150, 150),
     "Plan the year before it starts",
     'خطط للعام قبل أن يبدأ',
     None, (2393, 2393)),
]

PLAY = [
    ('records', (199, 210),
     "Every gift in one list, and the year's total",
     'كل الهدايا في قائمة واحدة، ومجموع العام',
     None, (1391, 1292)),
    ('entry', (150, 150),
     "Who it's for, what it is, and what it costs",
     'لمن، وما هي، وكم تكلف',
     None, (1447, 1451)),
    ('library', (216, 210),
     "Forty items, and how far you've got",
     '40 بندا وما أنجزته منها',
     None, (1834, 1784)),
    ('chapter', (150, 150),
     'A budget without misery, one rule at a time',
     'ميزانية بلا تعاسة، قاعدة بعد قاعدة',
     None, (1885, 1821)),
    ('buying', (150, 150),
     'Buy it, keep it safe, give it on time',
     'اشتر الهدية واحفظها وقدمها في وقتها',
     None, (1885, 1821)),
    ('people', (199, 210),
     "Every person, and what you gave them",
     'كل شخص وما قدمته له',
     None, (1391, 1292)),
    ('calendar', (150, 150),
     "Gift dates through the year",
     'مواعيد الهدايا خلال العام',
     None, (1885, 1821)),
    ('ideas', (150, 150),
     "Gift ideas for every person",
     'أفكار هدايا لكل شخص',
     None, (1885, 1821)),
]

IPAD = [
    ('home', (216, 213),
     "The year's gifts, and what they add up to",
     'هدايا العام كلها في رقم واحد',
     None, (1763, 1763)),
    ('records', (210, 210),
     "Every gift in one list, and the year's total",
     'كل الهدايا في قائمة واحدة، ومجموع العام',
     None, (2553, 2553)),
    ('entry', (189, 189),
     "The gift, who it's for, and whether it's given",
     'الهدية ولمن وهل تم إهداؤها',
     None, (1621, 1624)),
    ('library', (216, 210),
     "The guide, forty items, and how far you've got",
     'الدليل: 40 بندا وما أنجزته',
     None, (2497, 2497)),
    ('chapter', (210, 207),
     'A budget without misery, one rule at a time',
     'ميزانية بلا تعاسة، قاعدة بعد قاعدة',
     None, (1807, 1807)),
    ('buying', (210, 207),
     'Buy it, keep it safe, give it on time',
     'اشتر الهدية واحفظها وقدمها في وقتها',
     None, (1807, 1807)),
    ('people', (210, 210),
     "Every person, and what you gave them",
     'كل شخص وما قدمته له',
     None, (2553, 2553)),
    ('calendar', (210, 207),
     "Gift dates through the year",
     'مواعيد الهدايا خلال العام',
     None, (1807, 1807)),
    ('ideas', (210, 207),
     "Gift ideas for every person",
     'أفكار هدايا لكل شخص',
     None, (1807, 1807)),
    ('plan', (210, 207),
     "Plan the year before it starts",
     'خطط للعام قبل أن يبدأ',
     None, (1807, 1807)),
]

# The wide assets. The header and the search image are 3840 wide, so their line
# is one sentence a person reads at a glance, not a caption.
SEARCH = {
    "capture": "home",
    "claim_en": "What the year costs, and what is still to buy",
    "claim_ar": "كم يكلف العام، وكم بقي للشراء",
}

HEADER = {
    "line_en": "Every gift, every budget, one year",
    "line_ar": "كل هدية وكل ميزانية في عام واحد",
}

FEATURE = {
    "capture": "home",
    "promise_en": "The year's gifts, the budget, and what is left",
    "promise_ar": "هدايا العام، والميزانية، وما بقي منها",
}


# Band crops for the screens whose page has no inter-card gap low enough to end
# a card on: the band's bottom edge is a real gap, and it is scaled to the card.
BANDS = {
    "apple|tools|ar": [
        639,
        944
    ],
    "apple|tools|en": [
        768,
        1133
    ],
    "ipad|tools|ar": [
        579,
        884
    ],
    "ipad|tools|en": [
        579,
        884
    ],
    "play|tools|ar": [
        639,
        944
    ],
    "play|tools|en": [
        768,
        1196
    ]
}
