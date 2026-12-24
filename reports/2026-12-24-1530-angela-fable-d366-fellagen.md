# D366: fellägen på 1.1-skärmarna (Angela Fable, moln)

Gren `fable/next-d366` från `next` fd72d854 (med origin/next inmergad). Deangelos D366. Ljudlogiken orörd. Allt i `SayViews.swift` och bildscenerna; kärnan är Angela Schrutes (rad i hennes kö).

## Genomgång: skärm × läge (före → nu)

Inga felkoder eller tekniska ord syns på någon av skärmarna (HTTP-koder och systemfel går bara till loggen) — **verified in code**.

| Skärm | Läge | Före | Nu |
|---|---|---|---|
| Säg | Inget nät vid Spela | "Ljudet kunde inte hämtas. Kolla nätet." + Försök igen | oförändrat (`repSayNoNet`) |
| Säg | Servern långsam / ger upp | "Det tar längre tid än vanligt." → "Ljudet kunde inte hämtas." + Försök igen | oförändrat (`repSayWaiting`, `repSaySlow`) |
| Säg | Servern säger nej (inte krediter) | rad utan knapp | **+ Försök igen** (`repSayServerNo`) |
| Säg | Krediterna räcker inte | "120 krediter · du har 88 · Fyll på" | oförändrat (`repSayCreditsShort`) |
| Säg | Månadens frågor slut | rad utan knapp | **+ Fyll på** när butiken finns |
| Säg | Tom text | Spela syns inte; startraderna står där | oförändrat, inget felläge (`repSayStart`) |
| Säg | För lång text | klipptes vid 40 000 tecken utan ett ord | **"Texten var för lång. EarMind tar med de första 40 000 tecknen."** (`repSayCut`) |
| Säg / Dela | Länk utan nät | rad utan knapp | **+ Försök igen** (samma läsning igen) (`repSayLinkOffline`) |
| Säg / Dela | Fil eller PDF utan text, fil som inte öppnas | rad utan knapp | **+ Fota sidorna** (`repSayNoText`) |
| Säg | Kameran nekad | rad utan knapp | **+ Öppna Inställningar** (`repSayCamera`) |
| Säg / Dela | Sidan gick inte att läsa, serverns nej | "… Kopiera texten och klistra in den i stället." | oförändrat: Klistra in står direkt under raden |
| Spelaren | Nätet borta mitt i | "Ingen internetanslutning. Resten av texten kommer när du är uppkopplad." | oförändrat; fortsätter av sig själv (`repTextOffline`, ny scen) |
| Spelaren | Ljudet gick inte att göra | "… Tryck på spela för att försöka igen." | oförändrat; scen väntar på Schrutes DEBUG-väg |
| Spelaren | **AirPods kopplas ifrån** | bara "Pausad" | **väntar på kärnan** (Schrute, se nedan) |
| Dela | **Delningen kan inte läsas** | inget alls (bara logg) | **väntar på kärnan** (Schrute) |
| Vändkort | Tom kortlek | "Inga frågor än …" + Klar | oförändrat; nät, krediter, server och AirPods gäller inte (lokalt, inget ljud) |

Knapparna under en misslyckad läsning har id `say.material.photo`, `say.material.retry`, `say.material.settings`.

## Teknik

- `SayMaterialStep` (photo / retry / settings) och `materialStepButton` i stil med Fyll på (fotnot, halvfet, 44 punkter).
- `reading(_:)` tar en `@escaping` läsning; utan nät sparas den i `retryReading`, så Försök igen kör samma läsning igen.
- Efter serverns nej: `canRetry` om nejet inte gäller krediter, månadens frågor eller påminnelser; `refusedUsedUp` ger Fyll på.
- `add(_:)` säger till när texten klipps (`SayText.cutLine`, hårt mellanslag i "40 000").
- Två nya strängar med engelska: "Fota sidorna", raden om för lång text.

## Testresultat

- iOS build 51601728305 (före merge och hårt mellanslag): **grön** — **verified in CI**. Efter merge: 51610470921, se STATUS.
- Bilder iPhone 17 Pro, sv/en, ljust/mörkt, sju scener (run 51607083300, 2f0245bf, gren `fable/screens-d366-3`): varje rad har sin knapp under sig, inget klipps; enda felet var att "40 000" bröts över två rader, rättat med hårt mellanslag — **verified in picture, simulator**.
- Inte på telefon. Klistra in ser grå ut i bilderna eftersom simulatorns urklipp är tomt (systemets kontroll).

## Kvar (kärna, Angela Schrute — hon har tagit det)

1. Orsak för pausen när AirPods försvinner (läsningens och provets spelare), nollställd vid Fortsätt. Sedan skriver jag "Dina AirPods kopplades ifrån." + Fortsätt.
2. `shareFailed` på modellen när en delning inte kan läsas. Sedan visar jag raden på Säg-kortet med Klistra in.
3. DEBUG-vägar för bildscenerna (även `soundCouldNotBeMade`).

## Farhågor

Inga.

## Nästa session

- När Schrutes kärna är i `next`: AirPods-raden och delningsraden i vyerna, scener, bilder.
- Kelly: granska orden. Toby: de nya knapparnas id.
