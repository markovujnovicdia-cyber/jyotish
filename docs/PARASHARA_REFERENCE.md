# Parashara’s Light 9 reference comparison

This comparison uses the user-supplied `tajika.pdf`, `var.pdf` and screenshots
of natal positions, Sahams, Mudda periods, monthly charts, birth coordinates
and calculation preferences. The annual reference is December 27, 2026.
Eight additional PDFs (`1`, `2`, `mu`, `sa`, `st`, `va`, `ma`, `ta`) extend the
comparison. Source hashes and raw residuals are in the
[new uploaded-report audit](PL9_UPLOADED_REPORT_AUDIT.md).

- `tajika.pdf` SHA-256: `899c0cd47257fd6335856f1f2a4d0cf871616fc28c0fd1420787430856e468c9`
- `var.pdf` SHA-256: `dc936cf6048c77af3b3d68b672238084b3a57f165b36bc57afad6bda7f43507b`

The original documents are not redistributed. The verified comparisons below
do not establish equivalence with every PL9 option or every Tajika yoga.

## Confirmed inputs and preferences

The birth screenshot gives December 26, 1976, 11:55:00, Sisak:

- Latitude **45°27′00″ N = 45.45**.
- Longitude **16°22′00″ E = 16.366666666666667**.
- PL9 timezone field `−01:00:00` is the correction to UTC; DST is zero.
  Europe/Zagreb resolves this birth uniquely to **10:55 UTC**, not UTC−1.
- Lahiri ayanamsha, additional offset zero; mean Rahu/Ketu.
- True solar return; Vimshottari year **365.25 days**, balance by degree.
- The selected annual-period method is Mudda dasha. Its separate observed
  fixed-year convention is not inferred from the Vimshottari year setting.

Reference tests now use the confirmed coordinates rather than the previously
provisional 45.4881/16.3745. Other people's data and the GeoNames city catalog
are not rewritten. On an existing Mac/iPhone profile, manually enter latitude
`45,45`, longitude `16,3666666667`, and zone `Europe/Zagreb` to compare this case.
The app accepts decimal commas or dots and now shows the saved coordinates.

## Application conventions

Both targets share `NativeCalculations` and the core package. They select:

| Component | Convention | Evidence |
| --- | --- | --- |
| Zodiac | Lahiri, zero additional offset | User preference screenshot; seven classical natal/annual longitudes within 1″ |
| Mean nodes | `meanTropicalTrueAyanamsa`: non-nutated tropical mean node minus true Lahiri ayanamsha | Both supplied node epochs within 1″; annual speed within 1″/day |
| Vimshottari | `.julian`, 365.25 days, initial Moon fraction by degree | User preference screenshot; cycle/balance/boundary tests |
| Tajika aspects | Explicit `parasharaLight`: fixed ranks, sign aspects, strict mean deeptamshas and four Ithasala subtypes | All 24 supported flags and 54 listed pair entries across primary 2025–2027 annual reports |
| Manau | Ordinary Ithasala plus the reconstructed Mars/Saturn sign-relation report gate; no extra malefic orb | Exact 6 / 5 / 3 primary pair sets; broader secondary limitations remain |
| Mudda | Fixed 365.2425-day year; birth phase preserved; complete final major period | All 90 child starts within a documented 90-second budget; final period extends into January 2028 |
| Sahams | `.parasharaLight`: corrected operands/night rules and strict directed arc; PL9 Sripati midpoints with whole-sign house lords | All existing 20 within 1″ of `sa.pdf`; no further Sahams added |
| Annual/monthly lords | Five-office PL9 election, Moon excluded from primary ranking, minimum 5 and Muntha fallback; corrected Tajika Hudda | Annual Jupiter and all 12 independently supplied monthly lord labels match; see `MASA_LORD_PL9_FIX.md` |
| Muntha | Full natal degree plus completed years; continuous monthly progression | All twelve printed positions compared; small absolute starting-degree residual remains |
| Planet strength | Native six-component natal SB; annual/monthly Panchavargiya and Harsha | Annual matrix matches `st.pdf`; the complete supplied natal SB matrix matches within 0.005 virupa; broader comparison limits are in `SHADBALA_NATIVE.md` |

The application now exposes **only the PL9 reference profile**. Its requests
cannot select another time model; old saved model preferences are ignored.
Native calculations and automatic annual-year selection share the same fixed
profile. Alternate core APIs remain available for numerical regression tests.

### Reference time and angle model

The app selects `.parasharaLight2000`: the complete Swiss Ephemeris 2.00.00
Delta-T table, Bessel interpolation, tidal correction and future formula,
including the 2019 endpoint of **70.00 seconds**. The earlier
`historical2019Forecast` used a 69.50-second endpoint and retained current
Swiss historical observations. It remains a legacy comparison API, not the
app's current model.

The current profile independently implements the closed-form PL9 Lagna and
Sripati geometry described in the pinned, unaffiliated Ganaka specification.
The annual/monthly solar roots use a **1e−9-degree** tolerance in this profile.
No per-person coordinate, timestamp or longitude offset is added.
[The Saham correction](SAHAMS_EXISTING_CORRECTION.md) links the exact source
specifications and preserves the current measured output.

For this annual case, the native return is **06:43:22.669 UTC**, versus the
printed **06:43:23 UTC**; the difference is −0.330713 seconds. Annual Lagna
differs by +0.188895″. The previous +0.183-second/−1.524″ measurement belongs
to the earlier profile and remains in the historical uploaded-report audit.
Time models are restored under the ephemeris lock and interleaving is tested.

Strict PL9 geometry reports unavailability rather than silently substituting
angles. Above latitude magnitude 65°, the app explicitly requests Swiss
geometry and shows a notice that PL9 angular agreement is unverified. SB has
its own latitude and finite-cycle availability limits.

## Verified comparisons

The external pair sets are checked in full, including absence of extra pairs:

- Ithasala: Mercury–Sun, Mercury–Mars, Mercury–Saturn, Sun–Mars, Sun–Saturn,
  Moon–Jupiter.
- Esharpha: Moon–Venus, Mercury–Jupiter, Sun–Jupiter.
- Manau: Mercury–Sun, Mercury–Mars, Mercury–Saturn, Sun–Mars, Sun–Saturn.

The Moon–Jupiter conjunction crosses a sign boundary and was previously
rejected. The current PL9 profile includes its cross-sign Ithasala subtype.
The earlier angular policy used both individual deeptamshas to remove an
extra Venus–Jupiter pair; that policy remains in a separate legacy API.
The current profile uses one sign/degree relation frame for eight supported
families and the aspect lists. The three primary matches do not establish
every internal PL9 rule; broader discrepancies remain documented.

All **20 existing Sahams** pass an end-to-end **1″** coordinate comparison
with `sa.pdf`; the largest residual is +0.660235″, Artha. Preeti and Vyapara
are no longer excluded. This does not assert identical rounded seconds in
every field. Seventeen formulas are additionally checked from the PDF's own
rounded angular inputs, allowing 3″ for accumulated rounding; their measured
maximum is 1″. The source supplies no numerical annual Sripati middles, so
Artha, Labha and Paradesa are checked in the native end-to-end comparison,
not claimed as independent printed-cusp-input tests. See
[the twenty-Saham evidence](SAHAMS_EXISTING_CORRECTION.md).

## Periods and display zones

The screenshots use fixed CET (+01:00), including summer. The app offers this
fixed-offset display alongside historical Europe/Zagreb (+02:00 in summer).
Only the clock display changes; the birth zone and computed instant do not.

The supplied Mudda tables support a fixed near-tropical year. Their minute
precision cannot uniquely distinguish 365.2425 from 365.2422 days. The tests
retain a documented 90-second comparison budget, now checked across all 90
child starts. Some residuals exceed minute truncation and remain visible in
the audit; this is approximate agreement. Rescaling the shortened first major period
previously displaced the next subperiod by approximately 2h15m; preserving the
elapsed phase corrects that error.

All twelve monthly timestamps now have external references and fit their
printed minute buckets. The 96 planet degree entries also fit their minute
buckets. The historical audit separately records five older-profile monthly
Lagna discrepancies; these are not a current twelve-Lagna bucket validation.
The older current-time comparison remains tested within 90 seconds. Monthly
calculations in the app now carry the selected time model consistently with
the annual solver. Vimshottari's confirmed 365.25-day preference is tested
independently and does not silently alter the separate Mudda convention.

## Remaining scope

The annual/monthly lord history, full Muntha results and year-selection
behavior are documented in
[VARSHESHA_MASA_MUNTHA.md](VARSHESHA_MASA_MUNTHA.md).

The source list contains 37 Sahams. The app retains its existing twenty and
corrects those twenty; the other seventeen remain outside the requested
scope. No missing value is filled with zero. Aliases include Yasa/Yasha,
Bhratru/Bhratri, Pitru/Pitri, Raja/Rajya and Matru/Matri.

Annual and monthly views now show supported active chart-wide yoga groups,
without a Lagnesha/Karyesha house picker. The report deliberately excludes
question-dependent and undefined predicates; it is not the complete sixteen-yoga
PL9 report. See [PL9_TAJIKA_COVERAGE.md](PL9_TAJIKA_COVERAGE.md). Eight condition
families are exposed; eight remain explicitly unconfirmed. Radda is included.
PL9 marks Nakata active in 2026 and Yamaya active in 2027; their omitted app
results must not be read as confirmed absence. “Unqualified Moon” and several
remaining qualifications are not numerically established by the supplied
reports. Saham day/night
rules also have independent direct-input tests; the user's annual case is daytime.

The [all-sixteen Tajika audit](TAJIKA_ALL16_AUDIT.md) preserves the earlier
`0999948` snapshot and its broader 161-chart secondary comparison. Its historical
six-family/no-runtime-change statements describe that audit, not the current
[eight-family correction](PL9_TAJIKA_NOVEMBER_FIX.md). The new profile resolves
the relation-base mismatch; broader all-sixteen counterexamples remain recorded.

## Validation

All **216 core XCTest tests pass** in Linux Debug and Release. They include
the full twenty-Saham comparison, independent time/angle and day/night tests,
time-mode isolation, Sripati/lord selection, degree-based Vimshottari balance
and the original unchanged Python-reference checks. The previous 190-test
result belongs to the earlier profile baseline. Three newer fixture-integrity
tests preserve source observations; they do not certify all sixteen Tajika rules.

The actual application calculation bridge is also compiled and executed with
a temporary Combine shim: the fixed PL9 profile, six/three pair sets,
seven natal SB ratios/rupas/ranks, all twelve monthly lord labels, twenty Sahams
within 1″, independent monthly strengths and explicit high-latitude notices
pass. The shim is only a Linux compilation aid; it is not an Apple UI test. Application/hosted-test type
checking, SwiftUI syntax and project checks are performed. iOS/Catalyst builds
and UI execution require Xcode and have not run in this Linux session.
