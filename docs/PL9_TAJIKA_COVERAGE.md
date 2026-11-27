# Tajika report coverage against the supplied PL9 PDFs

The user supplied `ta.pdf` and the earlier `tajika.pdf` for the annual chart
beginning 27 December 2026. `PL9TajikaReport.json` transcribes all sixteen
reported names, their presence flags and listed planet pairs. The original
documents are not bundled with the application. The source hash for `ta.pdf`
is `fd161a6a0a3ef9234e987060edaecbbb26d6e4a65b1d453c1cd4a3953f130263`.

## What the application can currently compare

The PL-facing `Tajika.activeYogas` report returns only the following supported
conditions. A group appears only when active; unsupported conditions are
reported separately as unconfirmed coverage.

| PL9 label | Internal name | Supplied annual reference |
| --- | --- | --- |
| Iqabala | Ishkavala | Absent |
| Induvara | Induvara | Absent |
| Ithasala | Ithasala | Exact six listed pairs match |
| Esharpha | Isarapha | Exact three listed pairs match |
| Manua | Manau | Exact five listed pairs match |
| Kamboola | Kambula | Absent |

Ithasala/Esharpha use angular aspects within both individual deeptamshas and
actual signed planetary speeds. Manua checks the hostile conjunction, square
or opposition from Mars or Saturn to the faster member of an applying pair.
Kamboola requires an applying Moon contact to at least one member of an
applying pair, with the Moon outside that pair. Synthetic tests cover its
positive and separating-Moon cases; the supplied reference verifies absence.

The concentration conditions use the existing classical house definitions:
Ishkavala places all seven planets in kendras/panapharas; Induvara places all
seven in apoklimas. The PL Iqabala description says “Aploklimas” instead of
panapharas, so the wording alone does not prove that program's positive-case
rule. Both computed concentration conditions are absent in the supplied chart.

## Conditions not presented as confirmed PL9 results

The following names are in `Tajika.chartWideYogaLimitations`. Omission means
**unconfirmed**, not a computed negative result.

| PL9 label | Why the previous approximation is insufficient |
| --- | --- |
| Nakata | The PL report lists Mars–Mercury, Mars–Sun, Jupiter–Mercury and Jupiter–Sun. The previous scan returned different endpoint pairs and mediators. The printed no-aspect/mediator condition does not explain those displayed pair identities. |
| Yamaya | The previous scan returned Moon–Mercury and Moon–Sun via Jupiter, while PL reports absence. Treating any two in-orb contacts as transfer of light is insufficient. |
| Rudda | PL lists Mercury–Sun, Mercury–Mars, Mercury–Saturn, Sun–Mars and Sun–Saturn. The inherited retrograde/combustion rule misses two of these and adds Moon–Jupiter. The printed retrograde condition would itself include Jupiter, so an undocumented additional rule remains unresolved. |
| Duphali-Kutta | The meanings of “otherwise strong” and “weak” are not numerically specified. Not being exalted or in one's own sign is not sufficient evidence of weakness. |
| Dutthotta-Daivira | The previous dignity/retrograde/combustion proxy returned Mercury–Jupiter via the Moon, while PL reports absence. Its weakness and helper qualifications are unresolved. |
| Gairi-Kamboola | Requires an unqualified Moon, future sign entry and a powerful helper; numerical qualifications are unspecified. |
| Khallsara | Requires an unqualified Moon and relationships to a particular applying pair. A globally void Moon is not an equivalent substitute. |
| Tambira | The report explicitly refers to Lagnesh/Karyesh and future sign entry. Arbitrarily selecting every pair does not supply that context. |
| Kutta | Requires Lagnesh/Karyesh, strength and benefic/malefic aspects. The report does not establish a generic chart-wide replacement. |
| Durupha | The printed condition explicitly refers to Lagnesh/Karyesh; its simultaneous weakness, combustion and retrograde requirements differ from the imported proxy. |

In particular, PL marks **Nakata and Rudda present**. Their absence from the
application's supported list must not be interpreted as agreement with an
absent PL result. Matching all sixteen yogas remains unfinished work.

The original `karyeshaYogas` and global numerical APIs remain available for
the unchanged Python-reference comparisons. Their extra predicates are not
used as substitute PL9 results in the application report. No Moon exception,
fitted strength threshold or sample-specific pair list is used to force a
match. Monthly reports use the same supported rules on each month's own
positions; the supplied annual yoga PDF does not establish monthly parity.

## Verification

External checks compare all supported positive and negative flags and exact
pair sets using the independently transcribed annual positions. A separate
coverage check accounts for every one of the sixteen source names as either
compared or explicitly unconfirmed. Legacy numerical tests continue to cover
the retained original predicates. Apple application builds and UI execution
remain separate from these core checks.

## Expanded all-sixteen audit

The [complete audit](TAJIKA_ALL16_AUDIT.md) now checks every source family,
including 161 secondary annual observations. Radda and Duparikutha each pass
their individual presence/pair comparisons, but their reconstructed relation
base differs from the existing six-family engine. The broader reconstruction
also has known counterexamples. These research predicates are therefore kept
outside the application target; production remains six supported families and
ten explicitly unconfirmed. No claim of complete sixteen-family parity is made.
