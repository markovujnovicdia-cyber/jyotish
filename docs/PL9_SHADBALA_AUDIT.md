# Audit of the supplied Shadbala report

`sb.pdf` is the **natal** Shadbala/Bhava Bala report for the previously identified
birth case, not the 2026–2027 Varshaphala strength report. Its printed arithmetic
is internally consistent within the precision of the displayed values. The
native app's existing seven natal Uchcha values also match at the printed
hundredth-virupa resolution. This source audit alone does not establish full
PL9 parity. A subsequent change implements six native Shadbala strengths and
replaces the standalone Uchcha display; its actual model and remaining
differences are recorded in [SHADBALA_NATIVE.md](SHADBALA_NATIVE.md).

## Source and chart identity

The independent transcription is
[PL9Shadbala.json](../Packages/JyotishCore/Tests/JyotishCoreTests/Fixtures/PL9Shadbala.json):
32 seven-planet rows (224 values), all seven whole-number Bhava rows across
twelve houses (84 values), sign labels, printed precision and metadata.
The original PDF SHA-256 is
`4b956aa870a51c37f84b94c079b2a135334ed70397792c3207edb8040979fcb9`.
The original printed labels are preserved, including “Ochcha Bala”.

The PDF says “Marko” but does not repeat a birth date/time. Identification uses
the previously confirmed 26 December 1976, 11:55 CET, Sisak 45°27′N / 16°22′E
(10:55 UTC), the matching seven natal Uchcha values and the Bhava sequence
starting **Pisces at 16°**. The annual chart instead starts Sagittarius at about
12°15′. The visible SB ratios from the prior natal screenshot also match this
sheet, for example Jupiter 1.36, Venus 1.19 and Saturn 1.13.

The user subsequently confirmed these Calculation preferences in this
conversation; they are separately recorded as user-confirmed metadata in the
fixture, rather than attributed to text in `sb.pdf`:

| Preference | Confirmed value |
| --- | --- |
| Mercury's nature for Paksha Bala | Malefic if with a malefic |
| Mercury nature in Drig Bala | Malefic if with a malefic |
| Jupiter and Mercury in Drig Bala | Full weight |

With these options, the separate diagnostic also reproduces all seven printed
Drig values, as detailed below. This is one natal reference case, not proof of
the general association rules for every chart.

Shadbala Uchcha is on a **0–60 virupa** scale. The earlier annual
Panchavargiya Uchcha row is on **0–20**: multiply it by three before comparing
units. In particular, natal Sun 20.42 and annual Panchavargiya Sun 6.81 are not
proof of different charts; the solar return retains the Sun's longitude.
Other planets distinguish the epochs: natal Mars 41.44 versus annual
Panchavargiya Mars 1.89 × 3 ≈ 5.67, for example.

## Totals, units and ranks

| Planet | Total virupas | Rupas | Minimum virupas | Required ratio | Relative rank |
| --- | ---: | ---: | ---: | ---: | ---: |
| Sun | 581.62 | 9.69 | 390 | 1.49 | 1 |
| Moon | 329.25 | 5.49 | 360 | 0.91 | 7 |
| Mars | 404.83 | 6.75 | 300 | 1.35 | 3 |
| Mercury | 519.92 | 8.67 | 420 | 1.24 | 4 |
| Jupiter | 529.67 | 8.83 | 390 | 1.36 | 2 |
| Venus | 392.16 | 6.54 | 330 | 1.19 | 5 |
| Saturn | 340.30 | 5.67 | 300 | 1.13 | 6 |

One rupa is 60 virupas. All seven printed rupa values agree with total/60;
all seven required ratios agree with total/minimum after hundredth-place
rounding. Despite the label “% of required”, **1.49 is a multiplier of the
minimum (about 149%), not 1.49%**. Moon is the only printed ratio below one.
This is a mathematical reading of the table, not an astrological prediction.

Relative rank sorts those required ratios, not raw totals. Thus Mars is third
and Mercury fourth even though Mercury's raw total is larger. The fixture also
retains all five component-specific required-ratio rows. Their separate
normalization denominators are not printed, so they are not independently
rederived by these source-algebra tests.

## Printed arithmetic checks

| Check | Largest observed difference | Precision treatment |
| --- | ---: | --- |
| Five Sthana components → Sthana | 0.00 virupas | Five independently printed hundredths plus printed aggregate permit 0.030. |
| Nine Kaala components → Kaala | 0.01 virupas | Nine independently printed hundredths plus aggregate permit 0.050. |
| Six main strengths → total | 0.01 virupas | Six independently printed hundredths plus aggregate permit 0.035. |
| Total → rupas | Correct displayed hundredths | Includes total's ±0.005 uncertainty divided by 60. |
| Total/minimum → required ratio | Correct displayed hundredths | Minimum is printed as an integer requirement; numerator/ratio rounding is propagated. |
| Ishta + Kashta | Exactly 60.00 for every planet | This verifies the complement, not their still-unconfirmed derivation. |

For Bhava Bala, each “From Lord” entry matches the corresponding planet's
printed total truncated to a whole virupa: Jupiter 529.67 is shown as 529,
for example. Directly adding the five displayed whole-number rows produces
aggregate differences of `[0, 0, −1, 0, 0, +1, +2, +1, +1, +1, +1, 0]`
for houses I–XII. House VII is 557 from the displayed terms versus printed 559.
The table demonstrably does not preserve every hidden decimal. The regression
therefore uses a conservative bound of one lost unit per displayed term and
aggregate (six units maximum); the actual maximum is two. It does not invent
hidden decimals or claim exact whole-number sums.

## Existing native Uchcha comparison

The fixed native PL9 profile was used with the confirmed natal input. These
are actual native `PlanetaryStrength` values, not values read back from the PDF:

| Planet | PL9 Uchcha | Native Uchcha | Native minus PL9 |
| --- | ---: | ---: | ---: |
| Sun | 20.42 | 20.424703 | +0.004703 |
| Moon | 35.69 | 35.690812 | +0.000812 |
| Mars | 41.44 | 41.436109 | −0.003891 |
| Mercury | 25.16 | 25.162468 | +0.002468 |
| Jupiter | 37.77 | 37.772755 | +0.002755 |
| Venus | 39.72 | 39.723265 | +0.003265 |
| Saturn | 30.86 | 30.864474 | +0.004474 |

Every value is inside the strict **0.005 virupa** half-unit rounding interval.
No full-Shadbala total, SB ratio or rank is synthesized from Uchcha alone.

## Separate exploratory diagnostics

Read-only diagnostic calculations outside the native engine reproduced the
seven Sapta-vargaja values using standard D1/D2/D3/D7/D9/D12/D30 and compound
relationships; the seven Ojhayugma, Kendradi and Drekkana awards; Dig using
ascendant/MC cardinal geometry; and the seven Ayana values using tropical ecliptic
longitudes. For Ayana, actual planetary latitude/equatorial
declination produced different results; the matching diagnostic uses the sine
of tropical ecliptic longitude, with no Sun doubling. These diagnostics are
**not additional native test coverage in this original audit**. The later
native implementation has its own component and integration tests.

The sheet's Naisargika constants match percentages rounded to one decimal
before multiplying by 60 (`100, 85.7, 28.6, 42.9, 57.1, 71.4, 14.3` percent),
not exact multiples of 60/7 at the printed precision. The printed Sun Chesta
equals its Ayana and Moon Chesta equals its Paksha. Those equalities alone do
not identify a complete general algorithm. At this initial audit stage,
standard Chesta variants did not reproduce the supplied values reliably,
and Nata-Unnata was unresolved. The subsequent compatibility implementation
resolves both for this reference, as recorded in `SHADBALA_NATIVE.md`.
In particular, Ishta cannot simply be asserted to equal
`sqrt(printed Uchcha × printed Chesta)`: for Sun that gives about 1.50, whereas
the report prints 11.01. No formula is changed to force this case to match.

### Drig after the confirmed settings

The read-only diagnostic uses directed Parashari aspect strength, including
Mars/Jupiter/Saturn special intervals. Jupiter and Mercury each contribute
at full weight, while the other planets contribute at quarter weight. In this
chart Mercury shares Sagittarius with Sun and Mars and is treated as malefic;
the waxing Moon is treated as benefic. Benefic contributions add and malefic
contributions subtract. No planet-specific fitted offset is applied.

| Planet | PL9 Drig | Diagnostic Drig | Diagnostic minus PL9 |
| --- | ---: | ---: | ---: |
| Sun | 49.75 | 49.747885 | −0.002115 |
| Moon | −34.08 | −34.083254 | −0.003254 |
| Mars | 44.14 | 44.144271 | +0.004271 |
| Mercury | 55.35 | 55.346084 | −0.003916 |
| Jupiter | −30.18 | −30.178322 | +0.001678 |
| Venus | 12.75 | 12.750870 | +0.000870 |
| Saturn | −14.48 | −14.475935 | +0.004065 |

All seven round to the source's hundredths; the maximum unrounded residual is
0.004272 virupa. Earlier diagnostic variants missed special-aspect intervals
and/or applied the wrong weighting. This resolves this Drig reference check,
and provided the basis for the later native Drig implementation. The follow-up
compatibility specification also establishes the day and motion rules needed
for the native six-component total. Ishta/Kashta are outside the current UI.

## Reproduce the bounded checks

From the repository root:

```sh
bash scripts/test-core.sh --filter ShadbalaUploadedReportTests
```

The six methods check source arithmetic, units, ratios, rank order, complement
consistency, Bhava display relationships and the existing seven native Uchcha
values. They do not assert implementation of the rest of Shadbala. Other
regression suites and Apple-platform builds are separate checks.
