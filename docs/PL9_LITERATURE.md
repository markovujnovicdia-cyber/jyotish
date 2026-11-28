# Literature and evidence behind the PL9 comparison

The user asked which literature Parashara's Light uses and whether it explains
the Shadbala differences. An official PL9 bibliography or manual identifying
its numerical Chesta model has **not** been verified. The vendor sites were
not reachable through this environment's network policy; the earlier installer
attachment could not be resolved again. A menu of classical references does
not by itself identify the formulas and constants used in the calculation.

## A primary printed mathematical reference

Bangalore Venkata Raman's **Graha and Bhava Balas**, 13th edition (1992), sixth
reprint (1996), describes Chesta in sections 87–107, pages 68–79, with tables
IV–IX on pages 112–117. The scanned title is in that order even though the
[public scan's filename reverses it](https://github.com/VedAstro/VedAstro/blob/4d14da8ae07560d5a4d8ba95ea6f5f5cf997e298/Others/NotCode/Books/Bhava%20And%20Graha%20Balas.pdf).
Its preface attributes the general scheme to Sripathi and its mean-motion
tables to Kedarnath Dutt's *The Book of Fate*.

This is evidence for the printed method, **not evidence that PL9 uses this
edition or its tables**. Independently implementing those tables did not
reproduce the five non-luminary Chesta values in the supplied `sb.pdf`:

| Planet | PL9 | Printed mean-motion method |
| --- | ---: | ---: |
| Mars | 5.22 | 2.555574 |
| Mercury | 55.91 | 46.897090 |
| Jupiter | 50.41 | 46.415123 |
| Venus | 46.02 | 33.327155 |
| Saturn | 48.71 | 47.984583 |

No fixed per-person corrections were added to these results. The mismatch
means the book alone is insufficient to reproduce this PL9 report.

## A separate, non-vendor compatibility specification

[Ganaka](https://github.com/rhuan28/ganaka/tree/08589fa0c0b2b75bb4c99303016f1c651f610035)
is an independent, unaffiliated project. Its README reports comparisons with
135 generated PL9 printout cases; that is the author's claim, not a validation
count for this repository. Its
[Shadbala specification](https://github.com/rhuan28/ganaka/blob/08589fa0c0b2b75bb4c99303016f1c651f610035/docs/spec/strengths/shadbala.md)
documents numerical compatibility rules read from PL9 and checked against
those reports. It is a technical comparison source, not PL9's bibliography.

The numerical rules explain why previous general formulas differed:

- The Shadbala day uses Lagna/Sun crossings rather than ordinary physical
  sunrise and sunset. Nata, day thirds and civil-cycle lords follow that day.
- Chesta uses approximate dated motion cycles, sampled stations and directed
  angular arcs, rather than the printed 1900 mean-longitude midpoint method.
- The Delta-T comparison identifies the complete Swiss Ephemeris 2.00.00 table,
  interpolation and forecast, not just a similar modern future formula. Its
  2019 endpoint is 70.00 seconds. Separate Lagna/Sripati formulas use UT-based
  geometry. The app now selects these through `.parasharaLight2000`.
- The Saham formula table specifies operands, night reversals and strict arc
  containment. Only the existing twenty app Sahams were corrected; the
  additional seventeen listed by the source were not added.

The compatibility rules are implemented independently in Swift from their
mathematical description. Their output is then checked against the user's
own `sb.pdf`, which is independent of that project. For example, the five
non-luminary Chesta values reproduce the printed hundredths. Source attribution
does not turn a one-case match into proof of every PL9 option.

The final native model, its independently verified residuals, supported range
and UI behavior are recorded in [SHADBALA_NATIVE.md](SHADBALA_NATIVE.md).
The original PDF transcription and user-confirmed Mercury/weight settings
remain in [PL9_SHADBALA_AUDIT.md](PL9_SHADBALA_AUDIT.md).

The latest [twenty-Saham correction](SAHAMS_EXISTING_CORRECTION.md) compares
every existing field with the user's independent `sa.pdf` within 1″. It also
distinguishes the seventeen formulas whose angular inputs are printed from
the three requiring unprinted Sripati middles. These measured checks and the
203-test Debug/Release baseline at that correction is this repository's evidence, separate
from the third-party project's broader claims.

## Nakta and Yamaya

The actual Raman *Varshaphal or the Hindu Progressed Horoscope* scan has now
been read, including sections 66–67 on printed pages 49–51 (PDF pages 61–63).
Its positive Yamaya example includes the Moon ahead of helper Jupiter, so a
strict both-legs-applying interpretation does not reproduce the author's own
illustration. This is a verified primary source for Raman's exposition; no
vendor statement establishes it as PL9's numerical specification.

The [literature findings](NAKATA_YAMAYA_LITERATURA.md) record the examples,
page mapping, scan hash, internal numerical caveats and remaining questions.
No unresolved transfer rule was promoted into the application on that basis.

The subsequent [classical-source verification](TAJIKA_KLASICNI_IZVORI.md)
reads Nīlakaṇṭha's Tājika-nīlakaṇṭhī and Balabhadra's Hāyanaratna directly.
All sixteen names and core definitions are attested. The documented
differences in motion, orbs, strength and disputed examples prevent treating
that attestation as proof of the PL9 implementation. The user selected strict
PL9 parity; the runtime calculation model remains unchanged.
