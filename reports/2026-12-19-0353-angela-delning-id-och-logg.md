# Angela Schrute (moln) – en riktig delning togs aldrig: id och mapp stämde inte (Tobys T80)

2026-12-19 03:53. Gren `angela/share-log` (84af9df7), landad i `next`. Inget nytt beslut (rättning inom D347/D353). Inte i 1.0.

## Vad som hände
Toby (T80, simulatorn, en riktig delning från Safari) såg att `item.json` hamnade i inkorgen men att appen aldrig tog den. På hans och Fables begäran lade jag loggrader i `lookForShared()` och `takeShared()`. Hans nästa körning visade felet direkt: "Share: item.json could not be read: id 0D01CF0B in folder 952C06E3". *(verifierat i Tobys T80-logg 50428019207, simulatorn)*

**Orsak:** förlängningen öppnar mappen med `inbox.begin()` (ett nytt UUID), men `ShareReader.read` gör materialet med sitt eget `id = UUID()`. Appen hittar en delning bara när id och mappnamn är samma, så ingen riktig delning hittades någonsin. Mina tester och `PretendShare` gav dem samma id, därför syntes det inte. *(läst i koden)*

**Rättning:** `ShareInbox.commit` ger materialet mappens id innan `item.json` skrivs. *(verifierat i CI)*

## Loggrader (Log.repetition, subsystem se.earmind.app)
- `Share: waits <id> (N folders, M swept)` / `Share: nothing waits (N folders, F finished, O too old, newest X s old, M swept)` / `Share: no inbox (the app group is not there)` / fel: `Share: item.json could not be read: …` vid varje `lookForShared()`.
- `Share: taken by the field (…)` / `Share: the field asked, nothing to take` i `takeShared()`.
- `ShareInbox.look(now:)` i appens egen fil (`ShareInboxSweep.swift`).

## Tester
- `D353OscarFixesTests`: `theLookCountsFinishedHalfAndUnreadableShares`, `aShareWhoseMaterialHadItsOwnIdIsFoundAndTaken` (begin → material med eget id → commit → lookForShared → takeShared).
- iOS build **50430466382** (84af9df7) grön; `Suite D353OscarFixesTests passed`, `Suite D340ShareTests passed`. *(verifierat i CI)*
- Inte provat på telefon; Toby kör T80 igen mot `next`. 0 ElevenLabs, inga modellanrop.

## Kvar
- ~~Tobys omkörning av T80.~~ **T80 grön 4/4 på `next`** (50436223535, simulatorn): delning med appen stängd hamnar i fältet och inkorgen töms, från bakgrunden ersätts den skrivna texten, och efter att appen dödats står texten under Senaste som "inte spelad än". *(verifierat i Tobys simulatortest, inte på telefon)* →`reports/apptest/2026-12-19-0255-toby-moln-d356-d353-delning.md`
- Telefonraderna 9ad–9ai och 9an gäller nu på riktigt först efter denna rättning.

## Till Deangelo
- D347 (Dela till EarMind) har inte fungerat med en riktig delning före denna rättning; bara den låtsade (`-SharedText`) gick. Inget att avgöra.
