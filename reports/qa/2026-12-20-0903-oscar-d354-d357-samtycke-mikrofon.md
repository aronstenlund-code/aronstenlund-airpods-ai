# D354, D356, D357 på `next` (1.1): samtycke och mikrofon – granskning

Oscar Martinez (QA, moln). Uppdrag från Deangelo (rad i `prompts/queue/oscar.md`, next 8e8f169). Granskat i koden på `origin/next`, **inga anrop**, inget provat på telefon. Effort medium.

Frågorna: (1) kan mikrofonen någonsin öppnas utan samtycke efter D354? (2) når Spela in och Bifoga en video fortfarande samtycke och mikrofonbehörighet som förut (D356, D357)?

## Svar
1. **Ja, på ett ställe: Sov (sömnläget).** `ListeningModel.startSleep()` har ingen kontroll av `consent.isGranted` och ber inte om samtycket (fynd 1). Alla andra vägar till lyssnande lägen håller (se nedan).
2. **Ja, som förut.** D357 flyttar bara ingången: menyn "Fler sätt" anropar samma `choice = kind` som raderna på `main`. Välkommen-samtycket kommer före Start (RootView), och iOS ber om mikrofonen när inspelningen börjar (`AudioSessionPermission.microphone()` i `OwnRecorder` och `AnswerRecorder`). *(i koden)*

## Fynd
1. **Hög för 1.1 (Angela Schrute, kärnan; Angela Fable om en vy behövs): Sov öppnar mikrofonen utan lyssnarsamtycke.**
   - `startSleep()` avslutar eventuell lyssning och kör `sleep.start()`; `SleepRecorder.start()` startar `AVAudioEngine` på mikrofonen utan egen behörighetsfråga eller samtyckeskontroll. Vägen är "Fler lägen" → lägesbladet → Sov (`HomeView` `onSleep`).
   - På `main` var det en lucka som bara nåddes av den som tryckt "Senare" på samtycket i första starten. **Med D354 är det normaltillståndet för varje ny elev**: första starten ger bara Välkommen, och lyssnarsamtycket finns inte förrän ett lyssnande läge startats. Fler lägen visas efter första texten (D356), så en ny elev kommer dit utan samtycke och kan sätta på en mikrofon som går hela natten.
   - Samtyckestexten (version 6) säger att sömnläget håller klippen på telefonen, så Sov hör till det som samtycket ska täcka. Mot CLAUDE.md ("samtycke före lyssning, synlig indikator") och Apple 5.1.1 är det här det som ska rättas före 1.1.
   - **Förslag:** i `startSleep()` först `guard consent.isGranted else { askForListeningConsent { await self.startSleep() }; return }` (som `startListening` och `startHandsFree`). Lägg ett test: utan samtycke startar inte `sleep` och samtyckesbladet visas. Lägg också en uttrycklig kontroll i `SleepController.start()` eller en behörighetsfråga före `engine.start()`, så att en framtida väg inte kan hoppa över den.
2. **Låg (Angela Schrute): `firstStartConsentGiven()` är död kod som ger samtycke och startar lyssning.** `FirstListeningConsentView` visas inte längre i första starten (bara i bilden `firstConsent`), men `firstStartConsentGiven()` finns kvar i `ListeningModel` och beviljar samtycket och startar Standardläget. Ta bort den eller markera den `#if DEBUG`, så att ingen framtida vy kan anropa den av misstag.
3. **Låg (Angela Schrute): `resume()` kontrollerar inte samtycket själv.** Alla ställen jag läste (`startMode`, `listenForExamStatement`, rösten vid lägesbyte) anropar `resume()` bara när `canResume`, och `withdrawConsent()` stoppar lyssningen först, så jag hittar ingen väg. Men skyddet ligger i anroparna. En kontroll i `resume()` skulle göra det till en regel i stället för en vana.

## Det som håller (läst i koden)
| Väg till mikrofonen | Samtycke före mikrofon |
|---|---|
| Starta lyssning (Standard) | `startListening()`: utan `consent.isGranted` loggas "Start refused: no consent" och samtyckesbladet visas; efter "Jag förstår" körs starten. *(i koden)* |
| Prov, Intervju, Rizz, Social (handsfree) | `startHandsFree`: samma vakt och blad. Genvägar och Siri (`ListeningRemote.startStudy`) går via `startStudy` → `startHandsFree`. |
| Mikrofonjämförelse, röstprofil | `startComparison` returnerar nil utan samtycke; röstprofilens knapp är avstängd utan samtycke. |
| Bytte av läge under pågående lyssning | Kräver redan en startad session (som krävde samtycke). |
| Bladet efter D354 | `RootView` visar samtyckesbladet via `asksForListeningConsent`; "Avbryt" startar inget (`listeningConsentDeclined`). Välkommen → Fortsätt ger aldrig lyssnarsamtycke (`grantWelcome` är ett eget värde). Testet i `A166FirstStartTests` låser att Välkommen → Start är hela vägen. |
| Spela in (egen röst), Mina svar | `OwnRecorder`/`AnswerRecorder` frågar iOS om mikrofonen (`AudioSessionPermission`). Inget lyssnarsamtycke krävs, som förut: det är en inspelning eleven startar och ser, inte lyssning. Välkommen-samtycket gäller. Oförändrat sedan `main`. |
| Bifoga en video | Väljer en fil ur bildbiblioteket; ingen mikrofon. Oförändrat. |
| Fler sätt (D357) | Menyn visas bara med tomt fält, utan spelande och utan band (`SayStart.rows`/`showsMaterialRow`); posterna anropar samma `choice = kind` eller `pickMaterial` som förut. D356: Fler lägen dolt för helt ny elev är en synlighetsregel, inte en säkerhetsgräns (se fynd 1). |
| Samtycket i AI-bladet (D299) | `AIConsent.swift` ändrades bara i en kommentar. |

## Inte granskat
Utseende, text och största text (Kelly och Toby). Telefonens egen mikrofonindikator (iOS) och hur den ser ut under Sov. CI för 8e8f169 har jag inte kontrollerat.

## Arons telefonprov
- Ny installation → Välkommen → Start: ingen mikrofonfråga och inget lyssnar; orange prick syns inte.
- Skriv och spela en text, öppna Fler lägen → Sov **utan** att ha gett lyssnarsamtycke: ska visa samtyckesbladet (efter rättelsen), inte starta natten.
- Spela in: iOS ber om mikrofonen vid första tryck; Avbryt tar bort ljudet.

## Tillägg: omtest av D358 (Angela Schrute, 32e0694f, i `next`)
Läst i koden, inga anrop, inget provat på telefon. Angela uppger grönt iOS-bygge 50622767811.
- **Fynd 1 rättat.** `startSleep()` vaktar som `startHandsFree`: utan samtycke loggas "Sleep refused: no consent", samtyckesbladet visas och natten startar först efter "Jag förstår".
- **Egen vakt i kärnan.** `SleepController.start()` frågar `mayListen()` före mikrofonen. Standardvärdet är nej, och `ListeningModel` kopplar det till samtyckesposten. En SleepController som skapats på annat håll lyssnar alltså aldrig.
- **Fynd 3 rättat.** `resume()` vägrar utan samtycke.
- **Fynd 2 rättat.** `firstStartConsentGiven()` är borttagen (ingen träff kvar i `Lumen`).
- **Tester:** `D358SleepConsentTests`, 5 stycken: Sov utan samtycke visar bladet och startar ingen natt, Avbryt startar inget, natten frågar samtyckesposten själv, en egen SleepController lyssnar aldrig, och `resume()` utan samtycke rör inte mikrofonen. Jag har inte kört dem.
- **Kvar:** Arons telefonprov, bland annat Sov utan lyssnarsamtycke.
