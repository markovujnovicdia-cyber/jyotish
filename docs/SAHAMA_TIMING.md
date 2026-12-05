# Vremenski postupci sahama

## Primarni izvor

Balabhadra, *Hāyanaratna*, kritičko izdanje i prijevod Martina Ganstena
(Brill, 2020.), §4.7, tiskane str. 418–419. Odjeljak citira
*Tājikamuktāvali* 35, Romaku i Yādavinu *Tājikayogasudhānidhi* 11.34.
Riječ je o stvarno pročitanom tekstu knjige; bibliografska kopija i hash
nalaze se u [provjeri klasičnih izvora](TAJIKA_KLASICNI_IZVORI.md).

## Kisima: jedan postupak u aplikaciji

Usmjereni luk je normalizirana razlika **sahama − njezin vladar**, a ne
najkraća kutna udaljenost. Za svaki prijeđeni dio znaka primjenjuje se
njegovo vrijeme izlaženja na zadanoj geografskoj širini. Ako je dio znaka
dug `d` stupnjeva, a vrijeme njegova izlaženja `P` pala, doprinos je
`d × P / 300`. Doprinosi svih prijeđenih dijelova zbrajaju se.

Ganstenova bilješka 90 razlaže pretvorbu: 10 pala predstavlja jedan
stupanj ascenzije. Pala se ovdje **ne pretvara u 24 sekunde građanskog
vremena**. Dobiveni stupnjevi ascenzije izjednačuju se s danima godine.
Bilješka razlikuje približno izjednačenje s građanskim danima od preciznog
izjednačenja sa solarnim danima, pri čemu je solarni dan Sunčev pomak 1°.

Aplikacijski postupak koristi potonju definiciju: od početka godišnje
karte numerički traži vrijeme kada Sunce prijeđe toliko stupnjeva.
Odvojena javna pomoćna funkcija `civilKisima` ostaje istraživački alat;
nije izbornik niti drugi način rada aplikacije.

Vremena izlaženja izračunavaju se suvremenom astronomskom geometrijom
`OA = RA − asin(tan(latitude) × tan(declination))`, s eksplicitno
navedenom srednjom obliquity IAU 1980. Stvarni tropsko-sideralni pomak
uzima se iz istog efemeridskog sustava kao karta. Unutar svakog znaka
primjenjuje se linearna interpolacija vremena izlaženja, što odgovara
aproksimativnom postupku opisanom u bilješci 90. To nije tvrdnja da su
preuzete izvorne stare tablice ili da je postupak identičan PL9.

Na širinama gdje potpuna tablica znakova ne izlazi rezultat Kisime nije
dostupan. Ne nadomješta se nulom ili proizvoljnim vremenom. Nepostojanje
tog datuma ne onemogućuje Yādavinu zasebnu solarnu metodu.

## Yādavina metoda

Usmjerena razlika sahame i vladara dodaje se Sunčevoj longitudi godišnje
karte. Određuje se **znak** dobivenog položaja i traži sljedeći Sunčev
ulazak u taj znak, uključujući početni trenutak ako je već egzaktan ulazak.
Ne traži se prijelaz preko izračunatog stupnja unutar znaka. Ako je riječ
o znaku u kojem Sunce već jest nakon njegova početka, sljedeći je ulazak
tek nakon obilaska zodijaka; datum nije proizvoljno vraćen na početak karte.

## Razdoblja i polovice godine

Tekst spominje razdoblja odgovarajućih planeta kao drugi način vremenskog
smještanja. Povezivanje s postojećom Mudda vremenskom crtom aplikacije
označeno je kao dokumentirana dopunska veza; iz tog retka nije izvedeno
da tekst nalaže baš tu Mudda konvenciju.

Pomoćna funkcija `annualHalves` dijeli zadani godišnji vremenski interval
na dva jednaka protekla trajanja. Ona sama ne dodjeljuje povoljan ili
nepovoljan rezultat. Takvu oznaku smije pridružiti samo zasebno citirano
pravilo manifestacije; datum sredine intervala je izričit računalni izbor,
a ne tvrdnja o novom izvornom astronomskom pravilu.

## Odjeljak 4.4 i granice potvrde

§4.4, str. 389 i bilješka 37, opisuje pojednostavljene miješane ascenzije
i izvorni tekst donosi probleme u iskazu dijeljenja/množenja. Ovaj odlomak
nije tiho pretvoren u novu korekciju zodijačke longitude svake sahame.
Ta metoda ostaje izvan potvrđenog izračuna dok se njezina konkretna
interpretacija ne potkrijepi računskim primjerom.

## Dopunski tranziti

`SahamaTransitEngine` računa geometrijske prijelaze preko nepomičnih
natalnih, godišnjih i mjesečnih sahama te položaja njihovih vladara.
Sekstil, kvadrat i trigon obuhvaćaju oba usmjerena kraka. Čuva stvarnu
brzinu, direktno/retrogradno/stacionarno gibanje, nakshatru, padu i ostatak
od egzaktnosti. UTC datum može se prikazati u odabranoj lokalnoj zoni.
Rahu/Ketu uključuju se zasebnom opcijom i nasljeđuju efemeridsku konvenciju.

Uzorci u koracima od šest sati i dodatno traženje stacionarnih točaka
dijele gibanje na monotone dijelove; unutar svakog dijela korijeni se
traže bisekcijom. Time se zadržavaju višestruki retrogradni prijelazi i
dodiri pri stanici. Razdoblje pretrage je poluotvoreno `[početak, kraj)`;
zajednički rub uzoraka ne daje dva jednaka događaja. Stalno nepomičan
planet na točki nema jedinstven datum tranzita i ne stvara niz lažnih događaja.

Tranziti **ne doprinose** klasičnoj snazi ili procjeni manifestacije.
Oni su dodatna geometrijska metoda, bez tvrdnje da datum jamči događaj.
