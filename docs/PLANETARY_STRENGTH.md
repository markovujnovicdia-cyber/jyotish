# Planetary strength in the Apple apps

The iPhone and Mac Catalyst apps share the same on-device strength calculations
and adaptive card. Each report contains the seven classical planets; Rahu and
Ketu are not assigned invented Harsha, Panchavargiya or Shadbala values.

## Natal D1

The natal card now shows **SB / Shadbala**, replacing the standalone Uchcha
card. Every classical planet has its calculated total in rupas, ratio to its
required minimum and relative rank. A disclosure shows Sthana, Dig, Kaala,
Chesta, Naisargika and signed Drig values, plus total and minimum in virupas.
The source remains natal D1 when another divisional chart is selected.
The fixed app time/angle profile is now `.parasharaLight2000`; its separate
[twenty-Saham correction](SAHAMS_EXISTING_CORRECTION.md) documents the full
Swiss 2.00.00 Delta-T model, PL9 Lagna/Sripati geometry and explicit
high-latitude Swiss-geometry notice.

SB ratio 1.00 means 100% of the required strength. Totals and ratios retain
full precision; printed-page ranking follows the displayed two-decimal ratios
and documented tie order. Numbers and VoiceOver retain the complete ratio;
only the decorative bar uses a fixed 0–200% scale.

All six strengths are computed from the chart and instant, not loaded from the
reference PDF. The complete supplied natal SB matrix now matches at its
printed hundredths, including Chesta and Nata-Unnata. Finite motion-series
bounds, unsupported high latitudes and ambiguous exact planetary-war ties
produce an SB-specific unavailable message while the rest of the natal chart
remains usable. See [the native SB implementation and residuals](SHADBALA_NATIVE.md)
for the precise scope; this is not certification of every PL9 calculation.
The independently transcribed `sb.pdf` remains an external oracle in
[the original audit](PL9_SHADBALA_AUDIT.md).

## Varshaphala and Masa Pravesha

Both charts show **Panchavargiya Bala (0–20)** and **Harsha Bala (0–20)** for
every classical planet. A disclosure gives all five Panchavargiya components
and the four Harsha awards. Each monthly report uses that month's positions,
ascendant and actual day/night. The first monthly strength is identical to
the annual strength; later months are computed independently in the worker.

The supplied `st.pdf`, repeated in `1.pdf` and `2.pdf`, establishes the annual
matrix:

| Planet | Graha | Uchcha | Hudda | Drekkana | Navamsha | Panchavargiya | Harsha |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sun | 22.50 | 6.81 | 11.25 | 5.00 | 2.50 | 12.01 | 5 |
| Moon | 30.00 | 10.73 | 11.25 | 10.00 | 3.75 | 16.43 | 10 |
| Mars | 22.50 | 1.89 | 7.50 | 2.50 | 3.75 | 9.53 | 5 |
| Mercury | 22.50 | 10.76 | 11.25 | 10.00 | 5.00 | 14.88 | 10 |
| Jupiter | 22.50 | 16.95 | 15.00 | 5.00 | 1.25 | 15.17 | 5 |
| Venus | 30.00 | 3.07 | 15.00 | 7.50 | 5.00 | 15.14 | 5 |
| Saturn | 15.00 | 4.01 | 7.50 | 5.00 | 2.50 | 8.50 | 0 |

The fixed app profile now uses `.tajika` strength for both these rows and
annual/monthly lord elections. It uses chart-relative Tajika relationships,
the documented PL9 Tajika Hudda table and Chaldean faces. Hudda upper
boundaries belong to the ending term, including the corrected Gemini,
Sagittarius and Aquarius term rulers. The former natural-friendship/Parashari-D3
formula remains available only through the core's legacy default for regression
comparisons, and is not selectable in either app. No scores are hard-coded for
this person or year.

Panchavargiya is the sum of its five unrounded components divided by four.
Harsha awards five points for each independent joy-house, own/exaltation-sign,
gender-house and day/night condition. Rounding happens only for presentation.

## Readability and validation

The cards retain the shared high-contrast palette and use visible numbers,
not color alone. Narrow windows and accessibility Dynamic Type sizes use a
vertical layout; wide normal-text windows use compact horizontal rows.
VoiceOver names the planet, metric and value; natal rows report SB ratio,
rupas and rank rather than describing the old Uchcha metric.

All 203 core tests pass in Debug and Release. The executed current-profile
app bridge retains all seven supplied SB ratios/rupas/ranks and all twelve
monthly lord labels; no strength values come from the reference files.
Core reference tests compare the complete supplied strength matrix. Native
bridge tests verify that the app forwards the Tajika profile and computes all
twelve month-keyed strengths, using the same values as lord election. SwiftUI
syntax and Xcode project structure are checked on Linux. An actual iPhone or
Catalyst build and UI execution require Xcode and are not established by these
checks.

The broader numerical comparison and remaining differences are recorded in
[the uploaded-report audit](PL9_UPLOADED_REPORT_AUDIT.md) and
[Tajika coverage](PL9_TAJIKA_COVERAGE.md).
