# Cut table — solved offsets, one row per frame

Written by `store/screenshots/tools/cut_solve.py`. The card runs to the frame edge;
the offset is solved so the crop's top edge and the card's bottom edge both land
in paper, the bottom one in a page gap (>=24 paper rows) rather than inside a card.

`config bottom` is the bottom the set declares today, kept beside the solved offset
so the change is readable as a diff. `no legal offset` means the page ends too high
for any crop to fill the card — an app-side fix, not a frame one.

| set | frame | lang | capture | config bottom | offset | gap rows | rows shown | dead band |
|---|---|---|---|---|---|---|---|---|
| ipad | 01 | en | home | 1763 | 605 | 4127–4127 | 3522 | 0.0% |
| ipad | 02 | en | records | 2553 | 605 | 4127–4127 | 3522 | 0.0% |
| ipad | 03 | en | entry | 1621 | 1 | 3075–4127 | 3522 | 12.7% |
| ipad | 04 | en | library | 2497 | 290 | 3789–4127 | 3522 | 0.7% |
| ipad | 05 | en |  | — | no legal offset | — | — | — |
| ipad | 06 | en |  | — | no legal offset | — | — | — |
| ipad | 01 | ar | home | 1763 | 605 | 4127–4127 | 3522 | 0.0% |
| ipad | 02 | ar | records | 2553 | 605 | 4127–4127 | 3522 | 0.0% |
| ipad | 03 | ar | entry | 1621 | 1 | 3081–4127 | 3522 | 12.6% |
| ipad | 04 | ar | library | 2497 | 295 | 3789–4127 | 3522 | 0.8% |
| ipad | 05 | ar |  | — | no legal offset | — | — | — |
| ipad | 06 | ar |  | — | no legal offset | — | — | — |
| apple | 01 | en | home | 2227 | 93 | 2279–2303 | 2188 | 0.1% |
| apple | 02 | en | records | 1811 | 256 | 2444–2489 | 2188 | 0.0% |
| apple | 03 | en | entry | 1887 | 112 | 2297–2351 | 2188 | 0.2% |
| apple | 04 | en | library | 2411 | 68 | 2256–2291 | 2188 | 0.0% |
| apple | 05 | en | chapter | 2393 | 1 | 2060–2899 | 2188 | 5.9% |
| apple | 06 | en |  | — | no legal offset | — | — | — |
| apple | 01 | ar | home | 2227 | 712 | 2899–2899 | 2188 | 0.1% |
| apple | 02 | ar | records | 1811 | 256 | 2444–2489 | 2188 | 0.0% |
| apple | 03 | ar | entry | 1887 | 228 | 2407–2453 | 2188 | 0.5% |
| apple | 04 | ar | library | 2411 | 296 | 2484–2519 | 2188 | 0.0% |
| apple | 05 | ar | chapter | 2393 | 1 | 2065–2899 | 2188 | 5.7% |
| apple | 06 | ar |  | — | no legal offset | — | — | — |
| play | 01 | en | records | 1391 | 0 | 1920–1920 | 1921 | 0.1% |
| play | 02 | en | entry | 1447 | 0 | 1920–1920 | 1921 | 0.1% |
| play | 03 | en | library | 1834 | 0 | 1920–1920 | 1921 | 0.1% |
| play | 04 | en | chapter | 1885 | 0 | 1920–1920 | 1921 | 0.1% |
| play | 05 | en | tools | 1401 | 0 | 1920–1920 | 1921 | 19.3% |
| play | 01 | ar | records | 1391 | 0 | 1920–1920 | 1921 | 0.1% |
| play | 02 | ar | entry | 1447 | 0 | 1920–1920 | 1921 | 0.1% |
| play | 03 | ar | library | 1834 | 0 | 1920–1920 | 1921 | 0.1% |
| play | 04 | ar | chapter | 1885 | 0 | 1920–1920 | 1921 | 0.1% |
| play | 05 | ar |  | — | no legal offset | — | — | — |
