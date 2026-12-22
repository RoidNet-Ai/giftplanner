# How these frames were measured

Captures are the app's own widget tree at phone size, written by
`test/store_shots_test.dart` into `store/captures` (Apple) and
`store/captures_play` (Play). This set was shot from
**e81ce2a**, the merge of origin/main into the set branch, on 2026-12-22.

## Geometry

| | canvas | card top | scale (device px per capture px) |
|---|---|---|---|
| Apple 6.7in | 1290x2796 | 660 | 0.98974 (1158/1170) |
| Play 9:16 | 1080x1920 | 540 | 0.9078 nominal, 0.9153 measured on the records frame |

The Play scale is the one number in this file that has bitten twice: the profile
says 0.9111, the canvas maths says 0.9078, and the rendered records frame behaves
like 0.9153. Solve the bottom, then check the rendered frame for a sliced row
before believing it.

## Method

1. Delete both capture dirs, run the widget test, commit the captures alone.
2. Find the gaps on the capture: rows where every sampled pixel is the page
   background.
3. `bottom` is a canvas y: `canvas_y = card_top + capture_row * scale`. Put it
   inside a gap.
4. Render, map the card's bottom edge back to a capture row, and check the frame
   itself for a sliced row. Two bottoms in this set were three rows inside a card
   until that check was run.
5. Look at every frame in both languages.

A frame is evidence, a layout test is a shape check, and neither substitutes for
the other.

## The seed state, chosen not tuned

Planned 493, spent 473, twenty left: the hero shows a year in credit. One gift
is over its own budget, the sister's running shoes at 110 planned and 120 paid,
so the overspend is still visible on a row of the same card instead of being the
headline. The reconciliation line under the rows reads "$493 planned across 7
occasions", which is what 82a56dd made it: a total with a count, not a list of
three terms asserting a sum over seven.

## The set

Apple, five frames: home 2251/2182, people 2488/2420, entry 2529/2534, chapter
2653/2654, library 2429/2292.

Play, five frames: people 1884/1884, entry 1679/1684, chapter 1827/1759, library
1767/1705, records 1623/1500.

Play carries no home frame: at 9:16 the home screen's first gap leaves a card a
third of the canvas tall. Its records frame reaches no gift row, so the caption
counts what the frame shows, eleven gifts and the year's total.

Feature graphic: `graphics/{en,ar}/feature.png`, built from the home capture.

## Re-shot at e81ce2a: the stamp had gone stale

The set was stamped 5174aae, which is not an ancestor of main. Main had moved a long way since -
the share store, the wishlist share sheet, the reply page, and the l10n units that main's own
commit message names (arUnit and countedNoun) - so both capture dirs were deleted and re-shot from
the merge commit e81ce2a, Apple at the documented 1170x2900 and Play at the documented 1080x1920.

What moved, and what did not: of fourteen captures, four Apple ones changed (home, home_ar, people,
people_ar) and two Play ones (people, people_ar). The other eight are byte-identical, which is the
evidence that main only changed those screens' output and not the seed. Of the twenty frames, four
changed - app-store 02 in both languages, google-play 01 in both languages, all of them the People
screen - and the Arabic feature graphic, which is built from the home capture. The other sixteen
frames and the English feature graphic re-rendered byte-identical.

The Arabic price on a person card now reads `45$` where it read `$45`: that is the app's own
arUnit copy coming back on main, not a defect in the frame.

Checks on the merged tree: check_frames 22 files, 0 carrying the banner, 0 misfiled in graphics/.
card_fill: app-store 10 frames, 0 failed; google-play 10 frames, 0 failed. Every frame looked at in
both languages, including the four that changed.
