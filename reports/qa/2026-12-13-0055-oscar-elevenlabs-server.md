# ElevenLabs: serverns del (hash, D144, kö) och D329/D330 i appen – granskning

Oscar Martinez (QA, moln). Uppdrag från Deangelo (D313, D323). Bara kod, inga anrop. Kompletterar Angela Schrutes `reports/2026-12-12-2336-angela-elevenlabs-anrop.md` §1, som lämnade servern ogranskad.

## Servern: samma text med samma röst görs en gång *(verifierat i koden)*
- **Filnamnet:** `drill/handler.ts:365` räknar `audioHash` = SHA-256 av `["drill-audio-v1", text, model, voiceId, "mp3_44100_64"]`. Text är den talade texten, efter röstreglerna och med eventuella stiltaggar. Samma text med samma modell och röst ger samma fil.
- **En rad per fil:** `drill_audio_files.hash` är primärnyckel (`20261113200000_drills.sql:41`), och nya rader läggs in med `resolution=ignore-duplicates` (`_shared/restdb.ts`). Två prov med samma text delar alltså en rad och en fil, och kostnaden räknas bara för nya filer (`creditCost`, unika hashar).
- **Ingen dubbel generering samtidigt:** `claim_drill_audio` tar jobb under `pg_advisory_xact_lock` med `for update skip locked` och högst `tts_concurrency` (2) åt gången (`20261114010000_drill_audio_concurrency.sql`). Två arbetare kan inte ta samma hash.
- **`exam`** anropar inte ElevenLabs. Prov blir ljud först via `drill` save och start.
- **`tts` (anteckningar):** en egen cache med nyckel av text, modell, röst, format, språk och inställningar (K125). Är begäran exakt ett styckes ljud spelas styckets fil, och ingen kopia görs (`hit-drill`, K127). Budgeten kontrolleras före ElevenLabs (D328).

## Inget ljud vid sparning *(verifierat i koden)*
`drill/handler.ts:987`: `queue = queueNow || !!existing?.audio_started_at || b?.start === true || b?.defer_audio !== true`. Med `defer_audio: true` (appen skickar det vid varje sparning, enligt Angela §3) köas inget förrän användaren trycker Spela (`start`), eller om provets ljud redan har börjat.

## Små fynd (låga)
1. **Ett långsamt jobb kan göras två gånger.** Ett jobb som har stått i `working` i över 3 minuter tas igen (`claimed_at < now() - interval '3 minutes'`, högst 3 försök). Arbetar den första arbetaren fortfarande, till exempel på en lång text vid en långsam ElevenLabs, går samma text dit två gånger. Det är sällsynt. **Förslag (Kevin):** 10 minuter, eller kontrollera att filen inte redan finns innan ElevenLabs anropas igen.
2. **Servern köar ljud om `defer_audio` saknas.** Det är standard för äldre klienter och skript. Appen skickar alltid flaggan, så det är ingen risk i appen, men ett skript som sparar utan flaggan startar ljud (D180 gäller test via låtsasljud). **Förslag:** ingen åtgärd före släppet.

## Appen: D329 och D330 *(verifierat i koden)*
- **D329:** `AheadAnswer.firstSpokenSentence` är nil för en mening med radbrytning och för en källrad, så ingen röst hämtas i förväg för något som aldrig spelas så (`AnswerAhead.swift:54`).
- **D330:**
  - `Speaker` hämtar rösten för högst de två nästa meningarna (`Speaker.swift:52, 106, 243`).
  - Fasta rader och provlyssningen sparas i `VoiceClipStore`, med nyckel SHA-256 av version, röst, språk och text, högst 300 rader och 60 MB.
  - Svar och modellens egna ord går via `sayReply` och sparas aldrig (D48, D331).
  - Det finns 21 tester i `D330VoiceClipTests`.
- **Notering:** klippets nyckel innehåller inte röstmodell eller röstinställningar. Byts de på servern måste `VoiceClipStore.version` höjas (D331 punkt 5), och Kevin har noterat det i sin kö.

## Slutsats
Ingen väg på servern gör samma text med samma röst två gånger, utom det sällsynta fallet med 3 minuter. Sparning startar inget ljud. D329 och D330 håller i appen. Inget är provat på telefon, eftersom ElevenLabs inte får användas i test (D180).
