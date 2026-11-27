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
returns unique unordered pair formations. Nakta/Yamaya mediators and Duttota
helpers are collected without repeated rows. Exact or stationary in-orb direct
aspects cannot be misclassified as absence of a direct aspect in that scan.
Global conditions appear once. Existing numerical APIs are unchanged.

Supported report names are Ishkavala, Induvara, Ithasala, Isarapha, Nakta,
Yamaya, Manau, Kambula, Radda, Duparikutha and Duttota. The interface uses the
corresponding PL report labels such as Esharpha, Manua and Rudda. Five conditions
are deliberately not inferred from arbitrary pairs: Gairi-Kambula, Khallasara,
Tambira, Kutta and Durupha. They need undefined strength rules or question-lord
context. The report is not a claim of complete sixteen-yoga PL9 equivalence;
the inherited higher-yoga predicates still have the reference differences
documented in [PARASHARA_REFERENCE.md](PARASHARA_REFERENCE.md).

Both cards retain Ithasala/applying and Esharpha/separating aspect lists, with
planet pairs, aspect, residual and effective orb. Synthetic and external tests
check all six reference Ithasala, three Esharpha and five Manua pairs.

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

## Validation

All **118 core XCTest tests passed in Debug and Release** on Linux. The new
chart-wide report checks cover monthly independence, grouping/helper identity,
active-only/global handling, excluded context and invalid inputs. The actual
native calculation bridge was compiled and executed with a temporary Combine
shim and verified the fixed PL9 profile and twelve month-keyed reports.

Application/hosted-test type checking and SwiftUI/project syntax checks pass.
Updated iOS UI tests visit annual and monthly report cards, check that the model
and house selectors are absent and verify per-sign Ashtakavarga values without
the invariant total. Apple UI tests and an actual iPhone/Catalyst build require
Xcode and have not executed in this Linux session.
