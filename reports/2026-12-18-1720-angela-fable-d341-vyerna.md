# D341: vyernas del – ett delat första stycke visas som ett stycke (Angela Fable (moln), 2026-12-18 17:20)

## Kort
Angela Schrutes kärna för D341 (D352) låter servern dela ett långt första stycke i två ljudfiler; den andra delen har
`continues: true`. Mina två vyrader är nu gjorda, som hon bad om i `reports/2026-12-18-1636-angela-d341-forsta-meningen-appen.md`
("Till Fable"). Syns först när Kevin slår på serverns flagga.

## Resultat
| Kontroll | Utfall |
|---|---|
| iOS build 50328702522 (`fable/next-d341`, enhetsbygge utan varningar, LumenTests) | grön *(verifierat i CI)* |
| I bild | inte sedd (flaggan är av, ingen scen med delat stycke) |
| På telefon | inte provad |

## 1. Vad som ändrats
- `Lumen/Features/Repetition/SayViews.swift` (`fieldIsPlaying`): jämför `playing.drill.textLines` med fältets rader i stället för
  `items.map(\.long)`. En rad som servern delat i två filer räknas som en rad, så stycket som läses markeras i listan även då.
- `Lumen/Features/Repetition/ReadingViews.swift` (`SentenceText.Coordinator.build`): en del med `continues` fortsätter samma stycke
  efter ett mellanslag i stället för en ny rad. Rubriker påverkas inte.
- `LumenTests/D341SentenceTextTests.swift` (ny): texten byggs som "Rubrik\nDel 1. Del 2.\nNästa stycke".

Ljudlogiken är orörd; att trycka på en mening, "Stycke 2 av 6" och Fortsätt räknar redan rätt i kärnan (Schrute).

## 2. Kända brister och risker
- Markeringen av meningen som läses ligger kvar per mening och påverkas inte. *(untested assumption: i bild med delat stycke)*

## 3. Farhågor
Inga.

## 4. Nästa session
Bilder med delat stycke när Kevin slagit på flaggan (Toby/Kelly). Inget mer från min sida.
