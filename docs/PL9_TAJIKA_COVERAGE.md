# Tajika report coverage against the supplied PL9 PDFs

The application supports **eight families** through the explicit
`.parasharaLight` profile. Eight remain unconfirmed. The November reports now
identify three annual charts, 2025–2027, rather than only the earlier 2026 case.

The [classical-source check](TAJIKA_KLASICNI_IZVORI.md) confirms all sixteen
textual definitions in Nīlakaṇṭhī and Hāyanaratna. It does not establish
all-sixteen PL9 parity. The user explicitly retained strict PL9 matching
as the final calculation basis. Coverage and methodology prose have been
removed from the shared iPhone/Mac interface at the user's request; this
document retains the scope of the implementation.

## What the application compares

A group appears only when active. Unsupported conditions are recorded here
as unconfirmed coverage and are not returned as negative calculations.

| PL9 label | Internal name | Primary evidence, 2025 / 2026 / 2027 |
|---|---|---|
| Iqabala | Ishkavala | Absent / absent / absent |
| Induvara | Induvara | Absent / absent / absent |
| Ithasala | Ithasala | Exact 6 / 6 / 3 listed pairs |
| Esharpha | Isarapha | Exact 2 / 3 / 3 listed pairs |
| Manua | Manau | Exact 6 / 5 / 3 listed pairs |
| Kamboola | Kambula | Exact 3 pairs / absent / absent |
| Rudda | Radda | Exact 6 / 5 / 3 listed pairs |
| Duphali-Kutta | Duparikutha | Absent / absent / absent |

These comparisons cover **24 supported presence flags and 54 printed pair
entries**, including absence of additional supported pairs. All 48 raw
sixteen-family flags are retained, including Nakata and Yamaya positives.
The [November correction](PL9_TAJIKA_NOVEMBER_FIX.md) records the three source
hashes, literal version evidence and the user-confirmed chart bindings.

## One relation model for groups and aspect lists

The fixed PL9 profile uses Moon-to-Saturn speed ranks, sign aspects and strict
half-sum deeptamsha gaps by degree within a sign. Physical relative velocity
does not select the faster planet. Ithasala includes ordinary, complete below
1°, terminal-degree and adjacent-sign crossing subtypes; Esharpha uses its
separating degree condition. Derived yogas use ordinary Ithasala, so a crossing
or complete contact does not automatically create every derived condition.

Manua uses Mars/Saturn sign aspects on the faster member. Kamboola requires
ordinary Moon Ithasala to a member of the ordinary applying pair, with the Moon
outside that pair. Radda tests combustion, debility, dusthana placement or
malefic sign aspects. Duphali-Kutta tests the slower planet's strong dignity
or Panchavargiya at least 15, with the faster below 5, outside strong dignity
and not combust. These numerical predicates are not expansions of every
condition listed in PL9's prose descriptions.

The concentration conditions place all seven planets in angular/succedent
houses for Ishkavala, or all in cadent houses for Induvara. The primary Iqabala
description says “Aploklimas”; that wording alone does not establish a positive
rule. All three primary concentration observations are negative.

The older angular/minimum-orb/physical-speed policy remains available in the
legacy API for independent regression comparisons. The application explicitly
uses the new coherent profile. Monthly reports use each month's own positions
and ascendant in the worker; the annual PDFs are not a monthly yoga oracle.

## Eight conditions not presented as confirmed results

These names remain in `Tajika.chartWideYogaLimitations`. Omission means
**unconfirmed**, not absent.

| PL9 label | Unresolved evidence |
|---|---|
| Nakata | Present with four listed pairs in 2026, absent in 2025/2027. Endpoint/mediator roles and conjunction-versus-aspect treatment are not confirmed generally. |
| Yamaya | Present with Moon–Jupiter and Sun–Jupiter in 2027; both are also listed as Esharpha. Requiring two applying collector legs cannot explain this, while relaxed rules create false positives. |
| Dutthotta-Daivira | The reconstructed strength test omits the helper Ithasala link required by the primary prose; there is no positive primary example. |
| Gairi-Kamboola | “Unqualified Moon,” future sign entry and powerful-helper qualifications lack positive primary validation. |
| Khallsara | Requires an unqualified Moon and pair-specific relationships. A globally void Moon is not equivalent. |
| Tambira | Lagnesh/Karyesh roles, terminal-degree ownership and strong helpers differ between primary prose and the secondary reconstruction. |
| Kutta | The reconstructed chart-wide pattern disagrees with many printed flags; arbitrary strength cutoffs would not resolve the missing rule. |
| Durupha | Simultaneous dusthana, weakness, combustion and retrograde requirements have no positive primary example. |

The secondary corpus's zero Nakata/Yamaya observations cannot override the
user's positive reports. No sample-specific gate or fixed pair list is used
to turn those remaining contradictions into claimed confirmation.

## Historical broader evidence

[The all-sixteen audit](TAJIKA_ALL16_AUDIT.md) is the historical research snapshot
at `0999948`, with its original numerical JSON retained. Radda and Duparikutha
individually matched all 161 research presence/pair comparisons; Duphali-Kutta
has only one positive secondary example, `2030/ref-0095` (Moon–Sun).
The broader candidate retained one Ithasala pair discrepancy, fifteen Manua
pair discrepancies and two Kamboola presence discrepancies. Those observations
remain limitations; the three primary matches do not establish universal parity.

Core tests and app-bridge checks are numerical/structural verification. Apple
application builds and visual execution remain separate checks requiring Xcode.
