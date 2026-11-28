# Kevin (moln): K125, billigare och bättre uppläsning av anteckningar (D276), och Oscars O110

**Datum:** 2026-11-28 18:40.
**Uppdrag:** Deangelo 18:05, punkt K125. Oscars O110 F1–F5 tog jag också, eftersom de hör till K125 punkt 3 och D276 (Komprimera).
**Regler:** inga riktiga modellanrop, 0 ElevenLabs.
**Svit:** 988/988 med `deno task test`.
**Oscars regressionssvit (334 fall):** körd efter varje rättning. Varje ändrat fall är granskat för sig, och baslinjen är uppdaterad bara för avsiktliga ändringar.
**Driftsatt:** deploy 403–406 är gröna; 407 (Komprimera) kördes när rapporten skrevs.

## (1) `/tts` läser aldrig samma sak två gånger hos ElevenLabs (verifierat i test med låtsas-ElevenLabs)

**Nyckel och lagring:**
- En begäran med `cache: true` (från anteckningarna) sparas under en SHA-256-nyckel. Nyckeln bygger på det rösten faktiskt får, alltså texten efter `pronounce`, plus modell, röst, format, språk och röstinställningar. Hastigheten ingår, och ordningen på inställningarna spelar ingen roll.
- Filen sparas i den befintliga bucketen `drill_audio` under `tts/xx/<nyckel>.mp3`.

**Samma begäran igen:**
- Den sparade filen spelas, med huvudet `x-tts-cache: hit`.
- Inget anrop görs till ElevenLabs, och inga tecken räknas mot användarens gränser. Användningsraden säger `status: cached`, `chars: 0`.

**En ny fil:**
- Ljudet strömmar till appen som förut.
- En kopia sparas i bakgrunden (`waitUntil`), men bara om strömmen blev hel. Ett fel, en avbruten ström eller en fil över 5 MB sparas aldrig.
- Ljud från reservmodellen sparas inte under nyckeln för huvudmodellen.

**Lagringen svarar inte i tid:** efter 800 ms räknas det som en miss, aldrig som en väntan. Det gäller både en långsam och en trasig lagring.

**Det som aldrig sparas:**
- **Live-svar** (inget `cache`) sparas aldrig, och ElevenLabs behåller dem inte heller (D48).
- **Demon** sparas aldrig.
- **PCM** sparas inte, eftersom bucketen bara tar `audio/mpeg`. PCM strömmar som förut.

**Inte verifierat live:** jag har inte provat cachen mot den riktiga lagringen. Det första anropet skulle kosta ElevenLabs-krediter (D180), och testtrafik når aldrig ElevenLabs. **Untested assumption:** att Supabase Storage svarar på GET och POST som i `drill/index.ts`. Koden är samma mönster som där.

**Säg i AirPods sparar redan ljudet:** anteckningar som sparas som textprov (`/drill save`, `kind: text`) har sedan K70/D144 en fil per stycke med hash-namn. Krediter dras bara för nya filer (D213). Hit hör både vanliga prov och textprov.

## (2) Stycken på servern som i appen (verifierat i test, live-kontroll körd)

`drill/notes.ts` och `POST /drill {"action":"split_text","text"}` ger `{parts, chars, truncated, rules: 1}`:
- ingen modell, inga krediter, inget sparas;
- reglerna, nummer 1–9, står i filen;
- de delas med appen (A171) i `testdata/notes/k125-split-cases.json`, med 9 fall S1–S9: rubriker, `#`-rubriker, punktlistor, numrerade listor, rader som bröts av fotot, avstavning, Windows-radbrytningar, linjer och dubbla rubriker.

**Vad delningen gör:**
- En punkt- eller numrerad lista är ett stycke, med en mening per punkt.
- Raden före en lista som slutar med ":" blir rubrik.
- Numren står kvar som "1.", så att rösten säger dem.
- Är ett stycke längre än 1 500 tecken delas det vid meningsslut.

**Ändringar läses om bara där de görs:** en ändring i ett stycke ändrar bara det styckets text. Övriga stycken behåller sin hash och läses inte om (test).

**Live:** `scripts/k125-live.py` (kevin-live.yml) kör de 9 fallen mot servern.

## (3) `voiceText` för anteckningar: röstregler version 6 (verifierat i test och återspelning)

- Nya prov får version 6.
- Prov med version 5 eller äldre läses exakt som förut, så deras ljud-hash står kvar och inget görs om eller räknas om (test).
- Version 6 körs först, innan listmärken tas bort och siffror blir ord.

### Det version 6 gör

**Radbrytning och listor:**
- En rad utan skiljetecken som följs av versal, siffra eller listpunkt avslutar en mening.
- En rad som fortsätter med gemen är en mening som bröts, och den lagas, också vid avstavning.
- Glos- och formelrader står för sig: "abundant, riklig."

**Numrering:**
- En numrerad rad säger sitt nummer: "Ett, Skotten i Sarajevo …" och "One, …".
- Numrering inne i löptext säger inget nummer, som förut (K75).
- "kap. 3." och "v. 14." läses inte som numrering.

**Förkortningar:**
- Svenska:
  - "så kallad" och "så kallat";
  - "framför allt", "före detta", "Exempel", "tabell", "telefon", "adress";
  - "respektive", "klockan", "Nummer";
  - "med" för "m.", "eller" för "el.", "mot" för "vs", "vecka" för "v.";
  - månaderna;
  - "efter Kristus." behåller punkten före en ny mening.
- Engelska: "figure", "page" och "pages", "Number", "Chapter", "BC" och "AD", "circa", månaderna.

**Formler:**
- "6CO₂ + 6H₂O → C₆H₁₂O₆ + 6O₂" blir "sex koldioxid plus sex vatten ger glukos plus sex syre".
- HCl läses likadant i hela texten.
- "E = mc²" blir "m c i kvadrat" och "y₂" blir "y två".

**Tecken och enheter:**
- "g/mol" blir "gram per mol" och "slag/min" blir "slag per minut".
- "−" blir "minus".
- "⇒", "->" och "=>" läses som pilar.
- "(1, 2)" blir "ett, två" och "3:1" blir "tre till ett".
- "π" blir "pi".

**Svenska "in" före ett årtal är svenska:** "USA in 1917" blir "nittonhundrasjutton". K2:s engelska årtalsregel gäller fortfarande engelsk text.

**"en" räknas som engelska** i version 6. Oscars sele skickade "en", och då gjorde den engelska vägen nästan ingenting.

**Regression:** 32 av Oscars O110-röstfall och TT4 ändrades, alla till det bättre; jag har granskat dem ett och ett. TT3 ("kap. 3. pH 7") blev fel i ett tidigare steg, rättades och har nu ett eget test.

### Inte gjort

- **"nittio nio":** årtal delas fortfarande, med ett mellanslag, för x9-tal. Det är Arons K115/D253 och ändras inte av mig.
- **OCR-fel:** de rättas i Komprimera (F3), inte i rösten.
- **Rotuttryck med parentes** i M1, "roten ur (. P delat med två …", är fortfarande klumpiga.
- **Liten och stor bokstav** i "n = m/M" skiljs inte åt.

## O110 F1–F4: Komprimera (verifierat i test och återspelning)

- **F1, kort text:**
  - Prompten säger nu att redan korta anteckningar behåller ungefär sin längd och bara görs om till meningar.
  - Svaret har `shorter: true/false`. 28 av Oscars 30 får false, vilket stämmer med hans fynd.
- **F2, avklippt svar:**
  - Ett svar som klipptes vid taket slutar vid sista hela meningen och har `truncated: true`.
  - Taket räcker för ett svar som är 1,5 gånger texten. Det kostar inte mer, eftersom bara skrivna token betalas.
  - Anthropic-strömmen skickar nu `stopReason`.
- **F3, OCR i prompten:** uppenbara läsfel från fotot rättas, utan att ett faktum ändras.
- **F4, formler:** formler, enheter och symboler står kvar som de är skrivna, och röstreglerna läser dem.
- **Regression:** bara det nya fältet `shorter` tillkom.
- **Oscar:** hans C-svar är spelade mot den gamla prompten, så de behöver spelas om.

## Konflikter och frågor

- **K125 ber om "städning så att lagringen inte växer fritt (K59)", men D178 (Aron) säger att gammalt ljud aldrig raderas.** Jag har inte byggt någon radering.
  - Det som begränsar tillväxten: bara anteckningar sparas, och ingenting annat via `/tts`. Bara hela filer, bara MP3 och högst 5 MB per fil.
  - Lagringen bevakas varje morgon som förut (K59). Statistiken räknar hela bucketen, alltså också `tts/`.
  - **Fråga till Deangelo eller Aron:** gäller D178 också sparat `/tts`-ljud för anteckningar, eller ska det få en städregel?
- **PCM sparas inte.** Om appen läser anteckningar via `/tts` som PCM behöver bucketen tillåta `audio/L16`, vilket kräver en migration. Jag gör den om Deangelo vill.
- **O109-2** (Rizz och minderåriga) väntar fortfarande på Arons ja.

## Nästa

- **Angela Fable (A171):** spegla delningsreglerna mot `testdata/notes/k125-split-cases.json`, eller använd `/drill split_text`. Komprimera svarar nu `shorter` och `truncated`.
- **Angela Schrute (A172):** när anteckningar läses via `/tts`, skicka `cache: true` och ett MP3-format.
- **Oscar:**
  - Omtest av hela K125.
  - Spela om C-fallen mot den nya Komprimera-prompten.
  - Lägg till S1–S9 och split_text i sviten.
