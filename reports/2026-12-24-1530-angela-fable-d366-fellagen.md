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

## Tillägg 2026-12-24 19:40: kärnan, Kelly §25, i `next`

- **AirPods försvann (Schrutes `pausedForLostOutput`):** läsningens spelare säger "Ljudet till dina AirPods försvann. Tryck på spela när de är tillbaka." (Spela står under raden). Provets spelare säger "Ljudet till dina AirPods försvann." i stället för "Pausad", med "Tryck på AirPods för att fortsätta" under. Båda läses upp av VoiceOver när de kommer. Orden: Schrute påpekade att samma signal kan komma när en AirPod tas ur, så raden säger vad eleven hör, inte "kopplades ifrån" (**untested assumption** att iOS ger signalen så). Kelly bestämmer orden.
- **Delningen gick inte att läsa (`model.shareFailed`):** Säg-kortet visar "Det du delade gick inte att läsa. Dela det igen, eller klistra in texten." en gång; Klistra in står direkt under.
- **Kelly §25:** hårt mellanslag i "40 000 tecknen" / "40,000 characters"; felraden är `.footnote` i `SayText.dim` (A148-testet kräver ≥ 4,5:1 ljust och mörkt); varje ny felrad på Säg-kortet läses upp (`onChange(of: materialNote)`), liksom läsningens "väntar på nätet"-rad och AirPods-raden.
- **Nya scener:** `repSayShareFailed`, `repTextLostOutput`, `repTextNoSound`, `repPausedLostOutput`.
- **Två byggfel på vägen, mina:** ett gammalt `refill:`-argument i scenen `repSayServerNo` (bygge 51613353016), och Säg-kortets modifierarkedja som kompilatorn inte hann typkolla (51623906480). Rättat: ark, väljare och felraderna ligger i `withSheets(_:)` och `noticingMaterial(_:)`; samma beteende.
- Mellan 15:30 och 18:20 UTC fick inga macOS-jobb i repot någon runner (avbrutna efter ~15 min i kön), inte koden.

## Tillägg 2026-12-24 20:10: Kellys ord (§25b), i `next` 74ea2d2a

- Läsningen en: "Audio to your AirPods stopped. Tap play when they're back." (sv oförändrad). Provets huvudrad en: "Audio to your AirPods stopped."
- Provets undertext när AirPods försvann: "Sätt tillbaka dem och tryck en gång för att fortsätta." / "Put them back in and press once to continue." (annars som förut "Tryck på AirPods för att fortsätta"), även i den kompakta raden.
- "Ljudet kunde inte göras. Tryck på spela för att försöka igen." / "The audio couldn't be made. Tap play to try again."; kortraden "Ljudet kunde inte göras". `Ke111PlayerTests` följer med.
- Kvar i kärnan (Schrute): `PhoneLine.line` i örat säger "Ljudet gick inte att göra. Öppna EarMind." — rad i hennes kö.
- iOS build 51652329194 grön (**verified in CI**); bilder 17 Pro sv/en, `fable/screens-d366-k-1` (run 51652446416) — **verified in picture, simulator**.

## Testresultat

- iOS build 51601728305 (före merge och hårt mellanslag): **grön** — **verified in CI**.
- iOS build 51644183650 på acf981a0 (allt, med Schrutes kärna): **grön** — **verified in CI**. Landad i `next` (acf981a0).
- Bilder 17 Pro sv/en ljust/mörkt, de nya scenerna + repSayCut (run 51646707753, gren `fable/screens-d366-new-8`): raderna läsbara, inget klipps — **verified in picture, simulator**.
- Bilder iPhone SE vid största text (accessibility-extra-extra-extra-large), sv/en, repSayNoNet, repSayCut, repSayNoText, repTextLostOutput (run 51649194471, gren `fable/screens-d366-ax-3`): felraden och knappen syns, "40 000" hålls ihop, inget klipps i sidled — **verified in picture, simulator**.
- Bilder iPhone 17 Pro, sv/en, ljust/mörkt, sju scener (run 51607083300, 2f0245bf, gren `fable/screens-d366-3`): varje rad har sin knapp under sig, inget klipps; enda felet var att "40 000" bröts över två rader, rättat med hårt mellanslag — **verified in picture, simulator**.
- Inte på telefon. Klistra in ser grå ut i bilderna eftersom simulatorns urklipp är tomt (systemets kontroll).

## Kärnan (Angela Schrute) — klar och använd

1. Orsak för pausen när AirPods försvinner (läsningens och provets spelare), nollställd vid Fortsätt. Sedan skriver jag "Dina AirPods kopplades ifrån." + Fortsätt.
2. `shareFailed` på modellen när en delning inte kan läsas. Sedan visar jag raden på Säg-kortet med Klistra in.
3. DEBUG-vägar för bildscenerna (även `soundCouldNotBeMade`).

## Farhågor

Inga.

## Nästa session

- Kelly: orden "Ljudet till dina AirPods försvann." (sv/en) och bilderna `fable/screens-d366-new-8` / `-ax-3`.
- Toby: id `say.material.photo`, `say.material.retry`, `say.material.settings`; Försök igen efter serverns nej; AirPods-pausen i båda spelarna (debug `stagePausedForLostOutput()`).
- På telefon: ta ur en AirPod och stäng locket mitt i en uppläsning, se raden.
