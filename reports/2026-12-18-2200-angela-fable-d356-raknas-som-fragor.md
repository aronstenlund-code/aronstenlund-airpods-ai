# D356: "Räknas som N frågor." borta ur Säg i AirPods (Angela Fable (moln), 2026-12-18 22:00)

## Kort
Raden under fältet i Säg i AirPods räknade i frågor när kvoten inte var i krediter, även innan kvoten var hämtad. Nu
står ingen kostnadsrad innan kvoten är hämtad; sedan bara krediterna ("120 krediter", "Kostar …", "Ingår" som förut).

## Resultat
| Kontroll | Utfall |
|---|---|
| iOS build 50383235945 (`fable/next-d356`, enhetsbygge utan varningar, LumenTests) | grön *(verifierat i CI; andra försöket, det första fick ingen runner)* |
| I bild | inte sedd (raden försvinner bara; inget nytt att se) |
| På telefon | inte provat |

## 1. Ändrat
- `Lumen/Features/Repetition/SayViews.swift`: grenen "A server that still counts questions" i raden under fältet är
  borta, liksom `SayText.costLine(counts:left:readingAloudOff:)` och `counts`. `tooMany` räknar bara krediter; innan
  servern har svarat är inget för mycket (servern svarar ändå vid Spela).
- `LumenTests/A115SayInAirPodsTests.swift`: testet av raden i frågor är borttaget.
- l10n: tre strängar borta ur `compiler.json` och katalogen. check.py: 0 fel.

## 2. Till Toby
`AppTests/E2E/Screens/SayFlowTests.swift` rad 222 söker "Räknas som 1 fråga*" eller "Kostar *"; bara "Kostar *" (eller
"N krediter") finns nu. Rad 8 (kommentaren) och 1469 (`hasPrefix("Räknas som")`) likaså. Innan kvoten är hämtad står
ingen rad alls. Rad i hans kö.

## 3. Kvar i koden i frågor
`CreditText.usedUp/usedUpShort(credits: false)`, `DrillQuota.line` och `RepetitionModel.quotaUsedUpLine` (kärnan,
Angela Schrute) och texter i HelpChatView/ChatGPTImportView. Ingen av mina vyer visar dem längre.

## 4. Farhågor
Inga.

## 5. Nästa session
Kön är tom efter denna rad.
