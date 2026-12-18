# Angela Schrute (moln) – D353: Oscars fynd 1, 2, 4, 5, 6 och Kellys ord (a), (b), kärnan för (c)

2026-12-18 18:23. Gren `angela/d353-oscar` (e67b3617), landad i `next`. Beslut D355. Inte i 1.0.

## Vad som gjordes
1. **Fynd 1, inkorgen städas.** `ShareInbox.sweep(now:)` körs först i `RepetitionModel.lookForShared()`: en färdig delning äldre än 24 h tas bort, och en mapp som förlängningen aldrig gjorde klar (ingen `item.json`) tas bort efter 1 h. *(verifierat i CI)*
   - Städningen ligger i `Lumen/Core/Repetition/ShareInboxSweep.swift`, bara i appen: den läser mapparnas datum (FileTimestamp, C617.1 finns i appens manifest), och förlängningarnas manifest deklarerar inte det. `privacy_manifest_check.py` grön. *(läst i koden)*
2. **Fynd 2.** `ShareInbox.opensApp = false`; `ShareOpen.asksApplication` läser den, och ett test låser värdet. *(verifierat i CI)*
3. **Fynd 4 (kärnan för Kellys (c)).** `RepetitionModel.keepUnplayed(_:)`, `unplayedTexts`, `loadUnplayed()`, `forgetUnplayed(_:)`, `unplayedWasPlayed(_:)`: en skriven, ospelad text som en delning ersätter sparas på telefonen (UserDefaults `say.unplayed`), nyast först, högst 5, samma ord en gång. En text som redan står i Senaste hoppas över; en text som spelas (`say`) tas bort ur listan. Inte som en `Drill`: då skulle ljudlogiken försöka ladda upp den. Markeringen och anropet vid `takeShared()` är Fables (rad i hennes kö). *(verifierat i CI)*
4. **Fynd 5.** Radera konto anropar `repetitionModel.accountWiped()` (i `stopEverything`, före `wipe()`): `sharedWaits` blir nil och de ospelade texterna glöms, även på disk. *(verifierat i CI för modellen; kedjan i `AppContainer` läst i koden)*
5. **Fynd 6 och Kellys (b).** När ljudet inte kommit 20 s säger telefonens röst "Det tar lite längre tid." / "This is taking a little longer." en gång per text, inte när spelaren är pausad eller stoppad. Inte heller när telefonens röst ändå tar över inom 5 s (`NoSoundText.saysSlow`): med 20 s + 1 s per 100 tecken hörs raden bara på delar över ungefär 500 tecken. *(verifierat i CI)*
6. **Kellys (a).** Förlängningens rader stod redan som i tabellen i §5. Ingen rad i appen eller förlängningen säger att delat stannar på telefonen (sökt i koden). Integritetsraden finns som `AIDisclosureText.sharedToEarMind` (sv/en); Fable placerar den i Inställningar-kortet (hennes vy), inte i D299-bladet. Hjälpraden under fältet för länk/Word är Fables. *(läst i koden)*

## Tester
- `LumenTests/D353OscarFixesTests.swift`, 13 tester: städning via `lookForShared` (gammal, halv gammal, halv ny, färsk), `opensApp`, ospelade texter (spara, dubblett, max 5, omstart, spelad, borttagen), Radera konto, `saysSlow`, raden en gång efter 20 s på en lång del, ingen rad på en kort del, Kellys ord utan "…", integritetsraden.
- iOS build **50334459448** (e67b3617) grön; `Suite D353OscarFixesTests passed`. *(verifierat i CI)*
- l10n: 0 fel. Inget testat på telefon. 0 ElevenLabs, inga modellanrop.

## Kända risker
- Mappens ändringsdatum styr den halva delningen; om iOS inte uppdaterar det medan förlängningen kopierar kan en mycket långsam kopiering (över 1 h) tas bort. *(untested assumption)*
- Raden i örat sägs av AVSpeechSynthesizer ovanpå en spelare som väntar; hur den låter i AirPods är inte provat. *(untested assumption)*

## Telefonrader
9al–9an i `docs/test/testflight-provlista.md` avsnitt 9.

## Kvar
- Fable: markeringen i Senaste, `keepUnplayed` vid `takeShared()`, integritetsraden i Inställningar, hjälpraden för länk/Word.
- Tobys T78-mätning efter Kevins driftsättning; rad 9ak när Kevin satt `admins`.

## Till Deangelo
- Inget att fråga.
