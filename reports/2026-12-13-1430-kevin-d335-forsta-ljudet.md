# Kevin (moln) – D335: serverns del av uppläsningen, Spela → första ljudet

2026-12-13 14:30. Gren `kevin/next-forsta-ljudet` från `next`, landad i `next`. **Inget driftsatt** (token saknas fortfarande, D327). 0 riktiga ElevenLabs-anrop och 0 modellanrop (D180): alla tester använder låtsas-ElevenLabs.

## Vad som gjordes

Uppgiften: mät hur lång tid det tar från Spela till första ljudet för en lång text och gör det snabbare, utan att ljudet låter annorlunda och utan fler ElevenLabs-tecken. Kontrollera också att en text som redan har ljud aldrig görs om.

### Vägen i dag (läst i koden, **verified in docs** = repots kod, inte mätt i drift)

1. Appen sparar texten med `save start:true`. Servern köar en fil per stycke (`seq = pos*2`) och startar kön i bakgrunden.
2. Kön (`pump`) tog tre filer i taget och väntade tills **alla tre** var klara innan den tog fler.
3. ElevenLabs gör hela stycke 0 i ett anrop (with-timestamps, inte strömmat). Tiden växer med styckets längd.
4. Filen laddas upp och markeras klar.
5. Appen frågade `status` var 3:e sekund, alltså 0–3 s extra väntan. Angela Schrute har nu 1 s medan någon väntar.
6. Sedan laddar appen ner filen och spelar den.

Första ljudet ≈ spara + kö + ElevenLabs för hela stycke 0 + uppladdning + väntan på nästa status + nedladdning.

### Ändringar (`backend/supabase/functions/`)

1. **Kön fyller på direkt** (`drill/handler.ts`, `pump`):
   - Tre platser fylls på så fort en fil är klar. Förut väntade en omgång om tre på den långsammaste.
   - Delarna efter ett långt första stycke blir därför klara medan det spelas.
   - Databasens tak (K55, `drill_settings.tts_concurrency`) och ordningen (första delen först) är oförändrade.
   - Slut på krediter stoppar kön som förut (K62).
2. **En fil som ElevenLabs har gjort görs aldrig om** på grund av lagring eller databas (`keep`):
   - Uppladdning och "klar" prövas upp till 4 gånger. Byten ligger kvar i minnet under tiden.
   - Förut ledde ett fel efter anropet till att filen gjordes om och betalades igen.
   - Ett lagringsfel tolkas inte längre som ett ElevenLabs-fel. Tidigare kunde ett "401" i lagringens felmeddelande märka filen som slut på krediter.
   - Gäller också testkön.
3. **`status` kan vänta på nästa fil** (`wait_ms`, 0–8000, frivilligt):
   - Svaret kommer så fort en fil till är klar eller misslyckad, annars när tiden gått ut.
   - Utan fältet svarar status direkt, som förut.
   - Det tar bort pollningens väntan (förut 0–3 s, nu 0–1 s med Angelas ändring) utan fler anrop.
4. **`save` med nya filer kan vänta på första filen** (`wait_ms`):
   - Med `start:true` svarar save med första delen som `done` och signerad länk, så appen slipper en `status` (Angelas förslag b).
   - Utan fältet svarar save direkt som förut (K100).
5. **/tts frågar cachen först** (`tts/handler.ts`):
   - Taket för uppslaget höjdes från 800 ms till 5 s (`TTS_CACHE_LOOKUP_MS`). Förut räknades ett långsamt uppslag av en lång sparad fil som en miss, och texten gjordes om och betalades igen.
   - Den egna sparade filen svarar så fort den hittas, utan att vänta på övningsfilens uppslag.
   - En miss svarar så fort båda uppslagen sagt nej. Taket är en säkerhetsgräns för ett lager som hänger, inte en fartgräns.
6. **Tidsloggar så att det går att mäta i drift:**
   - `drill_audio_timing` per gjord fil, med fälten `hash` (12 tecken), `seq`, `chars`, `wait_ms` (köad → tagen), `speak_ms` (ElevenLabs), `store_ms` (lagring) och `duration_ms`. Ingen text loggas.
   - `drill_audio_store_retry` och `drill_audio_store_failed`.
   - /tts: `tts_cache_lookup` (uppslag över 1 s) och `tts_cache_slow` (uppslaget gav upp).

Testvärlden för drill flyttades till `drill/testworld.ts`, så att de nya testerna kan använda den. Den har nu fel i lagring och databas, fördröjning per text och riktig sömn som val.

### Mätbart i loggarna efter driftsättning

Första ljudet för ett stycke ≈ `wait_ms + speak_ms + store_ms` för filen med lägst `seq` i drillen. Till det kommer appens nedladdning. Ett SQL-utdrag behövs inte: `drill_audio_timing` står i funktionsloggarna för `drill`. Siffror i drift saknas tills funktionerna är driftsatta (**untested assumption** att ElevenLabs-tiden dominerar för långa stycken).

## Test (låtsas-ElevenLabs, 0 riktiga anrop)

- `drill/d335_first_audio_test.ts`, 9 tester:
  - uppladdningsfel → texten görs en gång;
  - databasfel → texten görs en gång;
  - fjärde och femte delen klara före det långa första stycket;
  - `status wait_ms` svarar när filen blir klar (< 2 s), och utan `wait_ms` direkt;
  - `wait_ms` på en färdig drill svarar direkt och gör inget;
  - redan gjort ljud görs aldrig om: status, status med väntan, spara igen, start igen, ett annat konto (kostnad 0);
  - tidsloggen har sina fält och ingen text;
  - `save start:true wait_ms` svarar med första delen klar och länk.
- `tts/d335_cache_test.ts`, 6 tester:
  - taket är minst 3 s;
  - en sparad fil som tar 1,5 s att läsa spelas utan ElevenLabs, och samma för en övningsfil;
  - den sparade filen svarar trots att övningsuppslaget tar 4 s;
  - en miss svarar direkt;
  - ett uppslag som ger upp loggas och ljudet görs som förut.
- Hela sviten: **1102 passed, 0 failed** (`deno task test`). `deno task check`: 0 fel.
- K122-regressionen: **478 oförändrade, 0 ändrade**.
- Inget av detta är provat på iPhone med AirPods. Serverändringen syns där först efter driftsättning, och Angelas app behöver skicka `wait_ms`.

## Inte gjort, med skäl

- **Första meningen som egen fil (delning av långa stycken).** Det skulle ge störst vinst för en fotad sida med ett enda långt stycke (800+ tecken), men:
  - Det ändrar hur stycket visas: två delar, eller ett nytt fält så att appen visar dem som ett stycke. Det kräver Angelas visning och troligen en kolumn i `drill_items`.
  - Två ElevenLabs-anrop kan låta annorlunda vid skarven (tonfallet börjar om). Det är **untested assumption** åt båda hållen och måste lyssnas på med AirPods.
  - Delade och hela filer får olika hash. Samma text kan då göras två gånger av olika konton, alltså fler tecken totalt.

  Förslag till Deangelo, om D335 vill ha det:
  - frivilligt `split_first: true` vid save;
  - dela bara ett första stycke över ca 300 tecken, vid en meningsgräns efter ca 60–220 tecken;
  - aldrig när hela styckets ljud redan finns för något konto;
  - delarna märks så att appen visar dem som ett stycke;
  - Aron lyssnar på skarven först.
- **Oscars förslag om `claim_drill_audio`** (ett jobb som stått i `working` i över 3 minuter tas igen) är inte ändrat. Det kräver en migration. Med `keep` (punkt 2) och 60 s-taket på ElevenLabs-anropet är en dubbel tillverkning nu bara möjlig om funktionen dör mellan anropet och "klar". 10 minuter i SQL är fortfarande rimligt och kan tas med nästa migration.
- **id per begäran i /exam (D334)** blev aldrig påbörjat. Ingen gren finns. Den står pausad i kön enligt D335.

## Risker

- `wait_ms` håller en funktionsinstans öppen i upp till 8 s per anrop. Det är långt under gränsen för en Edge Function. Varje väntan läser filernas status var 0,4 s, alltså högst 20 korta läsningar.
- Cachetaket på 5 s gör att ett lager som hänger fördröjer /tts med upp till 5 s, i stället för att betala för ljudet igen. Det är medvetet: cachen först (D335). Det loggas som `tts_cache_slow`.
- Inget ändrar modell, röstinställningar eller format i /tts, så Angelas `VoiceClipStore.version` behöver inte höjas (D330).

## Samordning

- Angela Schrute (14:55):
  - appen pollar 1/s medan någon väntar;
  - appen använder filerna i save-svaret direkt;
  - appen spelar första delen så fort den är hämtad.
- Svar skickat till henne:
  - `wait_ms` på status och save;
  - förslag om en status med `wait_ms: 8000` i taget i stället för 1/s;
  - delningen väntar på beslut.

### Tillägg 14:35: Angela Schrutes svar på mina tre frågor (läst i appens kod, inget mätt)

1. **Säg i AirPods** och **Fota anteckningar** gör ett enda anrop: `/drill save` med `kind text`, `said` och `start:true`. Sedan följer `status` och nedladdning per del. **Läs upp texten** går `/exam read` → save → start → status. /tts-strömning används bara av lyssnarlägets svar, så D335 krockar inte med `/tts`.
2. Appen delar per radbrytning, utan längsta längd per del. En inklistrad paragraf eller en tät fotad sida blir därför en enda lång första del.
3. Att dela första delen i två filer kräver två items i svaret. Appen jämför sina delar med serverns per position och text, så fler items än appen skickade ses i dag som en ändrad text. Angela bygger appens sida om ett svarsformat bestäms.

Angelas alternativ, "två steg men en fil", ger inget tidigare första ljud: appen kan inte spela en fil förrän hela filen finns. Delningen kräver alltså Deangelos ja och ett gemensamt svarsformat (två items, märkta som ett stycke).

## Nästa session

- Driftsättningslistan, efter token: funktionerna `drill` och `tts` från `next` kommer med först när next slås in i main (D334: main = 1.0, bara rättningar). Inget i listan för 1.0 ändras.
- Efter driftsättning: läs `drill_audio_timing` för en lång text och skriv siffrorna i en rapport.
- Om Deangelo säger ja till delningen: gör den enligt förslaget ovan, tillsammans med Angela.
