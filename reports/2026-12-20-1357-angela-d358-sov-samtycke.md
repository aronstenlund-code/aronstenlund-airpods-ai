# Angela Schrute (moln) – D358: Sov kräver lyssnarsamtycket

2026-12-20 13:57. Gren `angela/d358-sov` (282c6706), landad i `next`. Inget nytt beslut (inom D358). Före 1.1.

## Vad som gjordes (Oscars fynd 1–3, `reports/qa/2026-12-20-0903-oscar-d354-d357-samtycke-mikrofon.md`)
1. **`ListeningModel.startSleep()`** har samma vakt som `startListening`/`startHandsFree`: utan `consent.isGranted` loggas "Sleep refused: no consent", samtyckesbladet visas (`askForListeningConsent`) och natten startar först efter "Jag förstår". Avbryt startar inget. *(verifierat i CI)*
2. **`SleepController.start()`** frågar `mayListen()` direkt före `SleepRecorder`/`AVAudioEngine`. Standard är nej; `ListeningModel` sätter den i slutet av `init` till att läsa samtyckesposten varje gång. En framtida väg förbi `startSleep()` kan alltså inte starta mikrofonen. *(verifierat i CI)*
3. **`resume()`** vägrar utan samtycke ("Resume refused: no consent"); regeln ligger nu i metoden, inte bara hos anroparna. *(verifierat i CI)*
4. **`firstStartConsentGiven()` borttagen** (Oscars fynd 2). Ingen vy anropade den efter D354. Fyra test som bara provade den är borttagna (`FlowTests`: två, `A166FirstStartTests`: två); samma väg via samtyckesbladet täcks av de kvarvarande A166-testen. `FirstListeningConsentView` finns kvar för bilden `firstConsent` (Fables vy). *(läst i koden)*

## Tester
- `LumenTests/D358SleepConsentTests.swift`, 5 test: Sov utan samtycke visar bladet och startar ingen natt; Avbryt startar inget; nattens egen start frågar samtyckesposten (och läser den på nytt); en egen `SleepController` lyssnar aldrig; `resume()` utan samtycke rör inte mikrofonen. Ingen mikrofon startas i testen.
- iOS build **50622767811** (282c6706) grön: `Suite D358SleepConsentTests passed`, `Suite A166FirstStartTests passed`, `Suite FlowTests passed`. *(verifierat i CI)*
- Inte provat på telefon. 0 ElevenLabs, inga modellanrop.

## Telefonrad
9ao i `docs/test/testflight-provlista.md` avsnitt 9.

## Risker
- Med samtycke startar Sov som förut; den vägen är inte ändrad och inte provad här. *(untested assumption)*

## Kvar
- Oscars omtest i koden och Tobys simulatortest (rader i deras köer från Deangelo).

## Till Deangelo
- Inget att fråga.
