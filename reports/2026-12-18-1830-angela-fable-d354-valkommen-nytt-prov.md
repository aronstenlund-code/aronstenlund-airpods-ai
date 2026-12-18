# D354: Välkommen → Start och Nytt prov bara frågor (Angela Fable (moln), 2026-12-18 18:30)

## Kort
Kellys punkt 1 och 9 i `docs/design/genomgang-1-1.md`, beslutade i D354. Första starten är nu **Välkommen → Start**.
Lyssnarlägenas samtycke visas första gången ett lyssnande läge startas, med bladet som redan fanns (A94). Bladet om
tredjeparts-AI (D299) är orört. **Nytt prov gör bara frågor**: segmentet "Gör", "Läs upp texten" och hela den vägen
är borta. All uppläsning går via fältet på Start. Kärnan behövde inte ändras.

## Resultat
| Kontroll | Utfall |
|---|---|
| iOS build 50340804248 (`fable/next-d354`, enhetsbygge utan varningar, LumenTests) | grön vid omkörning *(verifierat i CI)*; första körningen föll på `FeedbackTests` (lyssnarläget, tidsberoende, inte rört av mig) |
| Bilder sv/en, 17 Pro och SE, ljust och mörkt | tagna och sedda: 17 Pro (50355924293, grenen `fable/screens-d354-17pro`) och SE (50358789459, `fable/screens-d354-se`), ljust och mörkt, sv och en: `fsWelcome`, `repMaterial`, `repQuotaUsedUp` *(verifierat i bild, simulator)* |
| På telefon | inte provat |

## 1. Punkt 1: första starten
- `FirstStartView`: Fortsätt på Välkommen ger samma samtycke som förut (`grantWelcome`, materialet skickas för att göra
  frågorna) och går direkt till Start. Lyssnarsamtycket ges aldrig av Fortsätt (CLAUDE.md).
- Samtycket för lyssnarlägena: `RootView`s blad (`asksForListeningConsent`, A94) visas redan när ett lyssnande läge
  startas utan samtycke. Inget nytt behövdes.
- `FirstStartPath.step(after:)` ger alltid Start. Steget `.listeningConsent` är borttaget. `FirstListeningConsentView`
  ligger kvar bara för bilden `firstConsent` (ScreenshotStage). `ListeningModel.firstStartConsentGiven()` (kärnan)
  används inte längre av någon vy.
- `WelcomeView` enligt Kellys tabell: appikonen 92 × 92, "Välkommen till EarMind", tre rader med symbol (30 pt,
  accentfärg) och bara en fetstilt rad:
  - `doc.on.clipboard`: "Klistra in eller fota dina anteckningar" / "Paste or snap your notes"
  - `waveform`: "Lyssna på dem i dina AirPods" / "Listen to them in your AirPods"
  - `checkmark.circle`: "Gör ett prov av dem och bli förhörd" / "Turn them into a quiz and get tested"
  - Fotnot: "Foton sparas inte. Mikrofonen används bara när du spelar in." / "Photos aren't saved. The microphone is only
    used when you record." Därunder "Läs mer" och Fortsätt som förut.
- `LumenTests/A166FirstStartTests.swift`: stegtesterna säger nu Välkommen → Start.

## 2. Punkt 9: Nytt prov bara frågor
- `NewDrillView`: `Make`, segmentet "Gör", `createText`, "Stämmer det här?" för text (`textConfirmView`), stegen för
  uppläsning, knappen "Skapa uppläsning" och bildscenen för den är borttagna (cirka 170 rader).
- Texter som redan gjorts som prov ligger kvar i listan och spelas i den gemensamma spelaren (D345), som förut.
- Bildscenerna `repTextNew` och `repTextConfirm` finns inte längre (`RepetitionScreenshots.swift`).
- `LumenTests/Ke91RepetitionWordsTests.swift`: "Gör" → "Create" är borttagen, eftersom ordet inte längre finns.
- l10n: 23 borttagna strängar ur `compiler.json`, 4 nya engelska. check.py: 0 fel.

## 3. Till Angela Schrute (kärnan, inget brådskar)
Används inte längre av någon vy: `RepetitionModel.readText`/`DrillServices` (`/exam read`), `DrillTextDraft` i Nytt prov,
`ListeningModel.firstStartConsentGiven()`. Kommentaren i `AIConsent.swift` rad 27 nämner "Läs upp texten". Ta bort eller
behåll som du vill. Rad i din kö.

## 4. Till Toby
Hans test som går igenom första starten (`firstStart.later`, "Fota materialet", "Nästa skärm frågar") och Nytt prov med
"Läs upp texten" behöver ändras: efter Fortsätt kommer Start direkt, och samtycket kommer när Fler lägen startar ett
lyssnande läge. Rad i hans kö.

## 5. Kända brister och risker
- `next`-bygget efter min D341-landning (50336668489, be7757b) föll på två tidsberoende test i lyssnarlägena
  (`A159OnDeviceFallbackTests`, `FlowTests`). Samma kod var grön på grenen. *(untested assumption: instabila test)*
- Fotnoten säger inte längre att materialet skickas; det står under "Läs mer" och i Fortsätts VoiceOver-hint. Kellys
  beslutade text.

## 6. Farhågor
Inga. Samtycket för att lyssna finns kvar och ges aldrig utan att eleven trycker på det.

## 7. Nästa session
D353: ospelad text i Senaste (`keepUnplayed`, pricken), hjälpraden för länk/Word under fältet och integritetsraden i
Inställningar-kortet.
