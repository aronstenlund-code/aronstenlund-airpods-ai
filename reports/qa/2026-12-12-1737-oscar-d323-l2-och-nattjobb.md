# D323: L2 (tts-reserven) och de två nattjobben – granskning

Oscar Martinez (QA, moln). Uppdrag från Deangelo (D326). Bara kod, inga anrop. Kevins och Angela Schrutes ändringar för D326 (H1, H2, M1, M2) är **inte på main än**: `nightly-eval.yml` har fortfarande `schedule`. Jag granskar dem när de kommer.

## Nattjobben
| Jobb | Anropar en modell? | Detaljer |
|---|---|---|
| `real-users.yml` (mån 04:23 UTC) | **Nej** | `real_users.py` läser `shared_history` via REST (`/rest/v1/shared_history`, servicerollen), grupperar utan modell (Jaccard) och kör krislagret lokalt (`node … crisis_levels.mjs`). Godkännandejobbet skriver bara filer. *(verifierat i koden)* |
| `reported-cases.yml` (varje natt 02:47 UTC) | **Ja, för varje rapport** | `reported-cases.py` hämtar högst 40 rapporter (`feedback-admin`). För varje rapport ställs frågan igen till riktiga `/answer` eller Provläget (`PE.stream_answer(..., "sonnet", ...)`), och sedan bedömer **Sonnet** svaret (`PE.post(... "grade", "judge": "sonnet" ...)`). Det blir 2 modellanrop per rapport, alltså **upp till 80 per natt**. I dag finns 0 rapporter och därmed 0 anrop, men efter släppet kostar det API-krediter. *(verifierat i koden, rad 53–70)* |

**Fynd, medel: `reported-cases.yml` omfattas inte av D326 punkt 1, men gör samma sak som nattens eval.** Förslag: samma åtgärd, alltså bara `workflow_dispatch`. Rapporterna läses då för hand, eller så används ett tak, till exempel högst 5 rapporter per körning. Ägare: Kevin, med Deangelos beslut.

## L2 – `tts` *(verifierat i koden, `tts/handler.ts`)*
- **Reservmodellen:**
  - När standardmodellen inte har gett huvuden inom `TTS_FIRST_BYTE_MS` = 3 500 ms, eller svarar 5xx, 400 eller 422 eller får nätfel, avbryts den första begäran (`one.abort()`).
  - Samma text går då en gång till `eleven_flash_v2_5`.
  - Det gäller bara standardmodellen och demon (`raw.model` saknas), inte en uttryckligen vald modell.
  - En begäran som avbryts efter att ElevenLabs har börjat generera kan debiteras. Då betalas texten två gånger, men den andra gången med Flash, som kostar ungefär hälften per tecken. Värsta fallet blir alltså cirka 1,5 gånger priset per sådan begäran.
  - Att ElevenLabs debiterar en avbruten begäran är ett **antagande som inte är testat**; det kan inte prövas utan riktiga anrop (D180).
  - **Låg.**
- **Nytt fynd, låg–medel: anropet till ElevenLabs startar innan budgeten är kontrollerad.**
  - `const upstreamP = attempt();` startar anropet. Först därefter kommer `const rl = await limitsP; if (!rl.allowed) { ac.abort(); … 429 }`.
  - Det är gjort för snabbhetens skull, men det betyder att en begäran som är **över dygnsbudgeten** (15 000 tecken per konto, 100 000 totalt) ändå skickas till ElevenLabs och avbryts först efteråt.
  - Den som upprepar sådana begäranden når ElevenLabs varje gång, även om svaret blir 429. Det kan kosta när budgeten redan är slut, alltså precis när den skulle skydda.
  - **Förslag:** vänta på budgetkontrollen innan anropet startar, åtminstone när kontot är nära gränsen, eller när det föregående anropet nekades.
  - Ägare: Kevin.

## Kvar att granska (D326)
H1: eval-schemat av. H2: låtsasmodellen och vakten för `x-earmind-test`. M2: taken 1 000 och 1 500 och gränsen för nya konton i `exam`. M1: inget omförsök vid tidsgräns i `/exam` (Angela Schrute). Jag granskar när de är på main.
