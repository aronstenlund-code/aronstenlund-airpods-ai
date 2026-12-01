# O112 – genomgång mot Apples riktlinjer före inskickning

Oscar Martinez (QA, moln). Uppdrag från Deangelo 18:20 och 21:50 (LANSERINGSPLAN). Inga riktiga anrop: allt är läst i koden, i Info.plist, i besluten och i `docs/appstore/`. Utgångspunkt är Kellys `granskning.md` (Ke76–Ke100), som jag inte upprepar där den stämmer.
Märkning: **[V]** verifierat i koden eller dokumenten, **[L]** verifierat live tidigare (rapport angiven), **[O]** overifierat.

## Sammanfattning
| # | Risk | Riktlinje | Nivå | Vem rättar |
|---|---|---|---|---|
| H1 | AI:n fungerar inte när granskaren provar (nyckeln går ut 3 dec, krediterna, fotoprov utan reserv, 1 500 krediter räcker inte till ett prov) | 2.1 | **hög** | Aron (nyckel, krediter), Deangelo (grind), Kevin (kontroll efteråt), Kelly (anteckningar) |
| H2 | Integritetspolicy och villkor är inte publicerade, men appen länkar till dem. Utkastet är från 17 nov | 5.1.1(i), 3.1.2 | **hög** | Kelly (uppdatera), Aron (ja och publicering) |
| H3 | Tyst väntan kan nu pågå upp till ett dygn ("Välj tid…" i morgon), inte bara en timme | 2.5.4 | **hög** | Deangelo eller Aron (beslut), Angela Schrute (gräns), Kelly (anteckningar) |
| H4 | Text, foton och ämnen går till tredjeparts-AI (ElevenLabs, Anthropic) utan upplysning eller samtycke utanför lyssnarlägena | 5.1.2(i) | **hög** | Deangelo (beslut), Kelly (text), Angela Fable eller Schrute (vy) |
| M1 | Mikrofontexten säger att mikrofonen bara används i lyssnarlägena, men Spela in använder den också | 5.1.1(iii) | medel | Angela Schrute, Kelly (orden) |
| M2 | Granskningsanteckningarna är inaktuella (10–60 min, "kortaste väntan 1 timme", saknar Skriv åt mig och Sammanfatta) | 2.1, 2.3.1 | medel | Kelly |
| M3 | Publicerade prov är användarinnehåll: rapportera finns, men kontaktuppgift saknas | 1.2 | medel | Aron (#38), Kelly |
| M4 | Åldersgräns 13+ med Rizz (flörtförslag, lyssnar på en annan person). Frågan om minderåriga är inte avgjord och står inte i TILL-ARON | 1.1, 1.3, åldersformuläret | medel | Deangelo, Aron |
| M5 | Köpen finns inte i App Store Connect och priserna är inte bestämda | 3.1.1, 2.1 | medel | Aron |
| M6 | Socialt och Rizz spelar in den andra personen, och hens samtycke hänger på att användaren berättar | 2.5.14, 5.1.1 | medel | Deangelo (beslut), Kelly (anteckningar) |
| L1 | Kodnamnet "Lumen" och svenska i engelska behörighetstexter | 2.3 | låg | Angela Schrute |
| L2 | Minsta funktion | 4.2 | låg | – |
| L3 | Krediter och veckokort (förfaller inte, gränsen och förnyelsen syns), inbjudningsbelöning | 3.1.1, 3.1.2, 3.2.2 | låg | – (Aron, om inbjudan avvisas) |
| L4 | "Säg i AirPods / Say in AirPods" som funktionsnamn (Apples varumärke) | 5.2.5 | låg | Kelly (om granskaren frågar) |
| L5 | 1.3 Barn: appen är inte i kategorin Barn. Marknadsföringen får inte rikta sig till barn under 13 | 1.3 | låg | Kelly |
| L6 | ElevenLabs-krediterna (20 % kvar): Säg går över till telefonens röst | 2.1 | låg | – (Aron håller koll) |

## Hög

### H1 – 2.1: appen måste fungera när granskaren provar
- **Anthropic-nyckeln går ut 3 december** (TILL-ARON #35). Utan den svarar alla modellvägar 503 `provider_*`. Modellkrediterna är dessutom slut (D258, K127-rapporten: "när krediterna är tillbaka"). [V i dokumenten]
- **Vad granskaren ser när modellen är nere** [V i koden]:
  - **Säg i AirPods (uppläsning):** fungerar. Uppläsningen går via ElevenLabs med telefonens röst som reserv (K124; Tobys fynd från 1 dec är rättat).
  - **Skriv åt mig och Sammanfatta:** skrivs med telefonens modell (A175), men bara på telefoner med Apple Intelligence påslaget.
  - **Komprimera:** samma reserv som ovan (`SayCompress`).
  - **Fråga och rätta i Fler lägen:** samma reserv (`OnDeviceAnswerProvider`, `AnswerGrader`).
  - **Starta prov, fota boken och provfrågor:** **ingen reserv**. Appen visar bara sin egen felrad (`DrillServices.swift:69, 564`, `ExamMaterials.swift:273`). Det är appens andra huvudfunktion och står i beskrivningen.
- **Krediter för granskaren (O101 G1, fortfarande öppen):** 1 500 krediter räcker till Säg men inte till ett prov (cirka 6 000). Välkomstkrediterna (5 000) kräver Team ID och App Attest (K130). [L: O101]
- **Åtgärd:**
  - Aron: ny nyckel och krediter före inskickning.
  - Kevin: kontrollera efteråt med testtrafik.
  - Deangelo: lägg "modellen svarar live" som grind före inskickning, inte bara före App Store.
  - Kelly: anteckningarna säger hur granskaren får krediter (välkomsten eller krediter på serversidan, inget lösenord i repot).
  - Om modellen ändå kan vara nere: låt Kelly skriva i anteckningarna att fotoprov kräver servern.

### H2 – 5.1.1(i) och 3.1.2: integritetspolicy och villkor
- `Purchases.swift:752–753` länkar till `earmind.vercel.app/villkor` och `/integritet`. På main finns inga sådana sidor i `site/`. De finns bara på grenen `kelly/ke78-integritet` (utkast 17 nov, väntar på Arons ja, TILL-ARON #30). [V]
- 3.1.2 kräver fungerande länkar till villkor och integritetspolicy i appen för ett abonnemang, och App Store Connect kräver en URL till integritetspolicyn.
- **Utkastet är äldre än** D263, D276 och D280–D290:
  - Spela in själv;
  - videoljud (stannar på telefonen);
  - Skriv åt mig och Sammanfatta via Claude;
  - telefonens modell;
  - ljudcachen för anteckningar (K125, `drill_audio/tts`, raderas aldrig enligt D178);
  - krislagret i write och summarize.
- **Åtgärd:**
  - Kelly: uppdatera Ke78 mot `granskning.md` §2 och de nya funktionerna.
  - Aron: säg ja och publicera. Supportmejl (#38).

### H3 – 2.5.4: tyst väntan med bakgrundsljud
- Aron tog risken för "Om en timme" (D281, D283): tystnad i samma ljudsession, synlig i Now Playing. **Efter D287 och D290 gäller samma väntan för valfri tid**, alltså klockslag i dag eller i morgon (`SayWhen.at`). Väljer någon 07:00 kl. 23 spelar appen tystnad i bakgrunden i åtta timmar. [V i besluten D287, D290]
- Det är precis det mönster som 2.5.4 avslår ("background services only for their intended purposes"). Det drar också batteri hela natten.
- Granskningsanteckningarna (punkt 11) säger "The shortest wait in the released app is one hour" och beskriver bara "In an hour". De stämmer alltså inte med bygget. [V]
- **Förslag (beslut för Deangelo eller Aron):**
  - Tystnad bara för en kort väntan, till exempel högst en timme.
  - En längre väntan går via påminnelsen som redan är byggd (D283, den man trycker på). Den har ingen tystnad.
  - Angela Schrute bygger gränsen, och Kelly skriver om punkt 11 till exakt det bygget gör.
- **Inget av detta är provat på telefon** (Arons prov är en grind).

### H4 – 5.1.2(i): data till tredjeparts-AI
- Sedan Apples ändring i november 2025 ska appen "clearly disclose where personal data will be shared with third parties, including with third-party AI, and obtain explicit permission before doing so".
- **I dag** [V i koden och `Localizable.xcstrings`]: ElevenLabs och Anthropic nämns bara i samtycket och inställningarna för **Fler lägen**.
- **Huvudvägarna skickar användarens innehåll utan någon upplysning i appen:**
  - Säg i AirPods: texten till ElevenLabs för uppläsning;
  - fota boken och dokument: till Claude;
  - Komprimera, Skriv åt mig och Sammanfatta: till Claude;
  - "Hur ska det låta?": till Claude.
- **Förslag:**
  - En kort rad eller ett ark en gång före första användningen av molnet, till exempel: "Texten läses upp av ElevenLabs. Frågor, Skriv åt mig och Sammanfatta görs av Claude från Anthropic. Inget sparas av dem längre än deras villkor säger." Med OK och en länk till integritetspolicyn.
  - Telefonens egen modell och Spela in själv behöver det inte.
  - Deangelo beslutar, Kelly skriver orden och Angela bygger vyn.

## Medel
- **M1 Mikrofontexten** (`NSMicrophoneUsageDescription`): "EarMind only listens after you start a listening mode …". Men mikrofonen används också av **Spela in** på Säg-skärmen (D280, D281) och av Spela in själv (D263), och granskningsanteckningarna punkt 1 och 10 säger just det. En behörighetstext som inte stämmer med användningen är ett vanligt avslag. Förslag: "EarMind uses the microphone when you record your own voice, and when you start a listening mode: then the audio is sent to a speech recognition service to become text and is not saved by EarMind." [V]
- **M2 Granskningsanteckningarna** (`granskning.md` §3) är inaktuella:
  - Punkt 1 säger "Play for 10 min" och "10–60 minutes". D284 tog bort de tiderna; nu gäller Nu och En gång, och D287 lade till valfri tid och längd.
  - Punkt 11 säger "15 or 60 minutes" och att den kortaste väntan är en timme.
  - Skriv åt mig och Sammanfatta (D280, K126) och telefonens modell för dem (A175) saknas.
  - Punkt 9 och 10 ska bara stå kvar om Arons prov går igenom.

  Kelly (Ke105). [V]
- **M3 1.2 Användarinnehåll:** prov kan publiceras för en skola och sökas av andra. "Rapportera" finns i appen (`Publishing.swift:186`) och på servern (dold efter rapporter, Aron modererar). [L: O107] 1.2 kräver också publicerade kontaktuppgifter, och supportmejl saknas (TILL-ARON #38). Det går inte att blockera en användare, men innehållet är prov och inte meddelanden, så att Aron kan dölja bör räcka. Aron (#38), Kelly (supportsidan).
- **M4 Åldersgräns 13+ och Rizz:**
  - Rizz ger flörtförslag och lyssnar på den andra personen.
  - Frågan om den andra personen kan vara minderårig (O109-2, D114) är inte avgjord.
  - Den står **inte** i `TILL-ARON.md`, fast Deangelo skrev 30 nov att den ligger där.
  - Åldersformuläret (2025) frågar om användarinnehåll, AI och suggestivt innehåll. Ärliga svar kan ge 16+, eller ett avslag om Rizz kan användas mot minderåriga.
  - Förslag: avgör frågan, eller ta bort Rizz ur den första inskickningen.
  - Deangelo och Aron.
- **M5 Köpen:** kreditpaket och veckokort ska finnas i App Store Connect och skickas in tillsammans med bygget, annars kan granskaren inte köpa (2.1). Priserna är inte bestämda (TILL-ARON #26). Aron.
- **M6 Inspelning av andra personer** (Socialt, Rizz): samtycket i appen gäller användaren, och den andra personen ska få veta det av användaren ("berätta att appen lyssnar"). Indikatorn och samtycket finns [V], men en granskare kan fråga. Förslag: i anteckningarna stå att lägena är beta, kräver samtycke och visar lyssnandet hela tiden, och att ingen ljudfil sparas. Deangelo eller Kelly.

## Låg
- **L1:** `NSContactsUsageDescription` säger "Lumen, call Mum", och `NSAppleMusicUsageDescription` "Lumen, nästa låt" (svenska i en engelsk text). Flera texter i appen säger "Lumen's server". Appen heter EarMind. Angela Schrute. [V]
- **L2, 4.2:** appen har klart mer än en webbsida eller en enda funktion: uppläsning, prov från foton, inspelning, band och lyssnarlägen. Låg risk.
- **L3, 3.1.1 och 3.1.2:**
  - Köpta krediter ligger i en saldobok utan slutdatum och förfaller alltså inte. [V `credit_ledger`, `use_purchased_credits`]
  - Veckokortet visar pris, förnyelse, uppsägning (senast 24 h före) och veckogränsen i köpraden. [V `ShopText.weeklyLine`]
  - "Obegränsat" visas bara för ägarens konto. [V]
  - Inbjudan ger 2 000 krediter när vännen har spelat en text. Det är en belöning för en handling (3.2.2 x), men vanligt och låg risk. Avvisas det är det lätt att ta bort.
- **L4, 5.2.5:** "Say in AirPods" använder Apples varumärke som funktionsnamn. Beskrivningen säger "not made by or affiliated with Apple". Låg risk. Frågar granskaren går det att byta till "Hear it in your earbuds".
- **L5, 1.3:** appen är inte i kategorin Barn, så 1.3 gäller inte. Men D280:s "så enkelt att ett barn förstår" får bara vara designmål. Butikstexten och reklamen ska vända sig till elever från 13 år.
- **L6, 2.1:** ElevenLabs har 17 603 av 90 000 krediter kvar (K59). Tar de slut läser telefonens röst (K124). Toby har provat det i simulatorn.

## Det som håller (ingen åtgärd)
- **Radera konto i appen (5.1.1(v)).** [L: O101]
- **Spårning nej, privacy manifest finns.** [V: `granskning.md` §2, punkt 7]
- **Samtycke före mikrofonen** i lyssnarlägena, med synlig lyssning och Stoppa. [V]
- **Köp verifieras på servern; ett falskt kvitto ger 422.** [L: O101]
- **Krislagret** i write och summarize, på svenska och engelska. [V och L: O111, K128-omtestet]
- **Ingen dold användning.** Uppspelningen syns alltid i Now Playing. [V `RepetitionSession`]

## Vem gör vad (förslag till Deangelo)
- **Aron:**
  - ny Anthropic-nyckel och krediter (H1);
  - ja till Ke78 och publicering (H2);
  - supportmejl (M3);
  - köp och priser i App Store Connect (M5);
  - beslut om Rizz (M4).
- **Deangelo:**
  - beslut om tyst väntan över en timme (H3);
  - upplysningen om tredjeparts-AI (H4);
  - Rizz-frågan in i TILL-ARON (M4);
  - grinden "modellen svarar live" före inskickning (H1).
- **Kelly:**
  - Ke78 uppdaterad (H2);
  - anteckningarna punkt 1, 9, 10 och 11 samt Skriv åt mig och Sammanfatta (M2, H3);
  - orden för upplysningen och mikrofontexten (H4, M1).
- **Angela Schrute:**
  - gränsen för tyst väntan (H3);
  - mikrofontexten och texterna med "Lumen" (M1, L1);
  - upplysningen (H4), med Angela Fable för vyn.
- **Kevin:** kontrollera modellvägarna live med testtrafik när nyckeln finns (H1).
