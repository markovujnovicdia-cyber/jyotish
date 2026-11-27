# Uploaded PL9 reports: measured numerical audit

This is **partial agreement with one supplied 2026–2027 case**, not certification
that the applications reproduce every PL9 calculation or all of its settings.
The audit preserves every extracted numerical observation, including mismatches
and fields that the native calculation core does not provide.

This document retains the original measured snapshot. A subsequent correction
resolves its two monthly-lord disagreements: current code matches all 12 PDF
labels. Current selection evidence is in
[MASA_LORD_PL9_FIX.md](MASA_LORD_PL9_FIX.md); its numeric JSON snapshot below
remains the historical pre-fix measurement.

The later natal `sb.pdf` is assessed separately in the
[Shadbala audit](PL9_SHADBALA_AUDIT.md). It does not change the annual/monthly
residuals recorded here.

## Inputs and reproducibility

The reports identify 26 December 1976, 11:55:00 local birth time, Sisak
45°27′N / 16°22′E, CET (10:55:00 UTC). Use latitude `45.45`, longitude
`16.366666666666667`, IANA zone `Europe/Zagreb`, and annual year `2026`.
The printed reports use **fixed UTC+01:00**, including summer dates; this is
separate from the applications' optional civil-time display with DST.

Profile compared: Lahiri, mean tropical node minus true ayanamsha,
`historical2019Forecast`, longitude/both-orbs Tajika aspects, corrected Tajika
Panchavargiya strength and sign-aspect lord election, Sripati Sahams,
365.2425-day Mudda year and complete final Mudda period. This extends the first
partial year into the full overlapping final major period rather than cutting
its subperiods at the next annual boundary.

The independent expected values and original-document SHA-256 hashes are in
[PL9UploadedReports.json](../Packages/JyotishCore/Tests/JyotishCoreTests/Fixtures/PL9UploadedReports.json).
Its `assessment` object is analyst scope metadata, explicitly separate from
source-PDF observations. [PL9_UPLOADED_REPORT_AUDIT.json](PL9_UPLOADED_REPORT_AUDIT.json)
contains all measured residuals. The snapshot was captured from the working
tree based on `f8816e8`, including the new strength and full-period fixes.

Run the scoped regressions from the repository root:

```sh
bash scripts/test-core.sh --filter UploadedPL9ReportsTests
```

The original seven-method run distinguished ten verified lords and two
recorded disagreements. The current six-method regression instead checks all
twelve labels strictly, after the documented election/Hudda fix, while keeping
the separate approximate angular and time budgets.
The complete legacy and feature suites are reported separately by their runner.

## What the uploads add

| PDF | New evidence and overlap |
| --- | --- |
| `va.pdf` | Annual return, Lagna, nine planets and nine daily speeds. Its extracted text is identical to the earlier `var.pdf`; the PDF bytes/hashes differ. |
| `1.pdf` | Repeats annual coordinates; supplies the five lord candidates, annual lord, Muntha degrees/houses and strength matrix. Also prints Uranus, Neptune and Pluto, which the native nine-body chart does not calculate. |
| `2.pdf` | Repeats annual coordinates/strength/candidates, plus dates-only Mudda overview. |
| `st.pdf` | Full seven-planet Harsha and Panchavargiya matrices; repeated in `1.pdf` and `2.pdf`. See [PLANETARY_STRENGTH.md](PLANETARY_STRENGTH.md) and its dedicated regression tests. |
| `ma.pdf` | Extends the earlier screenshot to all twelve monthly starts, 108 printed degree-within-sign entries, twelve monthly lords and twelve Muntha longitudes. |
| `mu.pdf` | Supplies all ten displayed major periods and ninety subperiod beginnings, including the full final Sun period into January 2028. |
| `sa.pdf` | Supplies 37 Sahams. Twenty have native counterparts; seventeen are absent. |
| `ta.pdf` | Same yoga report as the earlier `tajika.pdf` after whitespace normalization; the only extracted-text difference is indentation of the Om symbol. See [PL9_TAJIKA_COVERAGE.md](PL9_TAJIKA_COVERAGE.md). |

## Annual coordinates and election

| Quantity | Measured result | Interpretation |
| --- | ---: | --- |
| Solar return | Native is +0.183 s from printed 27.12.2026 07:43:23 CET | Within the explicit 0.5 s regression budget. |
| Nine planetary longitudes | Largest absolute residual 0.734″ | All nine within 1″. |
| Nine daily longitudinal speeds | Largest absolute residual 0.562″/day | All nine within 1″/day. |
| Annual Lagna | −1.524″ | Outside a 1″ printed-coordinate comparison; checked only as approximate agreement within 2″. |
| Annual lord | Jupiter | Exact categorical match. |
| Muntha sign/lord | Taurus / Venus | Exact categorical match. |
| Muntha house / its lord's house | 6 / 11 | Exact categorical matches using the displayed sign-house convention. |

The annual Muntha starting longitude is about 5.69″ below the printed value.
The natal ascendant itself is about 3.69″ below the natal screenshot, and that
screenshot's degree is 2″ below the printed annual Muntha. No fitted angular
constant is added to the native natal ascendant or Muntha formula.

## All twelve monthly reports

Times below are residuals from the **start of the printed fixed-CET minute**.
All twelve lie in that minute's interval: the minimum is +0.741 s and maximum
+59.156 s. This verifies the printed minute, not an invented exact `hh:mm:00`.
All 96 printed planetary degree-within-sign entries fit their printed arcminute
intervals. The twelve Lagna entries are assessed separately below.

| Month | PL9 monthly lord | Native monthly lord | Time residual (s) | Muntha residual (″) |
| ---: | --- | --- | ---: | ---: |
| 1 | Jupiter | Jupiter | +23.183 | -5.692 |
| 2 | Venera | Venera | +8.906 | -5.912 |
| 3 | Jupiter | Jupiter | +0.741 | -5.874 |
| 4 | Venera | Saturn | +27.673 | -5.851 |
| 5 | Venera | Venera | +54.507 | -5.289 |
| 6 | Venera | Venera | +8.513 | -5.597 |
| 7 | Merkur | Merkur | +19.321 | -4.968 |
| 8 | Merkur | Merkur | +5.326 | -4.454 |
| 9 | Mars | Mjesec | +22.034 | -4.614 |
| 10 | Merkur | Merkur | +7.603 | -4.727 |
| 11 | Merkur | Merkur | +59.156 | -4.002 |
| 12 | Jupiter | Jupiter | +4.969 | -4.065 |

Monthly-lord matches in this historical snapshot were **10/12**. March's fourth panel gives
Venus in PL9 and Saturn natively; August's ninth gives Mars in PL9 and Moon
natively. A generic priority for benefic aspects can fix those two but changes
other supplied months incorrectly, so that rule is not adopted as a fitted fix.
The July eighth panel confirms Mercury, supporting the currently progressed
Muntha candidate over the previously considered fixed annual Taurus candidate
for this case. The later fix gives Venus/Mars for the two disputed entries and
passes all twelve external labels; the old numbers are preserved here as
before-fix evidence, not current results.

All twelve absolute Muntha longitudes are within the existing explicit 10″
approximate budget, with signed residuals from −5.912″ to −4.002″. This is
not agreement at the source's printed 1″ precision.

Five monthly Lagna entries do not fit a literal truncation interpretation of
the printed arcminute. All five remain in the fixture and measured JSON:

| Month | Printed degree in sign | Native degree, rounded to second | Residual from printed minute start |
| ---: | --- | --- | ---: |
| 5 | 15°35′ | 15°34′59″ | −0.650″ |
| 7 | 18°32′ | 18°31′55″ | −5.117″ |
| 8 | 15°00′ | 14°59′42″ | −17.712″ |
| 10 | 13°14′ | 13°15′02″ | +61.527″ |
| 11 | 28°52′ | 28°53′02″ | +61.689″ |

These are not included among the 96 verified planetary entries. The upload
provides degree-within-sign text, not a text table of monthly sign identities;
this regression does not claim independent validation of every diagram's sign
placement merely by checking the degree columns.

## Mudda chronology and coverage

All ten major-lord names and all ninety subperiod-lord names match in order.
The final Sun major period is now retained whole, ending in January 2028 as
shown by the full report. Previously, the native year-boundary clipping left
that final Sun only a short visible balance and omitted its later children.

Across the ninety printed subperiod starts, native minus printed-minute-start
residuals range from **+15.800 s to +84.440 s**. All fit the explicitly approximate
90 s regression budget, but **31/90 lie outside their printed minute interval**.
They are not described as rounding-equivalent or exact minute matches. No
person-specific time shift or fitted dasha-year constant is applied.

| Major period | Minimum child-start residual (s) | Maximum (s) |
| --- | ---: | ---: |
| 1: Sunce | +23.183 | +64.100 |
| 2: Mjesec | +20.750 | +66.050 |
| 3: Mars | +15.800 | +64.700 |
| 4: Rahu | +17.360 | +63.530 |
| 5: Jupiter | +24.260 | +62.180 |
| 6: Saturn | +23.300 | +78.380 |
| 7: Merkur | +24.800 | +77.450 |
| 8: Ketu | +38.150 | +84.440 |
| 9: Venera | +31.100 | +82.400 |
| 10: Sunce | +35.480 | +76.100 |

## Sahams: coverage and remaining formula differences

Of 37 source Sahams, twenty have native names after explicit transliteration
aliases (`Yasa→Yasha`, `Bhratru→Bhratri`, `Pitru→Pitri`, `Raja→Rajya`,
`Matru→Matri`). Eighteen agree within **4.162″**, and the regression deliberately
uses an approximate 10″ budget for those eighteen; most do not reproduce the
printed 1″ coordinate exactly. Yasha, Sastra and Artha are within 1″.

Two supported fields have substantive disagreements:

| Saham | PL9 | Native | Signed longitude residual |
| --- | --- | --- | ---: |
| Preeti | Libra 11°52′41″ | Libra 11°29′04″ | −0.393597° (−1416.948″) |
| Vyapara | Leo 19°04′41″ | Gemini 13°17′38″ | −65.784272° (−236823.379″) |

The native Vyapara value instead agrees with the source's **Satru / Enemy**
within about 1.38″. The PL9 Vyapara value equals its printed Karma value.
These observations indicate a formula/name-family difference; they are not
used to invent a per-case equality or silently substitute expected coordinates.

Seventeen source fields are absent from the native twenty-Saham implementation:
Mahatmya, Asha, Samartha, Gaurava, Jeeva, Kali, Mrityu, Paradara, Vanik,
Karyasiddhi, Santapa, Jadya, Satru, Jalapathana, Bandhana, Apamrityu and Prasava.
Absence is reported as unsupported, not zero or a failed numerical comparison.

## Limits of this evidence

The reports validate a single person's annual case. They do not establish
universal PL9 parity, complete Shadbala/SB ratios, outer-planet support or all
sixteen yoga predicates. The later monthly election fix resolves its two
disagreements; the two Saham formulas, five Lagna minute-bucket discrepancies and
remaining Mudda timing residuals are still documented. The raw observations and actual residuals
are retained so later fixes can be tested without replacing the external oracle.
