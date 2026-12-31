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
    ('home', (0, 0),
     "The year's gifts, and what they add up to",
     'هدايا العام كلها في رقم واحد',
     None, (2248, 2733)),
    ('records', (0, 0),
     "Every gift in one list, and the year's total",
     'كل الهدايا في قائمة واحدة، ومجموع العام',
     None, (2650, 2650)),
    ('entry', (0, 0),
     "The gift, who it's for, and whether it's given",
     'ما هي، ولمن، وهل أُهديت',
     None, (2526, 2531)),
    ('library', (0, 0),
     "The guide, forty items, and how far you've got",
     'الدليل: أربعون بنداً، وما أنجزته',
     None, (2426, 2691)),
    ('chapter', (0, 0),
     'A budget without misery, one rule at a time',
     'ميزانية بلا تعاسة، قاعدة بعد قاعدة',
     None, (2650, 2650)),
    ('calendar', (0, 0),
     'When every gift is due, month by month',
     'موعد كل هدية، شهراً بشهر',
     None, (2650, 2650)),
    ('ideas', (0, 0),
     'What to give, by the person in front of you',
     'ماذا تُهدي، حسب الشخص نفسه',
     None, (2650, 2668)),
    ('plan', (0, 0),
     "The year's plan, step by step",
     'خطة العام، خطوة بخطوة',
     None, (2648, 2650)),
    ('buying', (0, 0),
     'When to buy, and what to compare first',
     'متى تشتري، وما تقارنه أولاً',
     None, (2650, 2650)),
    ('tools', (0, 0),
     'The budget, what is left, and the average',
     'الميزانية، وما بقي، والمعدل',
     None, (2650, 2650)),
]

PLAY = [
    ('entry', (0, 0),
     "Who it's for, what it is, and what it costs",
     'لمن، وما هي، وكم تكلف',
     None, (1760, 1760)),
    ('records', (0, 0),
     "Every gift in one list, and the year's total",
     'كل الهدايا في قائمة واحدة، ومجموع العام',
     None, (1792, 1792)),
    ('library', (0, 0),
     "Forty items, and how far you've got",
     'أربعون بنداً، وما أنجزته منها',
     None, (1824, 1773)),
    ('chapter', (0, 0),
     'A budget without misery, one rule at a time',
     'ميزانية بلا تعاسة، قاعدة بعد قاعدة',
     None, (1729, 1802)),
    ('calendar', (0, 0),
     'When every gift is due, month by month',
     'موعد كل هدية، شهراً بشهر',
     None, (1729, 1802)),
    ('ideas', (0, 0),
     'What to give, by the person in front of you',
     'ماذا تُهدي، حسب الشخص نفسه',
     None, (1760, 1773)),
    ('buying', (0, 0),
     'When to buy, and what to compare first',
     'متى تشتري، وما تقارنه أولاً',
     None, (1729, 1802)),
    ('tools', (0, 0),
     'The budget, what is left, and the average',
     'الميزانية، وما بقي، والمعدل',
     None, (1760, 1760)),
]

IPAD = [
    ('home', (0, 0),
     "The year's gifts, and what they add up to",
     'هدايا العام كلها في رقم واحد',
     None, (2599, 2599)),
    ('records', (0, 0),
     "Every gift in one list, and the year's total",
     'كل الهدايا في قائمة واحدة، ومجموع العام',
     None, (2545, 2545)),
    ('entry', (0, 0),
     "The gift, who it's for, and whether it's given",
     'ما هي، ولمن، وهل أُهديت',
     None, (2530, 2532)),
    ('library', (0, 0),
     "The guide, forty items, and how far you've got",
     'الدليل: أربعون بنداً، وما أنجزته',
     None, (2500, 2500)),
    ('chapter', (0, 0),
     'A budget without misery, one rule at a time',
     'ميزانية بلا تعاسة، قاعدة بعد قاعدة',
     None, (2500, 2500)),
    ('calendar', (0, 0),
     'When every gift is due, month by month',
     'موعد كل هدية، شهراً بشهر',
     None, (2500, 2500)),
    ('ideas', (0, 0),
     'What to give, by the person in front of you',
     'ماذا تُهدي، حسب الشخص نفسه',
     None, (2500, 2500)),
    ('plan', (0, 0),
     "The year's plan, step by step",
     'خطة العام، خطوة بخطوة',
     None, (2500, 2500)),
    ('buying', (0, 0),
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
