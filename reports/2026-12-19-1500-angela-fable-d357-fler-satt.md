# Angela Fable: D357, en rad "Fler sätt" under tomt fält (Kelly §19 punkt 1)

**Gren:** `fable/next-fler-satt` från `next` (31cd463). **Landat i `next`:** ja, efter grön iOS build 50485097043.
**Effort:** medium. Inga nya funktioner (D313), ljudlogiken orörd (D335).

## Vad som är gjort
- Med tomt fält står kapslarna Klistra in, Fota och Skriv åt mig, och under dem **en** rad: **"Fler sätt"** / "More ways"
  med underraden **"Fil, länk, inspelning eller video."** / "File, link, recording or video." (symbolen `ellipsis` i den
  blå rutan, systemets två små pilar till höger). Raderna Spela in, Bifoga en video och Fil eller länk är borta.
- Ett tryck öppnar systemets meny: **Lägg till fil, Klistra in länk, Välj bilder, Spela in, Bifoga en video**, i den
  ordningen. Spela in och Bifoga en video öppnar samma kort som förut (`choice = .record/.video`); fil, länk och bilder
  går genom samma `pickMaterial` som förut. Flödena är orörda.
- Utan klipp (ingen `band`, A174) har menyn bara fil, länk och bilder, och underraden är den gamla "Pdf, Word, bilder eller
  en webbsida." så att raden inte lovar inspelning och video.
- Strängen "Fil eller länk" är borta ur katalogen. `SayRowStyle` (bara för raderna) är borttagen.

## Teknik
- `SayFieldViews.swift` `SayChoiceRows`: en `Menu` med en rad i stället för tre rader. Raden behåller identifieraren
  `say.choice.material`; menyns Spela in/Bifoga en video har `say.choice.record` / `say.choice.video`.
- `SayStart.swift` (min): `SayStartText.moreWays`, `moreWaysLine(clips:)`; `fileOrLink` borttagen.
- `SayViews.swift`: kortets form räknar en rad (`rows`).

## Tester
- Nytt: `D357MoreWaysTests` (i `LumenTests/K19ReviewTwoTests.swift`): orden sv/en, underraden med och utan klipp, att
  menyn får Spela in och Bifoga en video.
- Ändrat: `D340ShareViewTests` (strängen "Fil eller länk" borta).
- iOS build 50485097043: grön, enhetsbygge och LumenTests. *(verifierat i CI)*

## Bilder
- `fable/screens-d357-17pro` (iPhone 17 Pro, ljust/mörkt, sv/en): `repHome`, `repHomeNew`, `repHomeSaid`, `repSayText`,
  `repSayOnCard`. Raden "Fler sätt" under kapslarna, mer luft till Senaste. *(verifierat i bild, simulator)*
- `fable/screens-d357-se` (iPhone SE, samma scener): kapslarna på två rader, raden "Fler sätt" på en rad, Starta prov i bild. *(verifierat i bild, simulator)*
- `fable/screens-d357-ax` (17 Pro, största text, `repHome` och `repHomeSaid`): underraden bryts på två–tre rader, raden växer inte förbi AX2, Senaste står under. *(verifierat i bild, simulator)*
- Menyn öppen syns inte i bilderna (scenerna kan inte öppna en systemmeny). *(untested assumption: att menyn visar de fem
  raderna i rätt ordning; koden är läst, inte sedd)*

## Kända begränsningar och risker
- Tobys E2E-tester som trycker på raderna Spela in (`say.choice.record`) eller Bifoga en video med tomt fält måste nu
  först öppna "Fler sätt" (`say.choice.material`). Fil/länk/bilder gick redan genom samma meny. *(untested assumption)*
- Inte provat på telefon.

## Farhågor
- Inga.

## Nästa session
- Kelly granskar bilderna. Toby uppdaterar testerna (rad i hans kö).
