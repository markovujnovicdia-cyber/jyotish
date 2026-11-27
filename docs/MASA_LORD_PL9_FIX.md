# PL9 Masa Pravesha lord correction

All twelve monthly-lord labels in the user's independent `ma.pdf` now match
the native app calculation. The 2026 annual lord remains Jupiter. The same code serves iPhone and Mac
Catalyst. Current tests and the executed app bridge recheck all twelve labels
after the later `.parasharaLight2000` time/angle correction.

The detailed strengths and JSON snapshot below record the earlier
`historical2019Forecast` profile at the time of the election fix. They remain
historical evidence rather than replacing that snapshot with later numbers.
The current profile and independent measured output are documented in
[the twenty-Saham correction](SAHAMS_EXISTING_CORRECTION.md).

## Causes and resulting behavior

| Monthly return, fixed CET | Before | PL9 and corrected app | Cause |
| --- | --- | --- | --- |
| 26 March 2027 | Saturn | Venus | Aquarius's first Hudda ruler must be Venus. |
| 29 August 2027 | Moon | Mars | Moon does not participate in the primary officeholder election. |

March's Venus at Aquarius 5°50′ previously received 3.75 Hudda points from
Mercury's term. Its own Venus term gives 15, raising the total Panchavargiya
from 11.391362 to **14.203862**, above Saturn **12.343640**. The full PL9 terms
also correct the Gemini and Sagittarius ruler order, and exact upper endpoints
belong to the term ending there. No date or person-specific adjustments apply.

The explicit `.parasharaLight` election uses five offices: natal Lagna,
Muntha, return Lagna, Dina-Ratri and Trirashi. The annual lord is not added as
a sixth monthly candidate. Non-Moon officeholders with a Tajika sign aspect
to Lagna compete by full unrounded Panchavargiya strength. The strongest must
reach 5; exact ties follow Sun-to-Saturn order. Otherwise the Muntha lord is
selected. That fallback may itself be Moon.

Conjunction remains a geometric aspect. The candidate table keeps its actual
aspect flags, including Moon's; exclusion from the election is a separate
rule. August's winning Mars has strength **9.934531**. The PL9 office day flag
uses `normalize(Sun − Lagna) > 180°` and consistently feeds annual display,
office definitions and the native annual/monthly strength calculations.

## Independent reference and reproduced output

The mathematical compatibility rule comes from the pinned, unaffiliated
[Ganaka specification](https://github.com/rhuan28/ganaka/blob/08589fa0c0b2b75bb4c99303016f1c651f610035/docs/spec/time/varshaphala.md#the-year-lord).
It is compared with the user's own PDF, not treated as proof by itself.
The twelve source labels and original hashes in `PL9UploadedReports.json`
are unchanged; only the two derived disagreement entries are now cleared.

| Month | PL9 and native app |
| ---: | --- |
| 1 | Jupiter |
| 2 | Venus |
| 3 | Jupiter |
| 4 | Venus |
| 5 | Venus |
| 6 | Venus |
| 7 | Mercury |
| 8 | Mercury |
| 9 | Mars |
| 10 | Mercury |
| 11 | Mercury |
| 12 | Jupiter |

[MASA_LORD_PL9_FIX.json](MASA_LORD_PL9_FIX.json) records the actual native
pipeline output, all twelve UTC instants, five offices, candidate strengths
and aspect flags. It is evidence, not an input to the app's calculation.

## Verification and scope

All **203 core XCTest tests passed in Debug and Release**; the previous
190-test result was the baseline before the time/angle and Saham correction.
Tests cover
the minimum threshold, Moon exclusion and possible Moon fallback, exact ties,
Hudda ruler/endpoints, day boundaries and public annual-to-monthly propagation.
The app bridge was compiled and executed: all twelve labels match exactly,
candidate strengths equal the displayed monthly strengths, and the seven
natal SB ratios/rupas/ranks still match the independent `sb.pdf`.

Legacy library policies and Python fixtures remain available for regression
checks; neither app offers those alternative profiles. Original monthly legacy
sign-aspect behavior is retained even when a legacy annual context uses its
degree-orb policy. SwiftUI syntax, hosted-test source type checking and Xcode
project structure pass. Actual Apple compilation and UI execution require
Xcode and are not established by Linux checks.

This confirms the supplied twelve-month case and tested rules, not every
possible PL9 output. The existing twenty Sahams now also match within 1″;
no further Sahams were added. Muntha/Mudda precision limits and unconfirmed
yoga coverage remain separate scopes in the historical and current audits.
