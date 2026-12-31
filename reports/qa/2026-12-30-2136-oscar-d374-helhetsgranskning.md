# Oscar (moln) 2026-12-30 21:36: helhetsgranskning av `next` mot `main` inför 1.1 (D374)

**Granskat:** `next` 28af457f mot `main` (325 filer). Säkerhet, integritet, samtycke (D358, D370, D373), vad som skickas till ElevenLabs och Anthropic och vad texterna säger (punkt 38, 62), nycklar, D180/D323.

**Metod:** läst i koden och sökt i trädet och historiken. Inga anrop till modeller eller ElevenLabs, inget kört, inget på telefon. Allt nedan: **verified in code** om inget annat står. iOS build på 28af457f pågick när rapporten skrevs.

## Fynd

### Hög
**H1. En delad inskannad pdf skickas som sidbilder till servern och Claude, fast texterna säger att pdf läses på telefonen.** Ägare: Angela Schrute (beteende) eller Fable/Kelly (ord).
- Kedjan: delningen placeras → `SayViews` rad 2194 `addFile` → `DocumentText.read` ger "ingen text" → `ExamMaterials.pages(from:)` → `readPages` → `model.readText` → `/exam read` (Anthropic). Upp till 40 sidor.
- Det sker direkt när appen tar emot delningen, utan tryck på Spela. Samtyckesspärren (`DrillClient.allowed`) gäller, men har eleven sagt ja en gång skickas det utan fråga.
- Raden "läses av EarMinds server" sätts inte på den här vägen (bara för länk och Word).
- Säger emot: `AIDisclosureText.sharedToEarMind` ("text, pdf och bilder läses på telefonen … skickas till oss först när du trycker Spela i AirPods") och `docs/legal/integritet.md` rad 25.
- Samma väg finns för en inskannad pdf via **Bifoga fil** i Säg.
- Förslag: rendera sidorna till `noteCheck` (läses på telefonen, som bilder), eller säg i båda texterna att en inskannad pdf läses av servern och visa raden. Det första håller löftet.

### Medel
**M1. Integritetssidan måste vara publicerad och stämma före inskickning.** Ägare: Deangelo/Kelly. Appen länkar till `https://earmind.vercel.app/integritet` (Inställningar/butiken). `AIDisclosure.showsPrivacyLink` är `false`, så AI-bladet saknar länk. `docs/appstore/connect-lista.md` säger "inte publicerad". `site/` på `next` har ingen `integritet.html`. **Ännu inte verifierat** om sidan ligger live: nätet härifrån når den inte.

### Låg
- **L1.** Den långa AI-texten i Inställningar (`AIDisclosureText.body`) nämner inte Komprimera och inte dokument ("texten, eller bilden du fotar"). AI-bladet (`sheetLine`) är rätt. Ägare: Kelly.
- **L2.** "Data och integritet" (`DataPrivacySheet`) säger "AI-leverantör" och "röstleverantör" utan namn och tar inte upp hjälpchatten eller Mina svar. 5.1.2(i) bärs av AI-bladet, som namnger båda. Ägare: Kelly.
- **L3.** D373: widgeten är borta ur listan, men `StartQuizIntent` ("Förhör mig") finns kvar i appen och kan sannolikt väljas i Genvägar. Mikrofonen kräver ändå samtycke. **Ej verifierat** i Genvägar. Ägare: Schrute.
- **L4.** `_shared/testmode.ts` säger att `ci-ranges.yml` skriver GitHubs IP-lista dagligen. Filen finns inte. Listan sparas bara när funktionen själv lyckas hämta den, så skyddet "CI = test" kan bli gammalt. Testhuvudet och de andra skälen gäller ändå. Ägare: Kevin.
- **L5.** `project.yml` står kvar på 1.0.0 (app och tillägg). D374 steg 2. Ägare: Schrute.
- **L6.** Mina tre fynd från 25 dec (`2026-12-25-1048-oscar-d365-d366-vyer.md`) ser kvar ut i koden: "läses av servern" efter avkortning/Försök igen, gammal stegknapp efter Skriv åt mig, kompakta spelaren. Ägare: Fable.

## Håller
- **Nycklar:** inga hemliga nycklar i trädet eller i `main..next`. Träffarna är testattrapper. Appen har bara Supabase publishable key, som är publik.
- **Samtycke, mikrofon (D358):** `startListening`, `startHandsFree`, `resume` och Sov (`mayListen`) kräver samtycket. Ny mikrofonväg har inte tillkommit. ExamWidget borttagen (D373).
- **Samtycke, AI (D299, D369):** spärr före Claude (nytt prov och läsning, hjälp, Skriv åt mig/Sammanfatta/Komprimera, Mina svar) och före ElevenLabs (`staysOnPhone`, också bakgrundssynken). Utan ja läser telefonens röst. Word-filer och länkar går bara till egna servern.
- **AI-bladet (punkt 17, 20, D370):** nämner ElevenLabs, Claude, text, foton och dokument. Godkänt.
- **Punkt 38:** Säg, Skriv åt mig, Sammanfatta och Komprimera står med i "Data och integritet".
- **Punkt 62:** kameratexten (sv/en) stämmer: Fota i Säg läses på telefonen (`NoteCheck`), i prov skickas bilden en gång.
- **D180/D323:** nattliga körningar utan `ja-D323` kör bara T75 och T77, båda med testhuvud. Ljudkedjan (`apptest-chain`) är avstängd med `exit 1`. Testhuvudet skickas bara i Debug. Servern ser dessutom Actions-anrop som test.
- **Loggar:** nya `.public`-rader har antal, id och felbeskrivningar, ingen elevtext.
- **Server:** ny migration lägger bara till kolumner; D341 (dela första stycket) är av som förval.

## Inte granskat
Vyernas utseende, köpflödet (oförändrat i servern), nya serverkodens beteende i drift, telefon. Repot är publikt, så den här rapporten är läsbar för alla.
