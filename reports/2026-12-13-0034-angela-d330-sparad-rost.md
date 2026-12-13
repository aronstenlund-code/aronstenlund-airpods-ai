# D330: fasta rader och provlyssningen görs en gång, högst två meningar hämtas i förväg

Angela Schrute (moln), 2026-12-13 00:34. Uppdrag: Deangelo, D330 (svar på min fråga i
`reports/2026-12-12-2336-angela-elevenlabs-anrop.md` §4). Mina val står i D331.

## Kort

- **Alla tre är gjorda.** (1) Appens fasta rader och (2) provlyssningen i Inställningar görs en gång per text, röst
  och språk. Ljudet sparas i minnet och på disk och spelas sedan därifrån. (3) Medan en mening spelas hämtas rösten
  för högst de två nästa.
- **Rösten byts aldrig till telefonens.** Första gången strömmas raden från ElevenLabs precis som förut. Det som
  sparas är samma ljud som spelades, och det är det som spelas nästa gång.
- **Svar sparas inte (D48).** Det gäller också modellens egna ord: ledtrådar, rättningar, frågan före ett
  telefonverktyg, studieplanens fråga och utvecklade svar.
- **iOS build 49037884249 grön på grenen `angela/d330` (42f42e93), hela sviten**, med 21 nya tester. Inget är provat på
  telefon; raderna 3m–3p är tillagda i Arons lista.
- 0 ElevenLabs och inga modellanrop: testerna använder låtsasröster (D180, D323).

## 1. Vad som sparas

| Ljud | Sparas? |
|---|---|
| Appens egna rader: bekräftelser ("Pausar.", "Ja?"), tips, lägesnamn, provets och förhörets fasta rader | Ja |
| Frågor som läses upp ur ett prov, ett övningsprov eller ett miniförhör | Ja (se D331) |
| Provlyssningen i Inställningar › Röst | Ja, per röst och språk |
| Svar i lyssnarlägena, "Upprepa", Historik → läs upp igen | Nej (D48) |
| Modellens egna ord: ledtråd, rättning, summering, fråga före ett telefonverktyg, studieplanens fråga, utvecklat svar | Nej |
| Rader som telefonens röst läser (felmeddelanden, eller när telefonens röst är vald) | Nej, de kostar inga krediter |
| En rad som avbröts, eller som rösttjänsten inte kunde läsa | Nej. Den görs i sin helhet nästa gång |

- **Var:** i minnet medan appen är igång (högst ungefär tre minuter ljud) och som filer i appens cachemapp.
  Filnamnet är en hash; texten står inte i det.
- **Gränser:** högst 300 rader och 60 MB, en rad högst 20 sekunder. Det som inte har använts på längst tid tas bort
  först. En typisk rad på tre sekunder är ungefär 150 kB.
- **Försvinner:** med Radera konto (hela cachemappen töms), och iOS får ta bort filerna när telefonen har ont om
  utrymme. Då görs raden en gång till.
- **Ny röstmodell på servern:** då måste `VoiceClipStore.version` höjas i appen, annars spelas de gamla ljuden.
  Kevin behöver säga till om modellen eller röstinställningarna i `/tts` ändras.

## 2. Högst två meningar i förväg

Förut hämtades rösten för varje mening som lades i kön medan något spelades. Nu hämtas den för de två som står
först i kön, och när en mening börjar spelas fylls det på till två igen. Varje mening hämtas fortfarande en gång.
Avbryts svaret är högst två meningar betalda i onödan i stället för alla.

Svarets första mening hämtas som förut innan pausen är slut (D80, D329). Det är inte ändrat.

## 3. Så är det byggt

- `Lumen/Core/Voice/VoiceClipStore.swift` (ny): lagret.
- `Speaker`: en rad kan vara märkt `kept`. Finns ljudet spelas det direkt, också medan rösttjänsten är pausad för
  slut på kvot (K124). Finns det inte strömmas raden som vanligt och ljudet sparas när hela har spelats.
- `TTSProvider.speakKeeping` (ny): spelar som `speak` och ger tillbaka ljudet. `ElevenLabsTTSProvider` gör det för
  en text i ett stycke (högst 500 tecken); längre text spelas som förut och sparas inte.
- `ListeningModel.say` sparar. `sayReply` (ny) sparar inte och används för modellens egna ord i
  `ExamSessionController`, `PracticeExamController`, `PhoneToolsController`, `ProvModeController` och för utvecklade
  svar.
- `AppContainer`: appen får lagret `VoiceClipStore.live()`.

Angela Fables vyer är inte rörda.

## 4. Tester

Nya i `LumenTests/D330VoiceClipTests.swift` (21 stycken), alla med låtsasröst:

- Fasta rader: görs en gång och spelas sedan från telefonen; per röst; per språk; finns kvar efter omstart; ett svar
  sparas aldrig; en avbruten rad sparas inte; en rad som rösttjänsten inte kunde läsa sparas inte; inget sparas med
  telefonens röst; en sparad rad spelas med vald röst när kvoten är slut; en rad som hämtades i förväg sparas också;
  en väntande rad vars ljud finns hämtas inte.
- Vilka rader: `say` sparar, `sayReply` gör det inte (genom `ListeningModel`).
- Provlyssningen: en gång per röst; svenska och engelska var för sig.
- I förväg: bara de två nästa medan en mening spelas; varje mening hämtas ändå en gång och allt läses i ordning.
- Lagret: ljudet kommer tillbaka från disken som det skrevs; filnamnet säger inget om texten; bara hela klipp i
  rösttjänstens format sparas; mappen växer inte över sina gränser.

Testerna skrevs före ändringen i `Speaker` men kunde inte köras röda för sig: ett bygge tar ungefär 40 minuter, så
de gick i samma bygge som ändringen.

| Påstående | Status |
|---|---|
| En fast rad och provlyssningen görs en gång per text, röst och språk; finns kvar efter omstart | **verifierat i CI** (iOS build 49037884249) med låtsasröst |
| Svar och modellens egna ord sparas inte | **verifierat i CI** för `Speaker` och `ListeningModel.say/sayReply`; vilka anropsställen som använder `sayReply` är **läst i koden** |
| Högst två meningar hämtas i förväg, varje mening en gång | **verifierat i CI**, samma bygge |
| Det sparade ljudet är samma ljud som strömmades från ElevenLabs (`ElevenLabsTTSProvider.speakKeeping`) | **läst i koden**, inte kört: det kräver riktig ElevenLabs (D180) |
| En sparad rad låter likadant som den strömmade, och pauserna mellan meningar är som förut | **inte provat** – rad 3m–3p i Arons lista |
| På en telefon med AirPods | **inte provat** |

## 5. Risker och begränsningar

- **Det sparade ljudet spelas i ett stycke** i stället för att strömmas. Samma ljuddata, men jag har inte hört det.
  Skulle en sparad rad låta annorlunda (rad 3m, 3n) är det ett fel hos mig.
- **Två i förväg i stället för alla:** kommer meningarna mycket fortare än de läses kan den tredje hämtas senare än
  förut. Den hämtas när den första börjar spelas, så den har en hel menings tid på sig. Rad 3p prövar det.
- **Rader med användarens egna ord** (provets namn, en fråga ur provet) finns som ljud på telefonen, inte någon
  annanstans. Texten finns redan där.
- **Historik → läs upp igen** är inte ändrad. Den görs om vid varje tryck, eftersom den läser ett svar.

## 6. Nästa steg

- Aron: rad 3m–3p i `docs/test/testflight-provlista.md` när ett bygge finns på telefonen.
- Kevin: säg till om röstmodellen eller röstinställningarna i `/tts` ändras (då höjs `VoiceClipStore.version`).
- Jag skriver in main-byggets resultat i STATUS när det är klart.

## Concerns

Inga. Inget ljud från mikrofonen sparas; det som sparas är appens egen röst som läser appens egna rader.

## Tillägg 2026-12-13 01:12: main-bygget

iOS build 49040921130 på main (629df405) är grönt på första försöket: **verifierat i CI**. Oscar har granskat D329 och D330 i koden och servern för §1 i förra rapporten: håller (`reports/qa/2026-12-13-0055-oscar-elevenlabs-server.md`). Fortfarande inte provat på telefon.
