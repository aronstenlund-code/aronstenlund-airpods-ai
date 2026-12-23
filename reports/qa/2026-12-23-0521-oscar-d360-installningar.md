# D360 10a på `next`: ordningen i Inställningar – samtycke och lyssnande lägen

Oscar Martinez (QA, moln). Uppdrag från Deangelo (D360, rad 2026-12-22 17:15). Granskat i koden på `origin/next` (c30458c3; koden ligger i 0bcfd1b och 0c308f7), inga anrop, inget provat på telefon. Testerna har jag inte kört här.

**Resultat: flytten ändrar inte samtycket och startar inget lyssnande läge. Inga fynd som måste rättas.**

| Fråga | Svar | Belägg (i koden) |
|---|---|---|
| Ändras samtycket? | Nej. Raden Integritet med `ConsentView(mode: .review …)` och återkallandet `withdrawConsent()` (som stoppar lyssningen först och rensar posten) finns kvar, en gång före och en gång efter. Inget anrop till `consent.grant()` eller `revoke()` är tillagt. | `SettingsView.swift`, diff 0bcfd1b |
| Startar något lyssnande läge? | Nej. Diffen innehåller inga anrop till `startSleep`, `startListening`, `startHandsFree`, `startStudy`, `startMode` eller `resume`. D358-vakterna (`startSleep`, `SleepController.mayListen`, `resume`) ligger utanför de ändrade filerna. | sökning i diffen |
| Vad flyttas? | Läsröst och hastighet kommer överst (nya rader "Röst för uppläsning" och Tempo, samma lagrade värden som Säg-fältets Röst och Hastighet), Påminnelser ut ur Avancerat, och lyssnarlägenas rader (Aktiveringsord, röstval för svaren) sist under "Fler lägen (beta)". Kommentaren säger "nothing removed, nothing behaves anew". Inga rader försvann. | `SettingsRows.swift` (`top`, `moreModes`), `SettingsView.readingSection`, `moreModesSections` |
| Test | `SettingsLayoutTests` är uppdaterad för den nya ordningen (8 rader ändrade). | diff |

## Notis (låg, bara till vetskap, Angela Schrute)
Inställningar anropar nu `repetition.loadSayVoices()` när skärmen öppnas (`.task`). Det hämtar bara röstlistan från vår server (`cloud.voices()`, inga texter, ingen ljudgenerering, inga krediter) och sker högst en gång per start, som i Säg-fältet. Eleven kan alltså ha gjort ett nätanrop till vår server utan att ha spelat något; det är samma sorts anrop som fältet gör och skickar inget från eleven. Nämn det i integritetstexten bara om den säger att inget nätanrop görs före första uppspelningen.

## Kvar
Arons telefonprov: öppna Inställningar som ny elev, kontrollera att inget lyssnar och att Integritet → Återkalla fortfarande stoppar lyssningen.
