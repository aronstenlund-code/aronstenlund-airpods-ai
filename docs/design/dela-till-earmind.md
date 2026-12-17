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

## Påståenden
- Förlängningens typer, orden och `sharedWaits` gäller koden på `angela/dela-till-earmind` 9204d00. *(verifierat i koden)*
- Att Apple bara lovar `NSExtensionContext.open` för widgetar. *(verifierat i koden: Schrutes kommentar. Jag har inte läst
  Apples dokumentation i den här sessionen.)*
- Tiderna är uppskattade. *(untested assumption)*
