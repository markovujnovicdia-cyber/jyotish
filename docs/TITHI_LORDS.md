# Vladar tithija i konvencija hore

`TithiLord.planet(number:)` vraća planetarnog vladara tithija, odvojeno od
njegova božanstva i od tradicionalne skupine Nanda/Bhadra/Jaya/Rikta/Purna.

Izvor tablice je P. V. R. Narasimha Rao, **Vedic Astrology: An Integrated
Approach**, odjeljak 1.3.8.1, **Table 3: Names of Tithis**, tiskana str. 12,
PDF str. 24. Pregledan je PDF, ne samo prepisani programski niz.

| Shukla | Krishna | Planetarni vladar |
|---|---|---|
| 1 | 16 | Sunce |
| 2 | 17 | Mjesec |
| 3 | 18 | Mars |
| 4 | 19 | Merkur |
| 5 | 20 | Jupiter |
| 6 | 21 | Venera |
| 7 | 22 | Saturn |
| 8 | 23 | Rahu |
| 9 | 24 | Sunce |
| 10 | 25 | Mjesec |
| 11 | 26 | Mars |
| 12 | 27 | Merkur |
| 13 | 28 | Jupiter |
| 14 | 29 | Venera |
| 15, Purnima | — | Saturn |
| — | 30, Amavasya | Rahu |

Slijed se ponovno računa na početku tamne polovice. Purnima i Amavasya
imaju različite vladare. Ketu ne sudjeluje u ovoj tablici.

Pregledana slobodno podijeljena knjiga ima autorov predgovor od 18. ožujka
2010. i oznaku prvog izdanja 2000. Preuzeta je iz
[zrcalne arhive izvornog PDF-a](https://github.com/ashoksainiengineer/btr-literature/blob/main/source-extracts/vedic_astro_pvr.pdf).
SHA-256 pregledanog PDF-a:
`1cafa828f34764ed5e85816882df2e8f0bc014c5c57ccdb27169416e117fd4db`.

## Hora

Ista knjiga u 1.3.11 opisuje hore kao 24 dijela razdoblja od izlaska Sunca
do sljedećeg izlaska. Prva pripada vladaru dana; slijedi planetarni red
Saturn, Jupiter, Mars, Sunce, Venera, Merkur, Mjesec, uz cikličko ponavljanje.

Neovisna tehnička rekonstrukcija PL9 u Ganaki izričito računa jednake
šezdesetminutne hore: `floor(24 × (JD − izlazak)) + 1`
(`packages/core/src/panchanga/astronomy.ts`, retci 118–120). Njezin
`panchanga/sunrise.ts` opisuje izlazak kao Lagna/Sunce presjek uz srednju
brzinu Sunca 0.985653°/dan i završnu korekciju. To se razlikuje od zasebnog
Shadbala postupka sa Sunčevim pomakom 1°/dan i od fizičkog Swiss izlaska.
Opis rekonstrukcije nije proizvođačev izvorni kod niti sam po sebi dokaz
podudaranja svakog novog izračuna s PL9.

Ovi izvori određuju značenje i izbor konvencije; ne mijenjaju postojeće
izračune SB, godišnjih i mjesečnih povrataka ili sahama.
