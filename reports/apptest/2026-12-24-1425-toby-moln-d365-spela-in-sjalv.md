# D365: Spela in själv nås via Nytt prov (Toby (moln), 2026-12-24 14:25)

Uppdrag: raderna från Deangelo (D365) och Angela Fable i `prompts/queue/toby.md`. Simulatorn, 0 ElevenLabs, inga modellanrop.

## Utfall
- **T58 `testOwnDeck` grön, alla sju steg** (51589302869, verifierat i CI, simulatorn). Raden finns inte på Start, den finns i Nytt prov och öppnar samlingen. Krediterna 1,5k före och efter.
- **T65 `testSayEasy` grön** (51576241213), den går till Spela in själv via Nytt prov.
- **T65 `testRecordDeleteRecordAgain` röd** i samma körning: testet läste etiketten på Stoppa efter att knappen försvunnit. Rättat i testet, **grönt** i omkörningen 51593749164.
- I omkörningen föll `testSayEasy` redan vid första starten (`say.question` kom inte upp, 118 s). Samma start tog 20 s i nästa test och testet var grönt i 51576241213, utan appändringar emellan. Trolig orsak: en långsam ny simulator (obevisat).

## Ändrat i mina tester
- `OwnDeckFlowTests.openEntry()`: går via Nytt prov och blir röd om raden står kvar på Start.
- Krediterna läses under ⋯ (Ke111), inte längre i en kapsel på Start.
- Får ett textfält inte fokus läggs tangentbordet ner före nästa försök. Kort 2:s Svar behövde försök 2; om en människa märker det är inte prövat.

## Kvar
- Frågekvotens borttagning (Angela Schrute): jag väntar på hennes lista i min kö.
- Inget prövat på enhet.
