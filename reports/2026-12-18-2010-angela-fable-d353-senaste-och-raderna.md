# D353: ospelad text i Senaste, raden om servern och integritetsraden om delning (Angela Fable (moln), 2026-12-18 20:10)

## Kort
Kellys `docs/design/dela-till-earmind.md` §5 och §7, på Angela Schrutes kärna (D355, `keepUnplayed`/`unplayedTexts`/
`forgetUnplayed`, `AIDisclosureText.sharedToEarMind`):
- **(c) Ospelad text i Senaste:** en skriven text som aldrig spelats och som en delning (eller en annan ospelad text)
  tar platsen för ligger kvar under Senaste, först, med en 6 pt prick i accentfärg. Raden under fältet säger då "Din förra
  text ligger i Senaste · Ångra". Tryck lägger tillbaka texten i fältet; håll in → Ta bort.
- **(a) Raden om servern:** när en länk eller ett Word-dokument lagts i fältet står "Länken läses av EarMinds server." /
  "Dokumentet läses av EarMinds server och sparas inte." under fältet i 6 s (efter Ångra-raden när båda finns).
- **Integritetsraden** "**Delat till EarMind:** …" i Inställningar-kortet om tredjeparts-AI, under raden om vad som sparas.
  Inte i D299-bladet.
- **Kelly §17 (D354):** när krediterna är slut står beskedet bara överst i Nytt prov, inte igen under Skapa frågor.

## Resultat
| Kontroll | Utfall |
|---|---|
| iOS build 50365235844 (`fable/next-d353`, enhetsbygge utan varningar, LumenTests) | grön vid omkörning *(verifierat i CI)*; första körningen föll på `EchoFlowTests` (lyssnarläget, tidsberoende, inte rört av mig) |
| Bilder | tagna och sedda: 17 Pro (50377746692, `fable/screens-d353-17pro`: `repHomeUnplayed`, `repAISettingsOn`, `repQuotaUsedUp`) och SE (50380449578, `fable/screens-d353-se`: `repHomeUnplayed`, `repAISettingsOn`), ljust och mörkt, sv och en *(verifierat i bild, simulator)* |
| På telefon | inte provat (Arons telefonrad 9am) |

## 1. Tekniskt
- `Lumen/Core/Repetition/SayShare.swift` (mitt): `Replaced.keptID`, `sameWords`, `SayShareText.linkIsReadByServer`,
  `documentIsReadByServer`, `notPlayedYet`, `serverRowSeconds`.
- `Lumen/Features/Repetition/SayViews.swift`: `keepEarlier` (sparar den ersatta texten med `keepUnplayed` när den inte
  redan ligger i Senaste), Ångra tar ut den igen (`forgetUnplayed`), `takeBack` för tryck på en ospelad kapsel, kapslarna
  (ospelade först, högst tre kapslar totalt), `serverReads` med 6 s räknat medan Start syns, `loadUnplayed()` när fältet
  visas.
- `Lumen/Features/Repetition/AIDisclosureViews.swift`: raden i `AIDisclosureSettingsCard`.
- `Lumen/Features/Repetition/NewDrillView.swift`: ingen rad under knappen när krediterna är slut.
- Bildscenen `repHomeUnplayed` (Senaste med en ospelad text). Raden om servern har ingen bildscen.
- `LumenTests/D353SayViewsTests.swift` (ny): orden och `sameWords`. Kärnans regler testas i `D353OscarFixesTests`.
- l10n: 4 nya engelska; demotexten markerad som data i `skip.json`. check.py: 0 fel.

## 2. Kända brister och risker
- Med fyra eller fler ospelade syns bara de tre nyaste; de äldre ligger kvar i kärnan utan kapsel (Kellys "Fable väljer").
- Ångra efter tryck på en ospelad kapsel lägger tillbaka den förra texten; den tryckta finns då inte kvar under Senaste.
  *(untested assumption: sällsynt; säg till om den ska sparas igen)*
- Raden om servern är inte sedd i bild (ingen scen).
- Tre tidsberoende test i lyssnarlägena har fallit i dag utan kodändring och gått igenom vid omkörning: `FeedbackTests`,
  `A159OnDeviceFallbackTests`/`FlowTests`, `EchoFlowTests`. Till Angela Schrute.

## 3. Farhågor
Inga. Orden lovar inget som inte är sant (Kellys regel i §5).

## 4. Till Deangelo
Tobys fråga (D354): en ny användare har ingen Fler lägen på Start förrän ett prov eller en text har startats, eftersom
samtycket inte längre ges i första starten. Jag ändrar inget utan beslut.

## 5. Nästa session
Kellys granskning av bilderna. D356: "Räknas som N frågor." bort ur Säg i AirPods (nästa punkt). Oscars omtest 21:06 (fynd 3 och 4) gällde just dessa vyrader, som inte var landade då.
