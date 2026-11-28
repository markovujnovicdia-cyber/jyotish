# PL9 reports and readable interface

The iPhone and Mac Catalyst targets now use one fixed PL9 reference profile.
`CalculationRequest` has no time-model argument and the former model picker
and saved preference are not read. The application and active-year selection
both use `NativeCalculations.pl9TimeConvention`. Alternate core methods remain
available for the existing independent numerical comparisons.

## Annual and monthly Tajika views

The house/Karyesha picker and its yes/no/inapplicable rows have been removed.
Varshaphala shows an **Aktivne Tajika yoge** list grouped by yoga name, with
planet pairs and distinct participating helpers. Only active groups appear.
An empty list explicitly refers to the supported rules rather than asserting
that every possible Tajika yoga has been ruled out.

Masa Pravesha has the same active-yoga and Tajika-aspect cards. Every selected
month reads a separate report computed from that month's actual positions and
ascendant. The first monthly chart is the annual chart and has an identical
report; the second month is independently checked to differ. Reports are built
in the calculation worker, not recomputed from the SwiftUI body.

The shared `Tajika.activeYogas` API scans the seven classical planets and
returns unique unordered pair formations. Global conditions appear once.
The newer complete `ta.pdf` comparison established that inherited higher-yoga
proxies do not reproduce the PL9 report; they are now excluded from the app's
list rather than being presented as verified results. Legacy selected-pair
numerical APIs remain unchanged for regression comparisons.

The app report supports eight families: Ishkavala, Induvara, Ithasala,
Isarapha, Manau, Kambula, Radda and Duparikutha. A visible coverage note and
disclosure list the eight unconfirmed conditions. Nakata is positive in the
2026 source and Yamaya in 2027; their omitted app results mean unconfirmed
coverage. Radda and the other supported pair lists match the three
user-confirmed annual reports, including positive Kamboola in 2025.
This is a partial active list, not complete sixteen-yoga parity. See the
[condition-by-condition evidence](PL9_TAJIKA_COVERAGE.md) and
[November correction](PL9_TAJIKA_NOVEMBER_FIX.md).

Both cards retain Ithasala/applying and Esharpha/separating aspect lists, with
planet pairs, aspect, residual and effective orb. Synthetic and external tests
check all 24 supported flags and 54 listed pair entries in the 2025–2027
annual references. Groups and cards share the explicit `.parasharaLight`
sign/degree, mean-orb and fixed-rank relation model. All twelve monthly reports
are recalculated from their own inputs; the annual PDFs are not a monthly oracle.

## Color and text

`AppPalette` supplies opaque dynamic colors shared by every native view:

- Deep brown accent on light backgrounds; gold accent on dark backgrounds.
- White selected-tab text on brown; black selected-tab text on gold.
- Deep purple/light lavender for the second transit layer, retaining explicit
  N/T labels and different symbols so color is not the only distinction.
- Dark/light high-contrast secondary text and neutral chart outlines.

The former teal/light-blue accents and faint colored chart lines are removed.
Chart lines are 2 points and opaque. Important helper labels use subheadline
size rather than small captions, and chart label minimums are larger. Views
continue to use adaptive system backgrounds and Dynamic Type for ordinary text.

Calculated RGB contrast for accent, comparison and secondary text on normal
light/dark card backgrounds is approximately 8.1:1–12.8:1. This is a palette
calculation, not a claim that every platform control or accessibility mode has
been visually tested. The code supports both system light and dark appearances.

## Ashtakavarga

The invariant 337 display, fixed row sums and Σ column are removed. The twelve
per-sign BAV/SAV values, variable per-sign bars, house labels and per-sign
accessibility labels remain. Core totals and their validation assertions are
unchanged; there is no numerical change to Ashtakavarga.

## Planetary strength

Natal D1 now shows six-component SB, rupas, required-strength ratio and rank,
replacing the old standalone Uchcha display.
Annual and monthly charts show all seven planets' Panchavargiya and Harsha
Bala with expandable components. Their numerical values are calculated in
the worker, and lord election uses the same corrected Tajika strength profile.
See [strength definitions and the full PL9 matrix](PLANETARY_STRENGTH.md).

## Validation

All **190 core XCTest tests passed in Debug and Release** on Linux. The new
chart-wide report checks cover monthly independence, grouping, active-only
and global handling, explicit coverage, excluded context and invalid inputs. The actual
native calculation bridge was compiled and executed with a temporary Combine
shim and verified the fixed PL9 profile and twelve month-keyed reports.

Application/hosted-test type checking and SwiftUI/project syntax checks pass.
Updated iOS UI tests visit annual and monthly report cards, check that the model
and house selectors are absent and verify per-sign Ashtakavarga values without
the invariant total. Apple UI tests and an actual iPhone/Catalyst build require
Xcode and have not executed in this Linux session.
