# D357 "Fler sätt" i testerna (Toby (moln), 2026-12-19)

Uppdrag: Deangelo 2026-12-19 13:10 (rad 371) och Angela Fables rad 372 (D357 i `next`, aa358ab). Tester som når Spela in, Bifoga en video och Fil eller länk går nu via menyn "Fler sätt" (`say.choice.material`). Simulatorn, 0 ElevenLabs (`x-earmind-test`, `-FakeOwnRecorder`, `-FakeVideoSound`), inga modellanrop.

## Resultat (verifierat i CI, simulator – inte enhet)

| Test | Körning | Resultat | Genom "Fler sätt" |
|---|---|---|---|
| T78 (`D338ReadAloudTests`) | 50512876423 | **10/10 grön** | Lägg till fil, Klistra in länk |
| T70 (`SayEasyFlowTests.testConsentSheet`) | 50515881825 | **9/9 grön** | Spela in, Bifoga en video |
| T65 (`testRecordDeleteRecordAgain`) | 50517040353 | **6/6 grön** | Spela in (två gånger, före och efter Ta bort) |
| T65 (`testSayEasy`) | 50517040353 | 5/8 | Bifoga en video grön; de tre röda är Ke111, inte D357 (se nedan) |

Menyn "Fler sätt" öppnades **på första trycket** i alla körningar (tryck på radens högra del, `dx 0,85`). Raden säger "Fler sätt, Fil, länk, inspelning eller video." (VoiceOver-etiketten, D357:s ord).

## Vad som ändrades (bara tester)

- `SayEasyFlowTests`: ny `choiceElement(_:)` – tar `say.choice.record`/`say.choice.video` direkt om de syns, annars öppnar "Fler sätt" och tar valet ur menyn (id eller etikett). `record(from:)` och `addMore(_:)` (utan band) använder den. Första skärmen: "Fler sätt" och det öppna fältet i stället för tre val (Ke111 tog bort `say.choice.write`). Efter Ta bort räcker Spela in eller "Fler sätt".
- `D338ReadAloudTests`: avsnittsnamnen säger "Fler sätt"; menyn öppnas först med ett tryck till höger, sedan elementets eget.
- `FullFlowTests` berörs inte ("Spela in" där är Mina svar i Provläge). `SayFlowTests` (T36) går till länken via Ändra → Mer och berörs inte.

## Röda avsnitt som inte är D357 (Ke111, 1.1-Säg)

I `testSayEasy`: "Skriv och Spela nu" (letar `say.choice.write`, som Ke111 tog bort – fältet står öppet), "I en kvart: Klipp 1, 2, 3" (Hur länge? ligger i bandets blad, Ke111 §12) och "Om 2 minuter" (`say.when` ligger i samma blad). Samma slags arbete som T36; egen rad i min kö (373). *(verifierat i CI; orsaken läst i koden)*

## Oklart

- T78: filväljaren i simulatorn visade inte T78-fil.txt; filvägen är en telefonrad (9q). Som förut.
- T70: inget `say.phoneVoice` sågs, men texten spelade efter Inte nu. Som förut.

## Kostnad

0 ElevenLabs, inga modellanrop. Fyra macOS-körningar, högst två samtidigt (D217). Ett oavsiktligt iOS-bygge på `next` (50512649007, en sammanslagning utan `[skip ci]` överst) avbröts inom en minut.

## Nästa

- Rad 373: T65 `testSayEasy` för 1.1 (skriv i fältet, bandets blad för När och Hur länge).
- T36 Stil (Mer i Uppspelning) – se `reports/apptest/2026-12-19-1500-toby-moln-t36-ny-sag.md`.
- T24/T28/T21 när nycklarna är bytta och D326 live; T78 med D352 av/på när Kevins D335 är driftsatt.
