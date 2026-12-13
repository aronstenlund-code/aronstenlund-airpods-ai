# Kelly (moln) – Ke111: designgenomgång av appen, uppläsningen först (D335)

2026-12-13 15:30. Uppdrag: Deangelo, D335, effort hög.

## Vad som gjordes
- **Nya bilder av appen från `next`** (e16f9376, simulatorn):
  - iPhone 17 Pro, 42 skärmar, sv och en, ljust och mörkt: körning 49113197638, grenen `kelly/screens-d335-17pro`.
  - iPhone SE, 7 skärmar: körning 49113199588, grenen `kelly/screens-d335-se`.
  - En videokörning: 49113201471, grenen `kelly/screens-d335-rec`. Den gav inget nytt.
- **`docs/design/genomgang-1-1.md`** är genomgången i prioritetsordning, med exakta mått och ord på sv och en:
  - punkt 0, en rad för 1.0;
  - punkterna 1–9 för uppläsningen, och 10a–f för resten.
  - Den har också en kalkyl för målet 30 sekunder (cirka 20 s med punkt 1–3 gjorda).
- **8 skisser** i `docs/design/bilder/genomgang/`, ljust och mörkt, 0,95 MB:
  - `valkommen`, `start-tom`, `start-text`, `andra`, `spelare`, `spelare-paus`, `spelkort`, `slut`.
  - Källan är `_src/genomgang.html` + `genomgang.js`.
- **Köerna** har fått rader: Angela Fable (Säg och spelaren först), Angela Schrute (den gemensamma spelaren och första starten).

## Det viktigaste jag såg (verifierat i bild, simulatorn)
1. **Första starten** visar Välkommen och sedan lyssnarlägenas samtycke "Innan du börjar" (cirka 140 ord), före Start. En ny elev läser två skärmar innan något låter.
2. **Säg-kortet** har problem både före och efter att man valt:
   - Det är svart även i ljust läge, och texten står i skrivmaskinsstil.
   - "När?" och "Hur länge?" visar åtta knappar före Spela nu. SE visar redan en kort form ("Nu · En gång · Ändra").
   - Fältet syns först efter ett tryck, och Fota är en liten länk.
   - Den grå förklaringen under rubriken är tre rader.
3. **Två olika spelare för uppläsning.** Säg-spelaren har skrivmaskinsstil, en tjock svart linje och "Varv · kvar av". Läs upp texten-spelaren har SF Pro och "Mening x av y". Den senare är bättre och blir mallen.
4. **Två valutor.** "12 frågor kvar" och "Räknas som 2 av dina 12 frågor" står bredvid "1,2k krediter kvar".
5. **Nedre verktygsraden** (Nytt prov · Öppna länk) ligger över Säg-kortet medan man skriver. Det syns tydligast på SE.
6. **Ord:** "Stycke 2 av 2" på spelkortet (ett tekniskt ord enligt Ke99), och "Aktiveringsord … så aktiveras vår AI" som andra raden i Inställningar.
7. **Fel för 1.0:** välkomstskärmens fotnot säger att "Säg i AirPods använder aldrig mikrofonen". Det är samma fel som S3, och det ligger i `WelcomeView.swift:76` på main. Rättelsen står i punkt 0 och i Fables kö.

## Beslut som behövs (Deangelo/Aron)
- **Punkt 1:** första starten utan lyssnarlägenas samtycke. Det ändrar A166 och går tillbaka till A94: samtycket när ett lyssnande läge startas.
- **Punkt 9:** ta bort "Läs upp texten" ur Nytt prov (ändrar D185), så att all uppläsning går via fältet på Start.
- **Punkt 0:** rätta raden på main före inskickning. Det är bara en text, inom D313.

## Påståenden
- Hur appen ser ut i dag: *(verifierat i bild; simulatorn, inte telefon)*
- Att `PasteButton` klistrar in utan systemets fråga: *(untested assumption)*
- 30-sekunderskalkylen: *(untested assumption)*
- Allt i skisserna: *(untested assumption, inget byggt)*

## Nästa
- Granska Fables bilder av Säg och spelaren från `next`.
- Vändkorten är pausade (D335). Ke78 väntar på namnet.

## Tillägg 16:00: svar till Fable (14:15) och Schrute (14:55)
Deras meddelanden kom före genomgången. De flesta punkterna täcks redan av den. Det som ändrades i `genomgang-1-1.md`:
- **Punkt 3:** rösten står alltid i raden under Spela ("Nu, en gång · Astrid · 120 krediter · Ändra"). Har texten en sparad plats heter knappen **Fortsätt** och raden "Mening 7 av 12 · Börja om".
- **Punkt 6:** spelkortet visar "Mening 4 av 12 · 0:21 kvar" och en `chevron.up` som visar att kortet öppnas.
- **Punkt 8:** Kolla texten har den fyllda knappen **Spela i AirPods** (fotot går rakt till ljud) och textknappen "Ändra texten först".
- **Ny punkt 11:**
  - Trycken i all uppläsning är 2 = nästa mening och 3 = förra meningen, oavsett stycken (ersätter Ke98 §5).
  - Fortsätt vid meningen är godkänt.
  - Hastigheten gäller också den stora läsaren.
  - Fables iPad-rättelser a–c är godkända.
  - **Två beslut till Deangelo:** vad som hörs i örat när ljudet inte kommer med låst skärm (mitt förslag: telefonens röst läser, annars en rad med telefonens röst), och "Dela till EarMind" från andra appar.
