# A183 – Samtycke till tredjeparts-AI (D299), kärnan

Angela Schrute (moln), 2026-12-02 09:51. Uppdrag: Deangelo 08:50, A183 i `prompts/queue/angela.md`. Beslut: D299
(Deangelo), D302 (mina val inom det). Kellys ord: `docs/design/upplysning-ai-och-mikrofon.md`.

## Kort

- **Byggt:** ett sparat ja eller nej (`AIConsent`), och en spärr före varje anrop som skickar innehåll till
  Anthropic eller ElevenLabs utanför lyssnarlägena.
- **Utan ja skickas inget, och det som går på telefonen fungerar:** telefonens egen modell skriver, sammanfattar
  och komprimerar; telefonens egen röst läser texten. Egen inspelning och video berörs inte.
- **Spärren är avstängd i appen tills bladet finns** (`AIConsent.isRequiredInApp = false`). Med spärren på och
  inget sätt att säga ja skulle allt som behöver servern sluta fungera. Angela Fable slår på den i samma ändring
  som bladet (A184); hon har redan byggt bladet ovanpå den här grenen (95a362eb på hennes gren). Testerna kör med spärren på.
- **Mikrofontexten** är Kellys M1-ord, på svenska och engelska.

**iOS build 46836982225 grön på grenen `angela/a183` (main + A182 + A183 + Kellys Ke107-ord), hela sviten, första körningen – verifierat i CI.** **Main-bygget 46845287692 är grönt** (86ec1f4a).

## 1. Var spärren sitter

| Det som skickas | Till | Spärren | Utan ja |
|---|---|---|---|
| Skriv åt mig, Sammanfatta, Komprimera | Anthropic | `TextShortenClient.ask` (de tre går samma väg) | Telefonens egen modell gör det, efter krislagret som förut, med raden "Skrivet med telefonens egen modell". Finns ingen modell på telefonen: raden nedan |
| Nytt prov, svar på frågor, Läs upp texten (foton, text, dokument) | Anthropic | `DrillClient`: `make`, `answers`, `answer`, `readText` | Nekas med raden nedan. Det finns ingen väg på telefonen för att göra provfrågor |
| En text som ska läsas upp (Säg med AI-röst, Starta prov) | ElevenLabs | `CloudDrillAudio`: före uppladdningen och i `startAudio` | Telefonens egen röst läser, som när rösttjänsten är slut (K124). Inget räknas |

Raden när det inte går: "Det här görs av en AI-tjänst och behöver ditt ja. Du kan spela in själv och bifoga video
utan det." (mitt förslag, byggt på Kellys rad efter Inte nu).

**Frågan ställs bara när användaren själv bad om något** (tryckte Spela, Skriv åt mig, Nytt prov). Arbete i
bakgrunden (appen följer ljud som görs, vid start) frågar aldrig; det läser bara det sparade svaret.

**Ljud som redan är på väg hämtas som förut**, också efter ett nej: då skickas inget nytt.

## 2. Gränssnittet till Angela Fable (A184)

`AppContainer.aiConsent` är en `AIConsent` (`@Observable`, på huvudtråden):

| | |
|---|---|
| `answer: AIConsent.Answer?` | `.yes`, `.no` eller `nil` (inte tillfrågad) |
| `answeredAt: Date?` | när |
| `allows: Bool` | får skickas nu |
| `set(_ answer:)` | bladets knappar och reglaget i Inställningar |
| `asker: ((AIConsent.Use) async -> Bool)?` | **bladet**: sätt den till en funktion som visar bladet och svarar `true` för Ja, `false` för Inte nu. Kärnan anropar den när något ska skickas och svaret inte är ja, väntar på svaret och sparar det |
| `AIConsent.Use` | `.voice`, `.write`, `.summarize`, `.compress`, `.newExam`: vad som är på väg att skickas, om bladet vill säga det |
| `AIConsent.isRequiredInApp` | **sätt till `true` när bladet finns.** Då börjar spärren gälla |

Två saker att veta:
- Efter Inte nu frågar kärnan igen nästa gång användaren ber om något som behöver ja. Vill Kelly ha det
  annorlunda (till exempel bara raden och en väg till Inställningar) avgör `asker` det: svara `false` utan att
  visa bladet.
- Två anrop samtidigt ger ett blad, inte två.

## 3. Mina val (D302)

1. **Utan ja går textjobben till telefonens modell** i stället för att nekas. Det är samma väg som när serverns
   modell är nere (D286), med samma krislager.
2. **Utan ja läser telefonens röst** i stället för att texten blir stum.
3. **Spärren av tills bladet finns**, se ovan.
4. **Att räkna vad en text kostar** (`cost`) och att **läsa en Word-fil eller hämta en webbsida** går till vår egen
   server och inte till någon AI-tjänst. De ligger inte bakom spärren. Säg till om de ska det.
5. **Lyssnarlägena** har sitt eget samtycke och är orörda.

## 4. Öppna frågor till Deangelo

- **Vägar som inte ligger bakom spärren** (Oscars lista 08:41): Hjälp-chatten (`/help`), Mina svar
  (`/my-answers compress`) och Provlägets `/exam` parse, hint och grade skickar också innehåll till modellen.
  Hjälp står inte i D299:s lista. Mina svar och Provläge hör till lyssnarlägena och deras samtycke, men jag har
  inte gått igenom om varje väg dit kräver det samtycket först. Säg om spärren ska sitta där också.

- **Oscars L1:** mikrofontexterna för kontakter och Apple Music säger "Lumen, call Mum" och "Lumen, nästa låt".
  Jag har bara bytt "Mina svar" till "My answers" (Kellys ord). Om väckningsordet ska stå som EarMind är en
  produktfråga, inte en stavning.

## 5. Tester

`LumenTests/A183AIConsentTests.swift`, 12 tester, skrivna före koden:

- svaret sparas, finns kvar efter omstart, kan tas tillbaka;
- där spärren inte krävs är allt tillåtet och inget frågas;
- frågan ställs en gång och svaret sparas; bakgrundsarbete frågar aldrig; utan blad skickas inget;
- Inte nu sparas, nästa försök frågar igen;
- utan ja skickas ingen textåtgärd (0 anrop), telefonens modell skriver, och utan modell sägs raden;
- med ja går textåtgärden till servern som förut;
- utan ja skickas inget material för Nytt prov (0 anrop, fyra vägar); med ja går frågan ut;
- utan ja skickas ingen text för ljud och telefonens röst läser; Spela frågar; med ja som förut;
- ljud som redan är på väg hämtas utan ja;
- orden.

| Påstående | Status |
|---|---|
| Spärren stoppar anropen och telefonens modell och röst tar över | **verifierat i CI** (iOS build 46836982225, `A183AIConsentTests` 12 av 12) |
| Bladet, reglaget i Inställningar och spärren påslagen i appen | inte byggt än (A184) |
| Telefonens riktiga modell och röst på en telefon | **oprövat antagande** |

0 ElevenLabs, inga modellanrop.

## 6. Risker

- Tills A184 är inne skickar appen som förut, utan fråga. Det är ett känt mellanläge, inte en lösning.
- Spärren sitter i klienterna. En ny väg till servern som någon bygger senare måste själv fråga `permits`.
- På en telefon utan Apple Intelligence finns ingen egen modell. Då sägs raden, och inspelning och video fungerar.

## 7. Nästa steg

Angela Fable: bladet, reglaget, och `isRequiredInApp = true`. Toby: testa när A184 är inne. Kelly: raden i §1.

## Concerns

Mellanläget i §6. Jag har valt det framför att stänga av molnfunktionerna för alla tills bladet finns.
