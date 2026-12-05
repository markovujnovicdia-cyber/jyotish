# Aspekt planeta prema sahami

## Jedna odabrana metoda

Primijenjena je metoda Tuke Jyotirvida koju Balabhadra u **Hāyanaratni
2.3**, izdanje/prijevod Martin Gansten, Brill 2020., tiskane str. **177–179**,
naziva najprikladnijom. Citirana je **Tājikamuktāvali 40–41**. Uključena je
izričito navedena Samarasiṃhina prilagodba dvaju sekstila.

Neka je `d = normalize(longituda_sahame − longituda_planeta)`,
`n = floor(d / 30)` i `x = d − 30n`. Snaga, u točkama od 0 do 60, jest:

| n | Snaga |
|---|---|
| 0, 6 | 60 − 2x |
| 2 | 40 − 4x/3 |
| 10 | 10 − x/3 |
| 3, 9 | 30 − x |
| 4, 8 | 45 − 3x/2 |
| ostali | 0 |

Ovo nije proizvoljno linearno opadanje prema orbisima. Autorov propis
po dijelovima naveden je izravno u tekstu. Smjer je bitan: sekstil s
ostatkom 60° ima 40 točaka, a onaj s ostatkom 300° ima 10.

Odvojeni prethodni odlomci istog poglavlja daju Nīlakaṇṭhinu kontinuiranu
interpolaciju i Balabhadrinu „laku” metodu. One nisu spojene s odabranom
metodom niti dodane kao izbor u aplikaciji. Primjer na str. 177,
Mjesec 5° Ovna prema Marsu 15° Djevice, daje 20 u prethodnom kontinuiranom
postupku. U odabranom Tukinu postupku nema aspekta po mjestu pa je 0.

## Odvojeni podaci

- **Aspekt znaka:** stvarna razlika znakova; konjunkcija, sekstil, kvadrat,
  trigon ili opozicija, prema 2.1, str. 161–165.
- **Geometrija:** najbliži egzaktni klasični kut i odstupanje u stupnjevima.
  Kut i kontakt znakova mogu se razlikovati oko granice znakova. Zbog toga
  postoje i `signOffset` i `withinSignOrb`; orbis najbližeg sekstila ne
  uključuje pogrešno aspekt znaka koji je kvadrat.
- **Orbis:** samo vlastiti orbis planeta: Sunce 15°, Mjesec 12°, Mars 8°,
  Merkur 7°, Jupiter 9°, Venera 7°, Saturn 9°, prema 3.1, str. 251 i 2.1,
  Saṃjñātantra 2.14, str. 167. Sahami nije dodijeljen vlastiti orbis.
- **Primjena/separacija:** derivacija udaljenosti od fiksne točke pomoću
  stvarne potpisane brzine planeta. Retrogradnost mijenja smjer; točno
  nulta brzina znači stacionarnost. Tolerancija1e−9° tehnička je
  tolerancija jednakosti, a ne astrološki orbis. Taj matematički podatak
  sam ne prenosi planetarne yoge na sahamu i ne povećava klasičnu snagu.
- **Desni/lijevi aspekt:** označeno je Balabhadrino tumačenje iz 2.2,
  str. 169–171. Nije dodan izmišljeni brojčani bonus. Ganstenova bilješka 15
  upozorava na razliku prema povijesnom značenju termina. Konjunkcija i
  opozicija ne dobivaju usmjerenost.

## Priroda i učinak

Hāyanaratna 1.5, str. 107, citira Vāmanu za prirodu planeta, uključujući
opadajući Mjesec i Merkur pridružen malefiku. Pridruženost Merkura u
ovom pregledu znači isti znak; ta je operacionalizacija zapisana u
referenci rezultata. Pri točnoj novoj/punoj fazi priroda Mjeseca ostaje
neodređena umjesto izmišljanja rubne konvencije.

Prema **Tājikasāri 61** i Vāmani, citiranima u 2.1, str. 167–169,
suprotna kombinacija prirode planeta i aspekta daje polovicu pripadajućeg
učinka. `effectFraction` zato iznosi 1 ili 1/2, a geometrijska `strength`
ostaje nepromijenjena. Malefik u prijateljskom aspektu time nije postao
benefik. Konjunkcija je zasebno ovisna o kontekstu: rasprava na str. 165
vezuje njezinu kvalitetu za dostojanstvo te ne dopušta automatsko
proglašenje povoljnosti.

Odnos prema vladaru sahame koristi Romakinu trostruku tablicu iz 2.4,
str. 181–183: prijateljstvo u 3/5/9/11, neprijateljstvo u 1/4/7/10,
neutralnost u 2/6/8/12. Sam vladar označen je zasebno.

Automatski testovi nalaze se u `SahamaAspectTests.swift`; provjeravaju
izvorne koeficijente, smjer, rub znakova, orbise, retrogradnost,
stacionarnost, prirodu/učinak i pohranu provenijencije.
