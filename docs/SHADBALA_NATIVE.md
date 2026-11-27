# Native natal SB / Shadbala

The iPhone and Mac Catalyst natal screen now shows SB rather than a standalone
Uchcha Bala card. `NativeCalculations` computes the seven-planet report in its
background calculation task. The UI contains no stored reference scores.

Each row shows total rupas, required-strength ratio and printed-page rank.
The disclosure shows Sthana, Dig, Kaala, Chesta, Naisargika and signed Drig,
plus total and minimum virupas. One rupa equals 60 virupas; ratio 1.00 means
100% of the planet's required strength. Totals and ratios retain full precision.
The displayed rank follows the PL9 page's two-decimal-ratio selection order,
including its tie behavior, rather than ranking raw total virupas.

The same natal D1 report is retained while another divisional chart is shown.
Annual and monthly Panchavargiya/Harsha displays remain separate Tajika metrics.
Normal wide windows use compact rows; narrow windows and accessibility text
sizes use stacked rows. VoiceOver names the correct SB ratio, rupas and rank.
The visual bar uses a fixed 0–200% scale; numeric values are never truncated
to that scale.

## Calculation rules and sources

The implementation independently follows the mathematical compatibility rules
documented in the unaffiliated
[Ganaka specification, pinned at 08589fa](https://github.com/rhuan28/ganaka/blob/08589fa0c0b2b75bb4c99303016f1c651f610035/docs/spec/strengths/shadbala.md).
That project's claimed PL9 comparisons are a research lead; our tests use
independently transcribed external values and the user's separate `sb.pdf`.
No TypeScript implementation is copied. The relationship to printed literature
and the limits of the source attribution are in [PL9_LITERATURE.md](PL9_LITERATURE.md).

- Sthana combines Uchcha, seven-varga dignity, Ojhayugma, Kendradi and Drekkana.
  Compound friendships use natal D1 positions. Private SB-only varga boundaries
  reproduce the documented PL9 edge conventions; public chart vargas are not
  changed. This includes the unusual Moon/Taurus first-three-degree D1 award.
- Dig uses actual Sripati cardinal points, not equal-house offsets from Lagna.
- Kaala follows the special Lagna/Sun-crossing Shadbala day, its midnight and
  day thirds, and a longitude-adjusted 360/30-day calendar. Ayana uses the sine
  of tropical longitude. Mercury's confirmed conditional-malefic setting and
  the undoubled Moon Paksha are retained.
- Chesta uses finite approximate motion-cycle dates, nutated tropical speed
  signs to locate a station in at most twelve daily observations, and directed
  sidereal arcs. Sun Chesta is its Ayana and Moon Chesta its Paksha. The earlier
  Raman mean-motion reconstruction is not a selectable or silent fallback.
- Naisargika uses the confirmed rounded percentages of 60. Drig is signed;
  Jupiter/Mercury use full weight and the other planets quarter weight.
- Yuddha is separate report metadata and does not enter Kaala or the six-part
  total. Eligible opponents are strictly less than one degree apart; their
  actual tropical latitudes and Venus priority determine the signed award.

The base astronomy remains bundled Swiss Ephemeris and Lahiri. The app now
selects `.parasharaLight2000`: complete Swiss 2.00.00 Delta T plus the PL9
Lagna/Sripati geometry. Tropical calls preserve frame separation, backend
checks and serialized restoration of Swiss global state. The current geometry
and its independent angle tests are documented in
[the twenty-Saham correction](SAHAMS_EXISTING_CORRECTION.md).

## Verification and limits

The complete native calculation bridge was compiled and executed for the
confirmed 26 December 1976, 10:55 UTC, Sisak 45.45/16.3666666667 case. Its
seven displayed SB ratios, rupas and ranks equal the user's `sb.pdf`:

| Planet | Total virupas, displayed | Rupas | SB ratio | Rank |
| --- | ---: | ---: | ---: | ---: |
| Sun | 581.62 | 9.69 | 1.49 | 1 |
| Moon | 329.25 | 5.49 | 0.91 | 7 |
| Mars | 404.83 | 6.75 | 1.35 | 3 |
| Mercury | 519.92 | 8.67 | 1.24 | 4 |
| Jupiter | 529.67 | 8.83 | 1.36 | 2 |
| Venus | 392.16 | 6.54 | 1.19 | 5 |
| Saturn | 340.30 | 5.67 | 1.13 | 6 |

All six components and totals in that independently transcribed case are
within the printed half-hundredth (0.005 virupa). The current app bridge
retains all seven printed ratios/rupas/ranks; its largest raw total residual
is **0.00401319 virupa**. The prior profile measured about 0.004058.
A complete-report XCTest checks components, totals, rupas, ratios, minima
and ranks. No expected value is used by the app.

Component tests compare the complete supplied natal strength matrix at its
printed precision. Additional published PL9 cases test the day/calendar rules
beyond this one birth: 350 individual time-component/total values from five
secondary-source transcriptions pass the strict 0.005 budget, including
northern and southern latitudes between 60 and 65 degrees. Integration cases
cover other countries and instants,
geographic sensitivity, mode isolation, signed war metadata, input rejection
and ratio/rank contracts. Hosted-test source checks and an executed native
calculation bridge separately verify the app's data flow.

A separate historical-profile diagnostic on those five published cases compared 560
values: 559 are within 0.00501 and all 35 ranks agree. The remaining Mercury
Dig value in `ref-0031` is 58.194655 versus printed 58.20. This small rounding
disagreement is explained by the source and Swiss ascendants differing by
6.43 arcseconds; the planet differs by about 0.14 arcseconds. No fitted angle
or hidden substitution is added to the chart to conceal it. This diagnostic
is distinct from the automated XCTest count and has not been rerun as a
current `.parasharaLight2000` five-case accuracy claim.

All **203 core XCTest tests passed in Debug and Release**. The executed
current-profile app bridge confirms seven SB ratios/rupas/ranks, all twelve
monthly lords and twenty Sahams within 1″. It also verifies that unavailable
SB leaves the natal chart intact and that monthly strengths remain independent.
The previous 190-test count describes the earlier-profile baseline.

These checks do not certify every PL9 option or all dates. The app has one
fixed convention set matching the supplied preferences. No person-specific
offsets or stored expected totals are used.

The documented Chesta cycle series has finite bounds, roughly the early 1800s
to the mid-2040s depending on the planet. The kernel rejects an unenclosed
cycle rather than evaluating date zero or returning a fabricated zero score.
Latitude magnitudes above 65 degrees are explicitly unsupported for SB;
the program does not silently replace a southern location with 60° north.
For other chart data above latitude magnitude 65°, the app explicitly uses
Swiss geometry and displays that PL9 angular agreement is unverified. The
strict PL9 angle API itself does not silently fall back.
Nonconvergent day solvers, missing components and unresolved exact war ties
also produce an explicit unavailable result. Other natal chart information
remains usable because an SB-specific error is caught separately.

Actual iPhone/Catalyst compilation and visual execution require Xcode. Linux
core tests and syntax checks do not substitute for an Apple UI run.
