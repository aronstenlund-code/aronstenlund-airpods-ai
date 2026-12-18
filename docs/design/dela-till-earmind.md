# Dela till EarMind (Kelly (moln), D340, 2026-12-17)

**Målet (D335):** anteckningar i örat inom 30 sekunder. Från en annan app är Dela den snabbaste vägen: markera eller dela
→ Spela i EarMind → Spela i AirPods. Två tryck i EarMind, inget att läsa.

**Underlag:** Angela Schrutes förlängning på grenen `angela/dela-till-earmind` (9204d00): delningsbladet tar text, länkar,
pdf, Word och bilder, lägger dem i appgruppens inkorg och öppnar Start. Fables Säg på Start i `next` (D344). Inga skisser:
det som syns i appen är Start som i `repSaySimple` och Kolla texten som i `repNotesCheck` (Fables bilder 17 dec), med
de ändringar som står här. *(verifierat i koden och i bild; inget provat på telefon)*

**Vem gör vad:** Angela Schrute gör förlängningen och orden i den (del 1–2). Angela Fable gör det som syns i appen (del 3).

---

## 1. I delningsbladet
- Raden heter **"Spela i EarMind" / "Play in EarMind"** med appens ikon (systemet ritar den). Det är som Schrute har det.
- Syns för text, länkar, pdf, Word och bilder. **Inte** för video och ljud (de har egna vägar i Säg).
- Inget att välja i delningsbladet: ingen röst, ingen tid, inget fält. Allt det finns i appen.

## 2. Förlängningens egen skärm (det som syns medan det läggs över)
Bakgrund `systemGroupedBackground`, ett kort mitt på (`secondarySystemGroupedBackground`, hörn 20 pt, luft 24 pt, högst
320 pt brett), texten i `.body`, centrerad. Som Schrute har byggt det.

| Läge | sv | en |
|---|---|---|
| Arbetar (snurran visas först efter 0,5 s) | Lägger det i EarMind … | Putting it in EarMind … |
| Appen öppnades inte av sig själv | Det ligger i EarMind. Öppna appen och tryck Spela i AirPods. | It's in EarMind. Open the app and tap Play in AirPods. |
| Inget som går att läsa upp | Det här går inte att läsa upp. Dela en text, en länk, en pdf eller en bild. | This can't be read aloud. Share a text, a link, a PDF or a picture. |
| Något gick fel | Det gick inte att lägga det i EarMind. Försök igen. | It couldn't be put in EarMind. Try again. |
| Knappen | OK | OK |

- **Ändrat mot Schrutes ord:** "Sparat. Öppna EarMind och tryck Spela." blir raden ovan, eftersom knappen i appen heter
  Spela i AirPods. "Det här går inte att läsa upp i EarMind." får en mening om vad som går. "Försök igen." läggs till.
- Öppnas appen av sig själv stängs skärmen utan att något mer visas.
- **Planera för att appen inte öppnas.** Apple lovar bara att `open` fungerar från widgetar (Schrutes fråga till Aron i
  D340). Raden "Det ligger i EarMind …" måste alltså fungera som den vanliga vägen, inte som ett fel.

## 3. I appen, när det delade kommer fram (Fable)
**Text och länk** hamnar i fältet på Start, precis som om man hade klistrat in eller använt Öppna länk.
- Start visas uppifrån, tangentbordet är nere, och **Spela i AirPods** och raden under den syns utan att man rullar.
- VoiceOver flyttar till Spela i AirPods och säger "Texten från delningen ligger i fältet." / "The shared text is in
  the field."
- Ingenting spelas av sig självt: det kostar krediter, så eleven trycker själv. Kostnaden står i raden som vanligt.

**Pdf och Word** går samma väg som Lägg till fil: texten i fältet.

**Bilder** går samma väg som Fota: Kolla texten med "▶ Spela i AirPods" och "Ändra texten först" (punkt 8 i
genomgang-1-1.md). Är det flera bilder står "3 sidor" där sidantalet står i dag.

**Om fältet redan hade en text:**
- Den delade texten ersätter den. Den förra ligger kvar under Senaste.
- Under fältet står en rad i 6 sekunder, på samma plats som Ångra efter ✕ (Fables val 5):
  "Din förra text ligger i Senaste · Ångra" / "Your earlier text is in Recent · Undo". Ångra lägger tillbaka den förra.

**Om något spelar:** spelkortet står kvar och ljudet fortsätter. Fältet får det delade, och Spela i AirPods byter till
det nya när man trycker.

**Om ett prov pågår eller ett blad är öppet:** det delade väntar tills eleven är tillbaka på Start (Schrutes
`sharedWaits`). Inget hoppar fram mitt i ett prov.

**Om krediterna inte räcker:** samma som på Start i dag (raden under knappen, §12 punkt 2 i genomgang-1-1.md).

## 4. Så går det
| Steg | Tid | Läsa? |
|---|---|---|
| Markera i Anteckningar → Dela → Spela i EarMind | 3 s | Nej |
| (Öppnas inte appen: OK, öppna EarMind) | 3 s | En rad |
| Spela i AirPods | 1 s | Nej |
| Första ljudet i örat | mål under 10 s | – |
| **Totalt** | **cirka 10–17 s** | |

## 5. D353 (a): nya ord, så att inget lovar mer än som är sant (18 dec)
**Vad som är sant** *(verifierat i koden, `LumenShare/ShareReader.swift` och D353)*:
- Delningsbladet läser och skickar ingenting. Det lägger det delade i appgruppens inkorg på telefonen.
- **Text, pdf och bilder läses på telefonen** när de läggs i fältet.
- **Länkar och Word läses av vår server** när de läggs i fältet, som med fältets "+".
- Det som står i fältet skickas till servern först när eleven trycker **Spela i AirPods**, för att ljudet ska göras.

**Regel för alla ord:** säg aldrig "lämnar inte telefonen", "stannar på telefonen" eller "skickas inte" om något som delas.
Säg vad som sker, per slag. Sidan och fotot sparas inte; det är sant för alla.

| Var | sv | en |
|---|---|---|
| Raden i delningsbladet | Spela i EarMind | Play in EarMind |
| Förlängningens rad medan det läggs över | Lägger det i EarMind … | Putting it in EarMind … |
| Förlängningens rad när appen inte öppnas | Det ligger i EarMind. Öppna appen och tryck Spela i AirPods. | It's in EarMind. Open the app and tap Play in AirPods. |
| Underraden "Fil eller länk" (oförändrad) | Pdf, Word, bilder eller en webbsida. | PDF, Word, pictures or a web page. |
| Hjälprad under fältet när en länk eller ett Word-dokument lagts i fältet (en gång, 6 s, som Ångra-raden) | Länken läses av EarMinds server. | EarMind's server reads the link. |
| … för Word | Dokumentet läses av EarMinds server och sparas inte. | EarMind's server reads the document. It isn't saved. |
| Integritet, kort (appens integritetsblad och `docs/legal/integritet.md`) | **Delat till EarMind:** text, pdf och bilder läses på telefonen. En länk eller ett Word-dokument läses av vår server när du lägger det i fältet. Det som står i fältet skickas till oss först när du trycker Spela i AirPods, och foton och dokument sparas inte. | **Shared to EarMind:** text, PDFs and pictures are read on your phone. A link or a Word document is read by our server when you put it in the field. What is in the field is sent to us only when you tap Play in AirPods, and photos and documents aren't saved. |

- **Ändrat mot §2:** inget av det som stod där lovade för mycket, men hjälpraden och integritetsraden är nya.
- **Vem byter:** Angela Schrute byter orden i förlängningen och i appens integritetsblad. Angela Fable gör hjälpraden
  under fältet (samma plats och 6 sekunder som Ångra-raden; kommer Ångra-raden också visas den först).
- Jag har lagt integritetsraden i `docs/legal/integritet.md` (sv och en). Den är inte publicerad.

## 6. D353 (b): raden i örat efter 20 sekunder utan ljud
- **Vad:** när ljudet inte har kommit 20 sekunder efter Spela säger telefonens röst en kort rad i AirPods, högst en gång
  per text. Ingen ElevenLabs.
- **Ord:**
  - sv: **"Det tar lite längre tid."**
  - en: **"This is taking a little longer."**
- **Utan "…" i det som sägs.** Tre punkter läses upp som "punkt punkt punkt" eller blir en onaturlig paus. I spelaren står
  de synliga orden "Gör ljudet …" som i dag.
- **Inte om** eleven har pausat eller stoppat, eller om ljudet redan har kommit.
- **Kommer ljudet efter raden** börjar det som vanligt, utan fler ord.
- **Går det inte alls** gäller D343-raden "Ljudet gick inte att göra. Öppna EarMind." / "The sound couldn't be made.
  Open EarMind." När telefonens röst tar över (D340) säger den ingenting extra.
- **Samma röst och hastighet** som telefonens reservröst har. Ljudstyrkan är den vanliga.
- **VoiceOver:** ingen extra annons; raden hörs redan.

## 7. D353 (c): en ospelad text i Senaste
**När det händer:** en skriven text som aldrig har spelats ersätts av en delning, och ligger då kvar i Senaste så att Ångra
håller även efter en omstart (D353 punkt 4).

- **Utseende:** samma kapsel som de andra i Senaste (`Senaste` + kapslar med textens första ord), men med en liten
  **prick** (`circle.fill`, 6 pt, accentfärg) före namnet. Pricken betyder "inte spelad än".
- **Ingen ny rad, ingen ny färg, inget nytt ord i kapseln.**
- **VoiceOver:** "Fotosyntesen, inte spelad än" / "Photosynthesis, not played yet". Det är det enda nya ordet.
- **Pricken försvinner** när texten har spelats, eller när den tas ur Senaste.
- **Tryck** på kapseln lägger tillbaka texten i fältet, som för alla kapslar. Är fältet inte tomt gäller samma som för en
  delning: den nuvarande texten hamnar i Senaste, och raden "… ersatte din förra text · Ångra" visas.
- **Tryck och håll:** menyn har redan Ta bort. Inget nytt.
- **Är texten fler än tre:** den ospelade ligger kvar före de spelade, eftersom den är den enda som annars försvinner.
- **Fyra ospelade eller fler:** de äldsta ospelade ligger kvar men visas inte med prick; mer än tre får inte plats i raden.
  Detta är Angela Fables val. Säg till om du vill något annat.

## Påståenden
- Förlängningens typer, orden och `sharedWaits` gäller koden på `angela/dela-till-earmind` 9204d00. *(verifierat i koden)*
- Att Apple bara lovar `NSExtensionContext.open` för widgetar. *(verifierat i koden: Schrutes kommentar. Jag har inte läst
  Apples dokumentation i den här sessionen.)*
- Tiderna är uppskattade. *(untested assumption)*
- Att länk och Word läses av servern och text, pdf och bilder på telefonen är Deangelos D353; jag har läst `ShareReader` och den bekräftar att delningsbladet inte skickar något. Att servern läser länkar och Word har jag inte provat. *(verifierat i D353, inte provat)*
- Att AVSpeechSynthesizer läser "…" som "punkt punkt punkt" eller som en konstig paus. *(untested assumption)*
