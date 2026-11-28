# Eight Tajika families checked against the November reports

The application now uses one coherent PL9 relation model for eight supported
families, their annual/monthly formations and the accompanying aspect lists.
This corrects the mismatched 2025 and 2027 comparisons while preserving the
2026 result. Eight other families, including Nakata and Yamaya, remain unconfirmed.
This is not a claim of all-sixteen PL9 parity.

## Primary evidence and chart binding

The user explicitly identified the new `1.pdf`, `2.pdf` and `3.pdf` as the
2025, 2026 and 2027 annual charts for the previously confirmed Marko birth
inputs: 26 December 1976, 11:55 CET, Sisak 45°27′ N, 16°22′ E.
The PDFs themselves do not print chart dates or planetary coordinates.
[The observation fixture](../Packages/JyotishCore/Tests/JyotishCoreTests/Fixtures/PL9TajikaNovemberReports.json)
keeps their printed fields separate from the later user-confirmed input bindings.

| New attachment | User-confirmed annual year | PDF SHA-256 |
|---|---:|---|
| 1.pdf | 2025 | `bae6c0e6a3c5887cd371cfdd19b671a48724a174a3d4db6c79e7583bd8a14f8f` |
| 2.pdf | 2026 | `371f9f2426ab2589377f7030854aed4249f4ee4e45ec70a4d9494e8019f36c71` |
| 3.pdf | 2027 | `b1eb0f7554f644d11ecccc824c9be1ded6b1afc59838ea37b93aeb34b61f38e2` |

These November attachments are distinct from earlier PDFs with the same filenames.
The screenshot title is **Parashara’s Light 9.0**, and its “Current version:”
field literally shows **`05/19/2022`**. This is a date-like version label, not
an inferred numeric build number or an embedded producing-build field in each PDF.

## Exact comparison scope

All **48 raw presence flags** and **60 printed pair entries** are preserved,
including Nakata in 2026 and the newly positive Yamaya in 2027.
Production comparisons cover eight supported flags per chart: **24 flags** and
**54 listed pair entries**, including checks that no extra supported pairs appear.
Counts below are independently counted source entries, not generated expectations.

| Supported family | 2025 pairs | 2026 pairs | 2027 pairs |
|---|---:|---:|---:|
| Iqabala / Ishkavala | 0, absent | 0, absent | 0, absent |
| Induvara | 0, absent | 0, absent | 0, absent |
| Ithasala | 6 | 6 | 3 |
| Esharpha / Isarapha | 2 | 3 | 3 |
| Manua / Manau | 6 | 5 | 3 |
| Kamboola / Kambula | 3 | 0, absent | 0, absent |
| Rudda / Radda | 6 | 5 | 3 |
| Duphali-Kutta / Duparikutha | 0, absent | 0, absent | 0, absent |
| Total listed pairs | **23** | **19** | **12** |

These charts positively exercise Kamboola in 2025 and Radda in all three years.
They do not positively validate Iqabala, Induvara or Duphali-Kutta. The separate
secondary fixture includes one positive Duphali-Kutta observation; sparse
positive coverage must not be presented as universal agreement.

## One relation model throughout the application

The fixed application profile explicitly requests `.parasharaLight`:

- Faster/slower uses the fixed order Moon, Mercury, Venus, Sun, Mars, Jupiter,
  Saturn. Actual signed speeds determine retrogression, not that ordering.
- Ordinary contacts use sign aspects and a strict degree-in-sign gap inside
  half the sum of deeptamshas. The seven orbs are Sun 15°, Moon 12°, Mars 8°,
  Mercury 7°, Jupiter 9°, Venus 7° and Saturn 9°.
- Ithasala combines ordinary applying contact, complete contact below 1°,
  terminal-degree future-sign contact and adjacent-sign crossing contact.
  Ordinary application requires the faster planet to be direct and behind.
  Complete contact has its own condition; it is not an angular equality test.
- Esharpha requires the faster-ranked planet ahead by more than 1°, within
  the ordinary sign/degree orb. Retrogression does not swap the planetary roles.
- Manua, Kamboola, Radda and Duphali-Kutta use the **ordinary** Ithasala gate.
  Reusing the four-subtype union would introduce incorrect derived formations.
- Radda uses the tested combustion, debility, dusthana or malefic-sign predicates.
  Duphali-Kutta uses explicit dignity and Panchavargiya thresholds, not a
  fabricated strength ratio or a list of particular reference planets.

The same relation frame supplies the yoga groups and applying/separating cards
in both iPhone and Mac views. Each of the twelve monthly reports is recalculated
from its own positions and ascendant in the calculation worker. The first
monthly chart coincides with its annual chart. These are data-flow checks;
the three primary PDFs are annual observations and provide no monthly yoga oracle.

The older six-family angular/minimum-orb/physical-speed behavior remains the
default of its existing core APIs for regression compatibility. The application
chooses the new profile explicitly; those defaults are not silently rewritten.

## Remaining limits and verification

Nakata, Yamaya, Gairi-Kamboola, Khallsara, Dutthotta-Daivira, Tambira, Kutta and
Durupha remain outside the supported application list. Their printed flags are
preserved as observations, not overwritten with false results.
In 2027, Yamaya lists Moon–Jupiter and Sun–Jupiter, both also labeled Esharpha.
A rule requiring both legs to apply cannot reproduce that observation. Relaxing
it creates false positives in the other primary charts; no fitted gate is promoted.

The [earlier all-sixteen audit](TAJIKA_ALL16_AUDIT.md) is a historical snapshot
at commit `0999948`. Its 161-chart research statistics and known Manua, Kamboola,
Ithasala and transfer discrepancies are retained, not reclassified as successes.
They preclude claiming complete PL9 parity from these three primary matches.

All **216 core XCTest tests pass in Debug and Release**, including ten new
focused relation, primary-report and secondary-condition tests. The actual `NativeCalculations` bridge also
passes all 24 supported flags and 54 listed pairs, with annual and Native
aspect lists using the same `.parasharaLight` convention. It recalculates
**36 monthly reports** across the three years. The
[native verification artifact](PL9_TAJIKA_NOVEMBER_FIX.json) records these checks.
The bridge's seven natal SB ratios/rupas/ranks, all twelve 2026 monthly lords,
twenty Sahams within 1″ and polar-availability checks also pass unchanged.
The hosted app-test source type-checks, SwiftUI syntax parses, and the static
Xcode project validation passes.
Apple builds and SwiftUI execution require Xcode and are separate from these
Linux numerical and dataflow checks.
