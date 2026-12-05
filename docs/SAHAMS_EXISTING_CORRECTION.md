# Correction of the existing twenty Sahams

Historical PL9 compatibility correction. The December 2026
[Sahama Analysis Engine](SAHAMA_ANALYSIS_ENGINE.md) now displays the expanded
Balabhadra catalogue. The old twenty-formula API and the measured comparisons
below remain independent regression evidence, not a claim about the new UI.

The iPhone and Mac apps retain exactly their existing **20 Sahams**. Every
one now agrees within **1 arcsecond** with the user's independent `sa.pdf`
for the 2026–2027 return. Preeti and Vyapara are included; no result is skipped.
The other 17 Sahams in that PDF were not added, as requested.

The largest measured residual is **+0.660235″, Artha**. This is a one-arcsecond
coordinate comparison for the supplied case, not a claim that every displayed
rounded second is identical or that all PL9 cases have been validated.

## What changed

The explicit Saham convention `.parasharaLight` uses Vidya − Punya + Lagna
for Preeti and Mars − Mercury + Lagna for Vyapara, with the directed-arc
correction. Putra reverses at night; Bandhu, Sraddha, Preeti and Vyapara retain
their fixed operands. The ending point of the directed arc is excluded.
Whole-sign house lords are retained, while Artha, Labha and Paradesa use the
Sripati house midpoints. All three legacy formula profiles remain unchanged.

The app's fixed astronomy profile is now `.parasharaLight2000`: the complete
Swiss Ephemeris 2.00.00 Delta-T table/interpolation and forecast, together with
the documented PL9 closed-form Lagna and Sripati geometry. Its 2019 endpoint
is 70.00 seconds, unlike the previous forecast-only profile's 69.50. Solar
roots use a 1e−9-degree tolerance for this explicit profile. These are general
algorithm choices, not an offset fitted to this birth or return.

Formula, time and angle facts were implemented independently from the pinned,
unaffiliated [Ganaka compatibility specification](https://github.com/rhuan28/ganaka/tree/08589fa0c0b2b75bb4c99303016f1c651f610035/docs/spec):
`time/varshaphala.md`, `delta-t.md`, `lagna.md` and `houses.md`. This source is
not a verified vendor bibliography; the independent oracle is the user's PDF.

## Measured evidence

Inputs remain 26 December 1976, 11:55 CET, Sisak 45°27′N / 16°22′E, annual
year 2026. Native return minus the printed 07:43:23 CET is **−0.330713 s**;
annual Lagna minus the printed Sagittarius 12°15′23″ is **+0.188895″**.

| Saham | Native minus PDF (″) | Saham | Native minus PDF (″) |
| --- | ---: | --- | ---: |
| Punya | +0.231738 | Vidya | +0.146052 |
| Yasha | −0.447499 | Mitra | −0.165899 |
| Vivaha | +0.244477 | Preeti | +0.103210 |
| Putra | −0.048688 | Karma | −0.193894 |
| Vyapara | −0.193894 | Artha | +0.660235 |
| Labha | +0.302012 | Roga | −0.229118 |
| Matri | +0.551326 | Pitri | −0.186275 |
| Bandhu | +0.297681 | Bhratri | +0.369326 |
| Rajya | −0.186275 | Sastra | +0.122143 |
| Sraddha | +0.100467 | Paradesa | −0.017577 |

[The measured JSON](SAHAMS_EXISTING_CORRECTION.json) preserves all twenty
residuals. Source observations and PDF hashes remain unchanged in
[PL9UploadedReports.json](../Packages/JyotishCore/Tests/JyotishCoreTests/Fixtures/PL9UploadedReports.json).
Only derived assessment entries for the resolved discrepancies were cleared.
The older [uploaded audit](PL9_UPLOADED_REPORT_AUDIT.md) retains its historical
pre-fix numbers rather than replacing them with current output.

A separate formula check supplies the PDF's own rounded Lagna and planetary
angles. Sixteen of the 17 non-cusp results agree numerically at the printed
second; Mitra differs by +1″. The test allows **3″** for propagation of rounded
inputs. The PDF supplies no numerical annual Sripati midpoints, so its three
cusp-dependent fields are excluded from this direct-input check. The JSON
marks their native-cusp hybrid values explicitly; all three are included in
the complete native twenty-field comparison above.

## Validation and limits

The focused run passed **13 tests**: six direct Saham/day-night tests and seven
uploaded-report regressions. Six additional astronomy tests check the time
profile, Lagna/Sripati values and legacy isolation. All **203 core tests pass
in Debug and Release**. The executed current-profile native app bridge also
retains all seven external SB ratios/rupas/ranks, all twelve monthly lord
labels and twenty Sahams within 1″, and verifies the explicit high-latitude
Swiss-geometry notice flag. These Linux checks do not replace an Apple UI run.

```sh
bash scripts/test-core.sh --filter 'UploadedPL9ReportsTests|SahamsPL9Tests|ParasharaLightPrecisionTests'
```

The strict PL9 angle API throws when its geometry is unavailable. For latitude
magnitudes above 65°, the native app explicitly selects Swiss geometry and
shows that PL9 angular agreement is unverified; it does not silently present
those angles as a PL9 match. The core's separate SB latitude and finite Chesta
cycle limits remain in force. Actual iPhone/Catalyst UI execution requires
Xcode and is not established by Linux tests.
