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
    "captures_commit": "383ef10a",
    "phone_bottom": True,
}

# capture, offset (en, ar), caption en, caption ar, height, bottom (en, ar)
APPLE = [
    ('home', (106, 213),
     "The year's gifts, and what they add up to",
     'هدايا العام كلها في رقم واحد',
     None, (2696, 2649)),
    ('records', (199, 210),
     "Every gift in one list, and the year's total",
     'كل الهدايا في قائمة واحدة، ومجموع العام',
     None, (2650, 2760)),
    ('entry', (150, 150),
     "The gift, who it's for, and whether it's given",
     'ما هي، ولمن، وهل أُهديت',
     None, (2377, 2382)),
    ('library', (216, 210),
     "The guide, forty items, and how far you've got",
     'الدليل: أربعون بنداً، وما أنجزته',
     None, (2682, 2512)),
    ('chapter', (150, 150),
     'A budget without misery, one rule at a time',
     'ميزانية بلا تعاسة، قاعدة بعد قاعدة',
     None, (2649, 2649)),
    ('calendar', (150, 150),
     'When every gift is due, month by month',
     'موعد كل هدية، شهراً بشهر',
     None, (2649, 2649)),
    ('ideas', (150, 150),
     'What to give, by the person in front of you',
     'ماذا تُهدي، حسب الشخص نفسه',
     None, (2649, 2649)),
    ('plan', (150, 150),
     "The year's plan, step by step",
     'خطة العام، خطوة بخطوة',
     None, (2679, 2697)),
    ('buying', (150, 150),
     'When to buy, and what to compare first',
     'متى تشتري، وما تقارنه أولاً',
     None, (2649, 2649)),
    ('tools', (0, 0),
     'The budget, what is left, and the average',
     'الميزانية، وما بقي، والمعدل',
     None, (2650, 2650)),
]

PLAY = [
    ('entry', (150, 150),
     "Who it's for, what it is, and what it costs",
     'لمن، وما هي، وكم تكلف',
     None, (1766, 1769)),
    ('records', (199, 210),
     "Every gift in one list, and the year's total",
     'كل الهدايا في قائمة واحدة، ومجموع العام',
     None, (1801, 1793)),
    ('library', (216, 210),
     "Forty items, and how far you've got",
     'أربعون بنداً، وما أنجزته منها',
     None, (1789, 1793)),
    ('chapter', (150, 150),
     'A budget without misery, one rule at a time',
     'ميزانية بلا تعاسة، قاعدة بعد قاعدة',
     None, (1759, 1731)),
    ('calendar', (150, 150),
     'When every gift is due, month by month',
     'موعد كل هدية، شهراً بشهر',
     None, (1759, 1731)),
    ('ideas', (150, 150),
     'What to give, by the person in front of you',
     'ماذا تُهدي، حسب الشخص نفسه',
     None, (1795, 1702)),
    ('buying', (150, 150),
     'When to buy, and what to compare first',
     'متى تشتري، وما تقارنه أولاً',
     None, (1759, 1731)),
    ('tools', (0, 0),
     'The budget, what is left, and the average',
     'الميزانية، وما بقي، والمعدل',
     None, (1760, 1760)),
]

IPAD = [
    ('home', (216, 213),
     "The year's gifts, and what they add up to",
     'هدايا العام كلها في رقم واحد',
     None, (2500, 2500)),
    ('records', (210, 210),
     "Every gift in one list, and the year's total",
     'كل الهدايا في قائمة واحدة، ومجموع العام',
     None, (2454, 2454)),
    ('entry', (189, 189),
     "The gift, who it's for, and whether it's given",
     'ما هي، ولمن، وهل أُهديت',
     None, (2500, 2500)),
    ('library', (216, 210),
     "The guide, forty items, and how far you've got",
     'الدليل: أربعون بنداً، وما أنجزته',
     None, (2603, 2397)),
    ('chapter', (210, 207),
     'A budget without misery, one rule at a time',
     'ميزانية بلا تعاسة، قاعدة بعد قاعدة',
     None, (2500, 2500)),
    ('calendar', (210, 206),
     'When every gift is due, month by month',
     'موعد كل هدية، شهراً بشهر',
     None, (2500, 2500)),
    ('ideas', (210, 207),
     'What to give, by the person in front of you',
     'ماذا تُهدي، حسب الشخص نفسه',
     None, (2500, 2500)),
    ('plan', (210, 210),
     "The year's plan, step by step",
     'خطة العام، خطوة بخطوة',
     None, (2500, 2500)),
    ('buying', (210, 208),
     'When to buy, and what to compare first',
     'متى تشتري، وما تقارنه أولاً',
     None, (2500, 2500)),
    ('tools', (0, 0),
     'The budget, what is left, and the average',
     'الميزانية، وما بقي، والمعدل',
     None, (2500, 2500)),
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
