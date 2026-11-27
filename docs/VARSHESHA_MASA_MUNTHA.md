# Annual lord, monthly lord and Muntha reference checks

This revision addresses three separate outputs for the supplied 2026–2027 PL9
case: Varshesha, Masa Pravesha lord and the annual/monthly Muntha longitude.
Inputs and calculation preferences are in [PARASHARA_REFERENCE.md](PARASHARA_REFERENCE.md).

## Annual lord eligibility

The previous implementation required a candidate to aspect the exact degree
of the annual lagna within the planet's deeptamsha. For this example that
excluded Jupiter in Leo from the trine to Sagittarius: its degree residual is
about 9.80°, just beyond Jupiter's 9° orb. Venus was excluded too, leaving
Saturn as the winner even though Jupiter has the largest candidate Bala.

The app now selects `VarsheshwaraConvention.parasharaLight` and `.tajika`
Panchavargiya strength. Both annual and monthly elections use five offices.
Moon is excluded from the primary competition; the strongest aspecting
non-Moon officeholder wins if its unrounded strength is at least 5. Exact
ties follow Sun-to-Saturn planet order. Otherwise the Muntha lord is selected,
and that fallback may itself be Moon. Sign aspects include conjunction;
degree orb is not an additional gate. The office day flag is calculated from
the ecliptic Sun/Lagna relationship.

For the supplied input the corrected candidate scores are Jupiter **15.17**,
Venus **15.14** and Saturn **8.50**; the selection is **Jupiter**. The new
`st.pdf`, `1.pdf` and `2.pdf` confirm both the full strength matrix and PL9's
explicit Year Lord label.
`legacyOrb` remains the library default for the original Python fixtures.

The compatibility rule is documented in the pinned, unaffiliated
[Ganaka comparison](https://github.com/rhuan28/ganaka/blob/08589fa0c0b2b75bb4c99303016f1c651f610035/docs/spec/time/varshaphala.md#the-year-lord).
Its formulas are independently checked against the user's twelve PDF labels;
it is not treated as vendor-published literature. Legacy degree/orb and
sign-aspect policies remain in the library for regression comparisons.

## Monthly lord

The PL9 `MasaLord.calculate` policy uses the five natal-lagna, Muntha,
monthly-lagna, day/night luminary-sign and triplicity offices. It reuses the
annual election rule, without adding the annual lord as a sixth office.
Legacy calls retain their former six-office behavior where requested.

All twelve independent ML labels in `ma.pdf` now agree:

| Monthly entry, fixed CET | PL9 ML | Calculated ML |
| --- | --- | --- |
| 27 December 2026 | Jupiter | Jupiter |
| 25 January 2027 | Venus | Venus |
| 24 February 2027 | Jupiter | Jupiter |
| 26 March 2027 | Venus | Venus |
| 26 April 2027 | Venus | Venus |
| 27 May 2027 | Venus | Venus |
| 27 June 2027 | Mercury | Mercury |
| 28 July 2027 | Mercury | Mercury |
| 29 August 2027 | Mars | Mars |
| 28 September 2027 | Mercury | Mercury |
| 29 October 2027 | Mercury | Mercury |
| 28 November 2027 | Jupiter | Jupiter |

March's Venus requires the PL9 Aquarius first Hudda ruler, Venus, raising its
strength from 11.391362 to 14.203862, above Saturn 12.343640. August's Moon
remains an officeholder with an aspect, but does not compete in the primary
election; Mars wins at 9.934531. These are generic rule changes, not per-month
exceptions. Detailed before/after evidence is in
[MASA_LORD_PL9_FIX.md](MASA_LORD_PL9_FIX.md).

The annual context must match the monthly series' starting Julian day, solar
longitude, ephemeris time convention and node convention. Legacy calls without
annual context get no invented monthly lord or Muntha. Both app targets pass
the complete context and show the selected planet and candidate details.

The caller supplies the Muntha sign explicitly. The app currently uses the
progressed monthly Muntha. All first six references remain in Taurus, so they
cannot distinguish that choice from a fixed annual Muntha in lord selection.
The eighth entry, **28 July 2027**, distinguishes them: progressed Gemini
Muntha gives Mercury, fixed annual Taurus gives Jupiter. The complete PDF
confirms **Mercury**, supporting the progressed scope in this example.

## Full Muntha position

The annual position is `normalize(natal ascendant + 30° × completed years)`.
The natal degree is retained, and integer years are reduced before conversion
to avoid overflow. For 2026 the supplied birth has 50 completed years, placing
Muntha in **Taurus**, with **Venus** as its lord.

Monthly Muntha advances continuously from the annual return by 30° per
365.25 days. It is not advanced by an arbitrary fixed 2.5° for every solar
month: actual monthly intervals have different lengths. The supplied six
increments match this Julian-year convention within 1″; a single example does
not prove a universal PL9 year convention.

The exact external monthly positions are Taurus 16:30:57, 18:56:06, 21:22:10,
23:50:12, 26:20:45 and 28:53:44. Absolute end-to-end values pass a separate 10″
budget. The native baseline is Taurus **16:30:51** when rounded to seconds;
the approximately 5.7″ difference includes the existing 3.69″ natal ascendant
residual and the report's own 2″ difference between printed natal and annual
starting degrees. No constant angle is added to conceal that discrepancy.

Annual and monthly views now show sign, degrees, minutes, seconds and Muntha
lord. Rounding across 30°/360° is handled before formatting.

## Keeping the comparison year

The header explicitly shows the selected annual cycle. Editing the same
person's coordinates no longer discards a manually selected year. Switching
people initially selects the active year; the user can choose a different
year or explicitly select “Trenutačna Varshaphala”. Comparing the supplied
reference requires **2026–2027**, whereas the active cycle before the December
2026 solar return is 2025–2026.

## Validation

Core tests cover all twelve external labels, full-precision ranking, threshold
and fallback behavior, Moon eligibility, exact ties, corrected Hudda endpoints,
day boundaries and the annual-to-monthly context. Legacy regression tests
continue to use the explicit legacy policy. The real native calculation bridge
has also been compiled and executed with a temporary Combine shim and verifies
Jupiter, all twelve monthly winners, five offices and shared displayed strengths.

SwiftUI syntax/project checks and hosted-test source type checking are separate
from a real Apple build. iOS/Catalyst UI execution requires Xcode and has not
run in this Linux session.
