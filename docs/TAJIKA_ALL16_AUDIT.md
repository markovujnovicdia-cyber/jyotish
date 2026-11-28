# All sixteen Tajika families: evidence and remaining gaps

**Historical snapshot at commit `0999948`, before the November correction.**
The six-family runtime description, 161-chart research statistics and JSON
`runtime.changed: false` below describe that earlier audit. They are preserved
as historical facts. The current application uses eight families in one PL9
relation model; see [the November correction](PL9_TAJIKA_NOVEMBER_FIX.md).
New primary 2027 evidence also contains positive Yamaya, so the older source's
zero-count observations must not be read as universal absence.

The request is to confirm all sixteen PL9 yoga families for annual and monthly charts.
Production retains **six supported families and ten explicitly unconfirmed**.
Rudda/Radda and Duphali-Kutta/Duparikutha pass individual research comparisons,
but their different relation base is not mixed into the existing runtime engine.
The complete candidate has counterexamples and is not shipped as confirmed PL9 math.

## Evidence and meaning of a match

- Primary: the user's `ta.pdf`, SHA-256
  `fd161a6a0a3ef9234e987060edaecbbb26d6e4a65b1d453c1cd4a3953f130263`.
  [The unchanged observation fixture](../Packages/JyotishCore/Tests/JyotishCoreTests/Fixtures/PL9TajikaReport.json)
  contains sixteen presence flags and 23 listed pair entries across five positive families.
- Secondary: the unaffiliated [Ganaka comparison, pinned to 08589fa0](https://github.com/rhuan28/ganaka/tree/08589fa0c0b2b75bb4c99303016f1c651f610035).
  Its 270 annual report artifacts include 161 with reported age at most 120.
  The candidate was replayed on those 161 printed-input observations, without dropping disagreements.
  This checks yoga rules; it does not independently validate the underlying return astronomy.
- The [machine-readable audit](TAJIKA_ALL16_AUDIT.json) preserves source identities and discrepancies.
  The experimental [candidate](../research/PL9Tajika/ParasharaLightTajika.swift) and
  [transfer model](../research/PL9Tajika/ParasharaLightTransfers.swift) are outside the application target.

Checking sixteen flags in one chart does not positively validate sixteen algorithms:
eleven primary flags are negative. A positive example tests a formation; a negative
example tests its absence. Neither establishes parity across settings, report models,
versions or unseen charts. The secondary corpus contains no monthly yoga oracle.

## Complete family matrix

“Source +” counts printed positive observations, not successful calculations.
The two denominators are all 270 artifacts / the 161 replayed observations.
“Flag differences” concerns the experimental candidate, not the production implementation.

| PL9 family / application name | Primary ta.pdf | Source +: 270 / 161 | Candidate flag differences / 161 | Production |
|---|---|---:|---:|---|
| Iqabala / Ishkavala | Absent | 15 / 12 | 0 | Supported |
| Induvara | Absent | 0 / 0 | 0 | Supported; no positive oracle here |
| Ithasala | Present, 6 pairs | 269 / 161 | 0 | Supported |
| Esharpha / Isarapha | Present, 3 pairs | 264 / 156 | 0 | Supported |
| Nakata / Nakta | Present, 4 listed legs | 0 / 0 | 86 | Unconfirmed |
| Yamaya | Absent | 0 / 0 | 30 | Unconfirmed |
| Manua / Manau | Present, 5 pairs | 252 / 152 | 0 | Supported within documented scope |
| Kamboola / Kambula | Absent | 97 / 56 | 2 | Supported within documented scope |
| Gairi-Kamboola / Gairi-Kambula | Absent | 0 / 0 | 0 | Unconfirmed |
| Khallsara / Khallasara | Absent | 0 / 0 | 0 | Unconfirmed |
| Rudda / Radda | Present, 5 pairs | 260 / 156 | 0 | Research predicate only |
| Duphali-Kutta / Duparikutha | Absent | 1 / 1 | 0 | Research only; sparse positive evidence |
| Dutthotta-Daivira / Duttota | Absent | 0 / 0 | 0 | Unconfirmed |
| Tambira | Absent | 1 / 1 | 4 | Unconfirmed |
| Kutta | Absent | 56 / 33 | 53 | Unconfirmed |
| Durupha | Absent | 0 / 0 | 0 | Unconfirmed |

The experimental candidate matches **2,401/2,576 presence fields**, with no evaluation errors.
Radda and Duparikutha each match **all 161 presence flags and all explicitly listed pair sets**.
On the primary chart it matches sixteen flags, but direct pair-list equality is
15/16: its inferred Nakata graph differs from the PDF's four listed helper legs.
The candidate's remaining raw pair-set disagreements are Ithasala 1, Nakta 86,
Yamaya 30, Manau 15, Kambula 5, Tambira 3 and Kutta 28.
An empty pair field alongside a true flag means the report did not list identities;
it must not be read as a prohibition on every pair. Raw pair-set counts therefore
are not a complete semantic score, especially for Kutta and Tambira.

## Mathematical model and unresolved choices

The secondary [written specification](https://github.com/rhuan28/ganaka/blob/08589fa0c0b2b75bb4c99303016f1c651f610035/docs/spec/time/varshaphala.md)
and [numbered reconstruction](https://github.com/rhuan28/ganaka/blob/08589fa0c0b2b75bb4c99303016f1c651f610035/packages/core/src/varshaphala/yogas.ts)
provide concrete algorithm facts, but also acknowledge report mismatches.
The research candidate keeps those uncertainties visible:

The six production families retain their existing angular/physical-speed policy.
The two individually matching research conditions use a different ordinary-Ithasala
predicate. Their agreement on the primary chart does not make those policies
interchangeable: adding them could show a derived yoga without its displayed Ithasala.
They remain outside the runtime pending a coherent, independently verified relation model.

- **Global structure:** Iqabala uses all seven planets in angular/succedent houses;
  Induvara uses all seven in cadent houses. Nodes do not participate. The primary
  Iqabala description's “Aploklimas” wording conflicts with that structural rule.
- **Ithasala/Esharpha:** the reconstruction uses fixed Moon-to-Saturn speed rank,
  strict mean orbs and degree-in-sign gaps. Ithasala has ordinary, complete below 1°,
  terminal-degree and crossing-sign variants. Only ordinary Ithasala feeds its derived
  yogas. Complete Ithasala does not impose the ordinary retrogression/direction gate.
  The existing six-family production policy is not silently replaced by this model.
- **Transfers:** the secondary report suppresses Nakata/Yamaya, yet primary `ta.pdf`
  explicitly contains Nakata. Its four listed legs are consistent with two transfers
  between Mars/Jupiter via Mercury/Sun, but the PDF does not identify that graph itself.
  A general transfer candidate fits those observations and disagrees with 86/30 secondary
  flags. Neither blanket suppression nor that inferred graph is confirmed universally.
- **Manua/Kamboola/Rudda:** ordinary-Ithasala gating, malefic aspect kind, self-aspects,
  leading-Jupiter omissions and Moon participation affect the pair lists. Rudda's
  reconstructed condition uses combustion, debility, dusthana placement or malefic aspects;
  the primary prose also mentions retrogression and an inimical house. The individually
  matching Radda research predicate does not establish that broader prose as an algorithm.
- **Gairi/Khallsara:** “unqualified Moon” is not an ordinary weak-planet label. The
  reconstruction excludes both exalted and debilitated Moon, tests several division scores
  and forbids existing sign aspects. Its Hudda threshold 29 exceeds that component's
  maximum 15. There are no positive observations to settle this peculiarity.
- **Duphali/Dutthotta:** Duphali uses slow-planet dignity/strength and fast-planet strength
  below 5 with further gates. Dutthotta's reconstruction omits the helper Ithasala link
  required by the primary prose. Its zero positive examples cannot resolve that conflict.
- **Tambira/Kutta:** the report scans the chart's Lagna lord against other planets.
  Tambira's reconstructed terminal degree belongs to the first argument, whereas primary
  prose assigns it to Karyesh and mentions strong helpers. Kutta's reconstructed aspect
  pattern omits a strength test and fails many printed flags. No fitted threshold is added.
- **Durupha:** the reconstructed conjunction of dusthana placement, retrogression and
  combustion has no positive oracle here. Synthetic predicate tests would not confirm PL9.

## Evidence needed to extend support

Primary PL9 PDFs with positive remaining families and nearby negative examples are needed,
particularly Kutta, Tambira, Gairi-Kamboola, Khallsara, Dutthotta-Daivira and Durupha.
For transfers, another positive Nakata/Yamaya report should identify its participants or
worksheet context. Each batch needs the chart inputs, PL9 build/version, worksheet/report
selection, and relevant calculation settings. Matching monthly reports are needed before
claiming monthly-reference parity. Existing data and disagreements remain preserved.

Three concrete source cases are supplied in [the input CSV](TAJIKA_REFERENCE_CASES.csv)
so additional primary exports do not require searching for a rare positive yoga.
Use the birth UTC column with a manual UTC+00:00 time zone and DST zero; negative
longitude is west. The target annual year comes from `printed_return_date`,
not the corpus's `source_clock` label. Coordinates are reference
inputs and should not be replaced by a nearby city's coordinates.

| Source case | Reported positive | Birth UTC | Target annual year |
|---|---|---|---|
| ref-0109 / 2000 | Kutta | 6 April 1950, 15:53:10 | 1999 |
| ref-0129 / 2000 | Tambira | 6 May 2005, 10:46:55 | 2005, age zero |
| ref-0095 / 2030 | Duphali-Kutta | 12 September 2008, 05:30:23 | 2029 |

These are source observations to check in the user's PL9 build, not newly
confirmed expected application results. The CSV retains the source paths,
hashes, printed return times and higher-precision JD inputs.


## Verification of this audit

All **206 core XCTest tests pass in Debug and Release**. The three new tests
preserve independent source transcriptions, rare positives and the primary
Nakata contradiction; they are not sixteen new algorithm confirmations.
The research script was replayed against both twelve selected and all 161
supported-age observations after rebuilding the unchanged core, reproducing
the persisted statistics. The exporter reproduces the checked-in selection.
The Xcode project structure check passes. No runtime app/core calculation
source changed in this audit, and no Apple build or UI run was performed.
