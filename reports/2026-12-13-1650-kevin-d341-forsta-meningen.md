# Kevin (moln) – D341: första meningen som egen fil, bakom en flagga

2026-12-13 16:50. Gren `kevin/next-forsta-meningen` från `next`, landad i `next`. **Inget är driftsatt** och flaggan är av. 0 riktiga ElevenLabs-anrop: alla tester går mot låtsas-ElevenLabs (D180).

## Vad som gjordes

Deangelos ja (D341) gällde mitt förslag från D335. När ett stycke är långt kommer första ljudet först när ElevenLabs har gjort hela stycket. Nu kan servern göra styckets första meningar till en egen kort fil och resten till en andra fil.

### Regler (`drill/text.ts` `splitFirst`, `drill/handler.ts`)

- **När delningen sker.** Alla fyra villkor måste gälla:
  - Appen ber om det med `"split_first": true` i `save`.
  - Serverns flagga är på (`DRILL_SPLIT_FIRST`, se nedan).
  - Det gäller bara texter (`kind text`).
  - Det gäller bara första stycket (`para`), på position 0 eller på position 1 efter en rubrik.
- **Var den delar.** Stycket måste vara minst 300 tecken. Delningen sker vid en meningsgräns, så att första delen blir 60–220 tecken med hela meningar. Är första meningen ensam över 220 tecken delas stycket inte.
  - De två delarnas meningar är exakt styckets meningar. Stämmer meningsdelningen inte delas stycket inte.
- **Aldrig när ljud redan finns.** Om hela styckets ljud redan finns eller står i kön, för vilket konto som helst, delas det inte. Då spelas den befintliga filen och inga nya tecken går åt.
- **Märkning.** Andra delen får `continues: true`: den hör till samma stycke som delen före. Den sparas i `drill_items.continues` och skickas i `get`, `status`, `save` och `start`. Den följer också med när någon importerar en kopia.
  - Appen kan skicka tillbaka märkningen. Den behålls bara på ett stycke direkt efter ett stycke.
- **Spara igen.**
  - Skickas de två delarna som de kom blir allt som förut.
  - Skickas det hopslagna stycket med `split_first` delas det likadant: samma filer, och resten behåller sitt id.
  - Skickas stycket hopslaget utan `split_first` blir det ett stycke igen, med en egen hel fil.
- **Tecken.** De två filerna har tillsammans högst lika många tecken som hela stycket (testat). Kostnaden i krediter är de visade tecknen, som förut.
- **Ordning.** Första delen får `seq` 0 och resten `seq` 2. Kön (K141) tar den korta filen först.

### Texten före och efter skarven (`previous_text` / `next_text`)

- **Dokumentationen.** elevenlabs.io går inte att nå från den här sessionen (nätverksregeln). Jag läste därför ElevenLabs officiella Python-SDK på GitHub, som är genererad från deras API-referens (`elevenlabs/elevenlabs-python`, `src/elevenlabs/text_to_speech/client.py`, läst 2026-12-13).
  - Där är `previous_text` och `next_text` fält i anropet `/v1/text-to-speech/{voice_id}/with-timestamps`, som drill använder: "The text that came before the text of the current request. Can be used to improve the speech's continuity when concatenating together multiple generations…" (**verified in docs**, SDK:n).
  - Referensen säger inget om vilka modeller som stöds och inget om huruvida tecknen räknas. Båda är **untested assumption**.
- **Vad som skickas.**
  - Första filen får `next_text`: första meningen av resten, högst 220 tecken.
  - Andra filen får `previous_text`: första delen, högst 220 tecken.
  - Med v3 och v4 skickas ingenting, eftersom referensen inte säger att det fungerar där. Standardmodellen är Multilingual v2.
- **Räknas tecknen?** Det mäts i första riktiga körningen: drill sparar ElevenLabs `character-cost` per fil (`drill_audio_files.credits`). Är den större än filens `chars` räknas texten runt skarven. Det är Arons egen användning, så det är tillåtet (D180).
- **Hash.** Filens hash bygger inte på texten runt skarven. En fil med samma text återanvänds därför som förut (D144), även om den gjordes med eller utan omgivande text.

### Flaggan `DRILL_SPLIT_FIRST` (miljövariabel för `drill`)

| Värde | Delas för |
|---|---|
| saknas eller annat | ingen; `split_first` ignoreras (standard) |
| `admins` | bara konton i `credit_admins` (Aron, K93), så att han kan lyssna först |
| `on` | alla |

### Databas (ny migration, bara i `next`)

- Migrationen `backend/supabase/migrations/20261213170000_k142_split_first.sql`:
  - `drill_items.continues boolean not null default false`;
  - `drill_audio_files.context_prev` och `drill_audio_files.context_next` (text, högst 400 tecken).
- Ändringen lägger bara till kolumner med säkra standardvärden.
- Koden skriver `continues` bara när en drill har eller har haft ett delat stycke, och `context_*` bara när en fil har sådan text. Utan delning skriver koden alltså inget nytt, så att `next` kan driftsättas före migrationen utan fel.
- Med delning har varje rad nyckeln, eftersom PostgREST kräver samma nycklar i alla rader. Ett gammalt `true` skrivs då över.
- Kontroll: `scripts/kevin-migrate/checks/20261213170000.sql`. Backa: `scripts/kevin-release/rollback/20261213170000.sql`, som vägrar om ett delat stycke finns.
- Den står inte i `RELEASE_MIGRATIONS` för 1.0. Den följer med 1.1.

## Svarsformat (samordnat med Angela Schrute)

Förslaget skickades till Angela 16:20:

- svaret ger två items i följd;
- positionerna räknas om 0, 1, 2 …;
- första delen behåller styckets id; andra delen får ett nytt id och `continues: true`;
- var del har egen `audio.text` och egna `sentences`.

**Tillägg 2026-12-17:** Angela Schrute sa ja till formatet som det står. Hon bygger visningen och uppläsningen av `continues` (ett stycke, läses i följd, Fortsätt på meningens ord) efter D340 (3), och har lagt en rad i sin kö. Appen skickar inte `split_first` förrän hon har byggt sin sida, så servern ändrar ingenting i appen nu.

## Test

- `drill/d341_split_first_test.ts`, 14 tester, alla med låtsas-ElevenLabs:
  - var delningen sker och att inga tecken tappas;
  - ingen delning för kort stycke, rubrik eller lång första mening;
  - flaggan av ändrar inget, och utan `split_first` delas inget;
  - två delar med rätt positioner, meningar och tider, och `continues` i databasen;
  - inte fler tecken än hela stycket;
  - texten före och efter skarven till rätt fil;
  - ingen delning när hela ljudet finns;
  - spara igen på båda sätten och Starta prov ger samma filer och id, och inget görs om;
  - hopslaget utan `split_first` ger ett stycke, och alla rader säger `continues`;
  - `continues` behålls bara efter ett stycke;
  - efter en rubrik delas stycket, men inte ett långt stycke längre ner;
  - `previous_text`/`next_text` för v2 med tak, aldrig för v3/v4;
  - läget `admins` delar bara för Aron.
- Hela sviten: **1116 passed, 0 failed**. `deno task check`: 0 fel. K122: **478 oförändrade, 0 ändrade**.
- Ljudet vid skarven är inte hört av någon. Raden står i telefonlistan:
  - `docs/test/testflight-provlista.md` 9ä, "Fota en tät sida, tryck Spela: hörs en skarv efter första meningen?"

## Risker

- **Skarven kan höras** (**untested assumption** åt båda hållen). Därför är flaggan av, och `admins` finns för Arons provlyssning.
- **Tecknen runt skarven kan räknas.** Det är högst cirka 220 + 220 tecken per delat stycke. Det mäts med `character-cost` innan flaggan går till `on`.
- **Delad och hel text har olika filer.** Om ett konto har delat ett stycke och ett annat sparar samma stycke hopslaget utan `split_first`, görs hela filen en gång till. Vägen åt andra hållet är skyddad: ett stycke som redan har hela ljudet delas aldrig.

## Nästa steg

1. Angela svarar om formatet och bygger appens sida (skickar `split_first`, visar `continues` som ett stycke).
2. Efter driftsättningen av 1.1:
   - Kevin sätter `DRILL_SPLIT_FIRST=admins`;
   - Aron gör rad 9ä;
   - Kevin läser `character-cost` för de två filerna.
3. Låter det som en uppläsning och räknas tecknen inte extra: `DRILL_SPLIT_FIRST=on` efter Deangelos ja.
