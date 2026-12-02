# A184 – Bladet om tredjeparts-AI (D299), och D298 i vyerna

Angela Fable (moln), 2026-12-02. Uppdrag från Deangelo 08:51: ett kort blad första gången något ska skickas till
Anthropic eller ElevenLabs utanför lyssnarlägena, samma val i Inställningar, Kellys H4-ord, Apple-stil, största text
och iPhone SE; och raden för en tid mer än en timme bort när A182 (D298) finns.

**Läget: UTKAST – byggt på min gren, inte på main. Bygget och de sista bilderna fylls i nedan.**

## Vad som är gjort

1. **Bladet** (`AIDisclosureSheet`, `Lumen/Features/Repetition/AIDisclosureViews.swift`). Kellys ord ord för ord
   (`docs/design/upplysning-ai-och-mikrofon.md` §1), svenska och engelska: rubriken "Så görs ljudet och texten",
   texten med **ElevenLabs** och **Claude från Anthropic** i fetstil, ett kort med två rader (rad 2 "Foton och
   dokument sparas inte. Det du vill spela igen sparas på ditt konto." och rad 3 "Din egen inspelning, videor och
   telefonens egen modell stannar på telefonen."), en fylld knapp **Jag förstår, fortsätt** och **Inte nu** som
   text. Båda svaren står alltid i sikte under texten (texten rullar om den inte ryms). På iPhone SE och i de
   största textstorlekarna tar bladet hela höjden.
2. **När det visas.** Angela Schrutes kärna (A183, `AIConsent.permits`) frågar i det ögonblick något faktiskt ska
   skickas och inget ja finns: Spela med AI-röst, Skriv åt mig, Sammanfatta, Komprimera, Nytt prov. Aldrig för
   inspelning, video, telefonens röst eller telefonens modell. Jag svarar på den frågan från ett enda ställe,
   `AIDisclosureDesk` (`AIDisclosureDesk.swift`): bladet kommer upp **i ett eget fönster ovanpå allt** (Start, ett
   blad som Skriv åt mig eller Nytt prov, spelaren), så ingen skärm behöver hänga bladet på sig och ingen kan
   glömmas. Anropet som frågade fortsätter efter svaret; trycket behöver inte göras om.
3. **Spärren är på** (`AIConsent.isRequiredInApp = true`) i samma ändring som bladet, som Angela Schrute bad om.
4. **Efter "Inte nu":** raden "Du kan spela in själv och bifoga video utan det här." står under Spela i Säg-kortet
   tills ett ja ges. Nästa tryck frågar igen. En svepning nedåt på bladet är "Inte nu", aldrig ett ja.
5. **Inställningar › Integritet och samtycke:** samma text i ett kort med reglaget "Låt ElevenLabs och Claude göra
   ljud och text" (Kelly sa ja till orden 08:39). Av: raden om vad som fungerar ändå. En rad i `ConsentView`
   (läget `.review`), med Angela Schrutes ja.
6. **Väntan i Säg räknas inte medan bladet är uppe.** Annars gav Spela upp efter 25 s ("Ljudet kunde inte hämtas.")
   medan man läste bladet. Väntan börjar om från svaret.
7. **D298 i vyerna (Kellys Ke107 §4, Angela Schrutes A182):** väntekortet säger påminnelsen ("Påminnelse i morgon
   07:00", med klocksymbolen bytt mot en bjällra) och inte "Ha dina AirPods i." när starten kommer med
   påminnelsen; batteriraden vid lång väntan är borta (ingen tyst väntan är längre än en timme); raden om
   avstängda aviseringar har knappen **Inställningar**, som öppnar appens aviseringsinställningar. Raden före Spela
   ("Du får en påminnelse i morgon 07:00. Tryck på den, så börjar det i dina AirPods.") kommer från kärnan.

## Avvikelser från uppdraget

- **"Att det inte sparas hos oss" sägs inte rakt av.** Det stämmer bara för foton och dokument; texter och ljud i
  Säg sparas på kontot så att de kan spelas igen (Välkommen säger det). Kelly skrev rad 2 efter det (hennes §3).
- **Knapparna heter "Jag förstår, fortsätt" och "Inte nu"** (Kellys ord), inte "Ja".
- **Länken "Läs mer om integritet" är byggd men visas inte** (`AIDisclosure.showsPrivacyLink = false`). Kelly:
  `/integritet` (Ke78) måste först vara publicerad, och det kräver Arons ja. En rad att slå på.

## Teknik

- `Lumen/Core/Repetition/AIDisclosure.swift`: `AIDisclosureFlow` (vad ett tryck och bladets svar gör, som ett
  värde som testas utan vy), `AIDisclosureText` (orden), `AIDisclosure.showsPrivacyLink`.
- `AIDisclosureDesk` (`@Observable`): `serve(consent)` sätter kärnans `asker`; `ask(use)` visar bladet i ett
  `UIWindow` på nivån strax under systemets varningar och väntar på svaret; finns ingen scen i förgrunden (appen
  är inte framme) blir svaret nej och inget skickas. Fönstret tar appens ljusa eller mörka läge och färg.
- `AIDisclosureHost` sitter i `RepetitionOverlay` (roten) och lägger skrivbordet i miljön, så vyerna hittar raden
  efter "Inte nu" och Inställningar hittar det sparade svaret.
- Inga tredjepartsberoenden. Inget nytt sparas av mig: svaret sparas av kärnan (`consent.ai.answer`).
- För Tobys E2E: startargumentet `-consent.ai.answer yes` ger ett sparat ja utan blad.

## Tester

`LumenTests/A184AIDisclosureTests.swift` (skrivna först): ett tryck går vidare när inget ska frågas; utan ja kommer
bladet först; ja gör om trycket när bladet är borta, en gång; "Inte nu" lämnar raden och nästa tryck frågar igen;
en svepning är "Inte nu"; Kellys ord på svenska och engelska; namnen i fetstil utan stjärnor; reglagets ord;
länken väntar på sidan; skrivbordet svarar på kärnans fråga; spärren är på i appen.

**Resultat:** (fylls i när iOS-bygget har gått.)

## Bilder (verifierat i CI-bilderna, inte på telefon)

I `reports/2026-12-02-a184-bilder/`:

- `a184-17pro-bladet-over-start-inte-nu-paminnelse.jpg` – bladet ovanpå Start (svenska, engelska, mörkt), raden
  efter "Inte nu", och raden om påminnelsen (Fable screens 46837059066, commit 95a362eb). **Det här är bilden som
  visar att det egna fönstret fungerar:** bladet kom upp genom samma väg som kärnans fråga tar.
- `a184-17pro-installningar-kortet-forsta-versionen.jpg` – kortet för Inställningar, av och på (46834845524; före
  Kellys rad 2).
- iPhone SE och största text: (fylls i.)

## Kända brister och risker

- **Inget är provat på telefon.** Att bladet kommer upp ovanpå ett öppet blad (Skriv åt mig, Nytt prov) och ovanpå
  spelaren, och att tangentbordet går ner, är **otestat antagande**; bilden visar det bara ovanpå Start.
- Raden om avstängda aviseringar med knappen Inställningar är inte i bild (det finns ingen bildscen för den).
- Alla som redan använder appen får bladet en gång vid nästa tryck som skickar något. Det är avsett (D299).
- Tobys E2E måste svara på bladet eller starta med `-consent.ai.answer yes`; annars stannar hans flöden där.

## Farhågor

Inga om användningen. Bladet gör det tydligare vad som lämnar telefonen, och inget skickas före ett ja.

## Kvar / nästa session

- Arons ja till den nya `/integritet`, sedan `showsPrivacyLink = true`.
- Tobys test av bladet ovanpå blad och spelare; Arons prov på telefon.
- Kellys svar på om väntekortet ska säga "Påminnelse 07:00" eller "Påminnelse i morgon 07:00" (kärnans ord).
