# A171 (D276, D278): Anteckningar in i Säg i AirPods

Angela Fable (moln), 2026-11-28. Beställt av Deangelo 18:03 (Aron: fokus är att lyssna på sina anteckningar).
Underlag: Kellys `docs/design/anteckningar.md` (Ke98). Uppspelningen med låst skärm är Angela Schrutes (A172).

## Vad som är gjort

1. **Fota anteckningar** står först i `+`-menyn på Säg-kortet (i stället för Fota sidor). Kameran tar flera sidor i
   följd. **Texten läses på telefonen** med Apples textigenkänning (svenska och engelska). Bilden skickas inte
   någonstans och sparas inte; inga krediter dras. Också **Välj bilder** läses nu på telefonen. (Förut gick fotona
   till servern för att läsas av modellen.)
2. **Bladet "Kolla texten"** kommer efter fotot: raden "Läst på telefonen. Bilden sparas inte.", texten i ett vanligt
   fält som går att rätta (systemets typsnitt, inte kortets), **det telefonen var osäker på understruket med prickar**,
   **Fota en sida till** och antalet sidor. **Klar** lägger texten i Säg-fältet. Hittas ingen text: "Ingen text
   hittades. Fota rakt ovanifrån i bra ljus." och **Fota igen**.
3. **Sidan blir stycken:** rader som står tätt blir ett stycke (ett ord som delats vid radslut sätts ihop), ett större
   avstånd blir en tom rad, en rubrik och varje punkt i en lista får sin egen rad.
4. **Stycken under kortet.** En text med mer än ett stycke visar **"Stycken · 6"** i ett kort under Säg-kortet (i
   stället för Senaste): varje rad har rubriken eller de första orden i fet stil och "ca 40 s". **Ett tryck spelar
   därifrån.** Ett långt tryck ger **Komprimera stycket** och **Ta bort stycket**; **Komprimera allt** står överst.
   Ångra ger hela texten tillbaka, också efter att ett enda stycke komprimerats.
5. **Hur texten delas:** en tom rad eller en rubrik börjar ett nytt stycke; en lista hålls ihop med raden före; en
   text utan tomma rader får ett stycke per rad; ett stycke över cirka 600 tecken delas där en rad slutar. Rubriker
   känns igen som `# Rubrik`, `Rubrik:`, `RUBRIK` eller en kort rad utan punkt ovanför mer text.
6. **Före Spela** säger en rad vad som händer: **"6 stycken · ett varv ca 4 min"**, och under den kostnaden som förut
   ("Kostar … Upprepningar kostar inget.").
7. **Medan det spelar** säger kortet **"Spelar i AirPods · Stycke 2 av 6"**, och stycket som läses är markerat i
   listan.
8. **En sparad text minns sina stycken** (var varje stycke börjar), så att "Stycke 2 av 6" stämmer också när texten
   spelas igen från Senaste, och texten kommer tillbaka i fältet med sina tomma rader.
9. Platshållaren i fältet: "Skriv, klistra in eller fota dina anteckningar" / "Type, paste or snap your notes".

## Avvikelser från Kellys underlag (säg till om något ska vara annorlunda)

- **Långt tryck i stället för svep** för Komprimera och Ta bort: listan ligger i Säg-kortets egen ruta, inte som
  rader i en systemlista, och där finns inget svep. Menyn vid långt tryck har samma två val.
- **Raden före Spela är två rader:** "6 stycken · ett varv ca 4 min" och kostnadsraden under, i stället för en.
  Kostnadsraden har många lägen (krediter, räcker inte, serverns svar) som jag inte ville skriva om i samma punkt.
  "Läses med telefonens röst · gratis" visas inte än (det är D270/K124:s rad).
- **Ett stycke som är en enda lång rad delas inte** (en rad är ett ljudstycke hos servern); bara stycken med flera
  rader delas.
- **Upprepa stycket, 2/3 tryck för nästa/förra stycke och raden "Tryck 2 gånger …"** väntar på A172 (spelaren är
  Angela Schrutes). Gränssnittet är skickat till henne.
- **Osäkerheten gäller en hel rad**, inte enstaka ord: Apples textigenkänning ger ett mått per rad.

## Teknik

- `Lumen/Core/Repetition/NoteParts.swift` (ny, delas med A172): `NotePart`, `NoteParts.split`, `part(ofLine:in:)`,
  `parts(lines:starts:)`, `replacing(part:with:in:)`, `seconds(chars:tempo:)`; orden i `NoteText`.
- `Lumen/Core/Repetition/NoteScan.swift` (ny): `ScannedLine`, `ScannedText`, `NoteScan.text(from:)` / `joined`,
  `NoteReading` med `VisionNoteReader` (`RecognizeTextRequest`, på telefonen) och `PretendNoteReader`
  (`-NoteScanMock 1`, bara testbyggen).
- `Lumen/Features/Repetition/NoteViews.swift` (ny): `CheckTextSheet`, `CheckedTextView` (en `UITextView` med
  prickad understrykning), `NoteCamera`, `NotePartsList`.
- `Drill.noteStarts` / `noteParts` / `noteText`; `RepetitionModel.say(…, fromLine:)`, `sayingPart`,
  `firstSentence(ofLine:in:)`, `noteReader`; `SayCompression.took(_:forPart:in:)`.
- `SayViews.swift`: menyn, bladet, listan under kortet, raden före Spela, "Stycke 2 av 6" i spelkortet.
- Bildscener: `repNotes`, `repNotesCheck`, `repNotesNothing`.

## Test

- **12 nya enhetstester** (`LumenTests/A171NotesTests.swift`), alla utan kamera och utan nät: en sidas rader blir
  stycken (rubrik, lista, delat ord, osäker rad markerad på rätt ställe); tom sida och flera sidor; en tom rad eller
  en rubrik börjar ett stycke och en lista hålls ihop; en text utan tomma rader; en ensam rubrik och märkta rubriker;
  ett för långt stycke delas vid en rad; ett stycke ersätts eller tas bort; en sparad text minns sina stycken och
  kommer tillbaka med tomma rader; uppspelning från ett stycke börjar vid dess första mening; Komprimera för ett
  stycke går att ångra till hela texten; orden på sv och en.
- **iOS build 46168444176 på min gren grön i sin helhet (enhetsbygge utan varningar, alla enhetstester, App Store-arkivet)** (verifierat i CI, Simulator).
- Bilder (Fable screens 46169619050, iPhone 17 Pro, Simulator, sv/en, ljust/mörkt): `reports/2026-11-28-a171-bilder/`
  – översikt `a171-anteckningar.jpg` (kortet med styckeraden och listan "Stycken · 3", "Kolla texten" med prickad
  understrykning där telefonen var osäker, engelska i mörkt, "Ingen text hittades"). Sidan i bilderna är den
  låtsade (`-NoteScanMock 1`); riktig textigenkänning på en fotad sida är **otestat antagande** tills Aron provat
  på telefonen (Simulatorn har ingen kamera).
- 0 ElevenLabs, inga modellanrop.

## Kevins styckeindelning på servern (K125) – inte samma sak, och tre fall skiljer sig

Kevin byggde samtidigt `POST /drill split_text` med nio fall (`testdata/notes/k125-split-cases.json`). Hans regler
**städar texten för uppläsning** (lagar meningar som brutits över rader, gör en lista till ett stycke med punkter,
tar bort skiljelinjer); mina **grupperar raderna** i stycken på telefonen, utan nät. På sex av nio fall blir antalet
stycken detsamma. Tre skiljer sig i den här versionen: en mening bruten över flera rader (S5, S6) blir hos mig ett
stycke per rad, och "---" med upprepad rubrik (S9) blir egna stycken. Jag rättar grupperingen för de fallen i en
följdpunkt (gjord, se tillägget sist). Den större frågan – ska appen skicka Kevins städade delar som ljudstycken i stället för råa rader – rör
alla tre (appen, spelaren, servern) och är Deangelos att bestämma.

## Kända brister och risker

- **Textigenkänningen är inte provad på riktiga anteckningar** (ingen kamera i Simulatorn; testerna och bilderna
  använder en låtsassida). Hur bra den läser handstil, och om styckesindelningen av en riktig sida blir rimlig, är
  **otestat antagande** tills någon fotar en sida på en telefon.
- Handskrivna anteckningar på svenska kan läsas sämre än tryckt text; därför bladet där man rättar.
- Flerspaltiga sidor läses rad för rad tvärs över spalterna.
- Uppspelning från ett stycke bygger på samma start som förut, med en annan första mening; **inte provat med ljud**.

## Farhågor

Inga nya. Kameran öppnas bara på ett tryck, bilden lämnar inte telefonen, och inget i flödet döljer vad appen gör.

## Kvar / nästa session

- A172:s delar i vyn när de finns: Upprepa stycket, raden om 2 och 3 tryck, "Fortsätt vid stycke 3".
- Raden "Läses med telefonens röst · gratis" när K124/D270 ligger på main.
- Prov på telefon: fota en sida handskrivna och en sida tryckta anteckningar.

## Tillägg 2026-11-28 19:11 – följdpunkten: stycken räknas som serverns fall (K125 S1–S8)

- **En mening som fortsätter över en radbrytning är ett stycke** (raden före slutar utan punkt, frågetecken,
  utropstecken eller kolon och nästa börjar med liten bokstav) – förut blev det ett stycke per rad (S5, S6).
- **En skiljelinje ("---", "***", "___") delar och läses inte upp:** `SaidText.isRule(_:)`; raden tas bort ur det
  som sparas och spelas.
- **Test:** Kevins fall S1–S8 i `testdata/notes/k125-split-cases.json` räknas nu lika i appen och på servern
  (nytt test i `LumenTests/A171NotesTests.swift`). **S9 skiljer sig fortfarande** (appen 2 stycken, servern 1): en
  upprepad rubrik efter en skiljelinje slår servern ihop med det förra stycket, appen låter den börja ett nytt. Jag
  har lämnat det så – i listan är det tydligare att rubriken står kvar.
- **iOS build 46171347995 på min gren grön i sin helhet (enhetsbygge utan varningar, alla enhetstester,
  App Store-arkivet)** (verifierat i CI, Simulator). 0 ElevenLabs, inga modellanrop.

## Tillägg 2026-11-30 22:40 – raden när telefonens röst läser (Ke98 §4, D270)

- När rösttjänsten är slut och telefonens egen röst läser texten i fältet står "Läses med telefonens röst · gratis" /
  "Read with the phone's voice · free" där kostnaden annars står (`say.phoneVoice`, `RepetitionModel.isReadByPhone`).
  Test i `LumenTests/A171NotesTests.swift`. Bild: `reports/2026-11-28-a171-bilder/a171-telefonens-rost.jpg`
  (scenen `repNotesPhone`, Fable screens 46174836351, Simulator).
- **iOS build 46174772422 på min gren grön i sin helhet (enhetsbygge utan varningar, alla enhetstester,
  App Store-arkivet)** (verifierat i CI). 0 ElevenLabs.
- Kortet medan det spelar säger fortfarande molnröstens namn (Tobys fynd T64); det rättas i A173.

