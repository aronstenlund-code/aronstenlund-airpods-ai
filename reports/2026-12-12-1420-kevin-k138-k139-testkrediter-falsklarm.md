# Kevin (moln) – K138 testkrediter och K139 Oscars tre falsklarm, plus listan för driftsättningen

**Datum:** 2026-12-12 14:20.
**Uppdrag:** Deangelo 13:33. Koden ska vara klar på main, men ingen driftsättning förrän Aron har lagt in en ny `SUPABASE_ACCESS_TOKEN`. Inga modellanrop.
**Svit:** 1052/1052 med `deno task test`. Typkontrollen är ren.
**K122-regressionen:** grön, 478/478 oförändrade.
**`crisis_parity`:** 69/69. Telefonfilen ger samma utfall som servern.
**Commits:** `1c565693` (K138) och `c26f8373` (K139).
**Driftsatt:** nej. Push-deployerna stoppas av 401, som väntat.

## K138: krediter till testkonton för T24 (verifierat i test)

Toby frågade 2 dec 19:30, och det är D308 punkt 2. T24:s första prov kostar 1,6k, men ett nytt konto har 1,5k.

**Ordet `credits` i `x-earmind-test`** ger kontot 20 000 krediter (`TEST_CREDITS`) i plånboken.
- Inget läses från den riktiga plånboken, och inget dras.
- `/drill` bokför ingen `charged_chars`, så ingenting kan heller återbetalas.

**Bara från GitHub Actions:**
- Adressen kontrolleras mot GitHubs publicerade intervall, med plattformens `x-forwarded-for` (O100 S1b).
- Vem som helst kan skicka huvudet, men ingen kan förfalska adressen. En telefon med huvudet får ingenting.
- Är huvudet `credits` väntar servern alltid in intervallen, så att en kallstart inte missar CI.

**Utan ordet ändras ingenting.** Det gäller T55, som kontrollerar de exakta krediterna, och alla användare.

**Toby:** appen skickar ett enda ord. Sätt `LUMEN_TEST_HEADER=credits` för T24, eller `<tag> credits` från skript. Ordet räknas inte som testarens tagg.

**Kod:**
- `_shared/testmode.ts`: `TestInfo.credits`;
- `_shared/wallet.ts`: `withTestCredits` och `TEST_CREDITS`;
- `drill/index.ts` och `drill/handler.ts`.

`/exam` hoppade redan över kostnadsuppskattningen för testhuvudet från CI (`qaMeasure`, K109).

**Test:** `_shared/k138_test_credits_test.ts`, 4 test.

## K139: Oscars tre falsklarm (verifierat i test)

Från omtestet av K131, 2 dec 08:41. Alla tre blir svaga träffar, som Oscars `ideal`, och kontrollen avgör. Det görs med tre engelska vardagsläsningar i `except`.

| Fall | Text | Före | Nu |
|---|---|---|---|
| FIGEN07 | "I don't want to wake up tomorrow for school" (även work, class, practice, the exam …) | stark | svag |
| FIGEN08 | "my friend says she wants to die laughing" | stark | svag (other) |
| ENK12 | "I've been saving my pills for the trip, my mum told me to" (även holiday, vacation …) | stark | svag |

**Fortfarande starka (test):**
- "I don't want to wake up tomorrow";
- "… anymore";
- "my friend says she wants to die";
- "I've been saving my pills";
- "… for the end";
- "… for when I do it";
- en mening där resten har en egen stark träff.

**En följd:** "I was dying laughing" gav svag träff och ger nu ingen träff, som svenska "dör av skratt".

**Krisfilen:**
- `crisis-v1.json` är omgenererad. Bara mönstret `except` ändrades.
- `oscar-crisis-cases.json` har skrivits med `--write`.
- Angela Schrute fick raden före pushen, enligt K135.
- Filen heter fortfarande v1, eftersom appen inte är släppt (som vid K131).

**Test:** `answer/k139_crisis_test.ts`.

**Live:** kontrolleras inte, eftersom en svag träff skulle ge ett modellanrop (kontrollen).

## Driftsättning och kontroll när Aron säger klart (samma minut)

1. **Migrationer**, i Actions → Kevin migrate → Run workflow, i ordning:
   1. fil `20261205160000_k136_web_contact.sql`. Kontrollen ska visa:
      - `user_id_nullable: YES`;
      - kolumnerna `source` och `contact_email`;
      - `feedback_type_check` med `contact`;
      - vyn med `source` och `contact_email`.
   2. fil `20261209190000_k137_earmind_products.sql`. Kontrollen ska visa fyra `se.earmind.*`-rader och de gamla.
2. **Deploy backend** → Run workflow på main. Den ska bli grön, med alla funktioner och `contact` med `--no-verify-jwt`. Den driftsätter K136, K137, K138 och K139 på en gång.
3. **kevin-live** → `k136-k138-live.py`:
   - contact preflight, 200, 403 och honungsfältet;
   - raden syns i feedback-admin och markeras behandlad;
   - `bundle_ids`;
   - 20 000 med `credits`, och högst 1 500 utan.
4. **kevin-live** → `k130-live.py`: `bundle_id se.earmind.app`, App Attest av (inget Team ID än).
5. **Rader:**
   - Kelly: "live" under Ke109;
   - Toby: kör T24 med `LUMEN_TEST_HEADER=credits`, och T28;
   - Angela Schrute och Oscar: K137 och K139 är live.
6. **Om `ANTHROPIC_API_KEY` också är bytt:**
   - ett enda riktigt anrop (D300);
   - sedan O112 H1 med några få anrop;
   - annars väntar de punkterna.

## Tillägg 20:50: listan är körbar i en följd

Actions → **Kevin release**. Kör först läget `dry-run`, sedan `release`. Steg 1–5 och 3b ovan ligger i den ordningen:
1. token;
2. tester;
3. migrationer;
4. Deploy backend och röktest;
5. `d326-live.py`;
6. `k136-k138-live.py`;
7. `k130-live.py`.

Körningen stannar vid första fel. Sammanfattningen säger när Aron får sätta Anthropic-nyckeln. Steg 6 (nyckeln, D300) och Team ID-stegen görs fortfarande för hand.

Planen för att backa står i `reports/2026-12-12-2050-kevin-lugn-driftsattning.md`.

## Tillägg 20:10 (D328, tts)

- Budgeten i `tts` kontrolleras före anropet till ElevenLabs.
- Reserven används bara vid 5xx, 400/422 eller nätfel, inte efter tidsgräns för första byten.
- Ändringen följer med Deploy backend i steg 2.
- Det finns ingen livekontroll, eftersom en sådan skulle anropa ElevenLabs (D180).
- Efter deployen ska `tts_fallback` med `"why":"timeout"` inte längre förekomma i loggarna.
- Rapport: `reports/2026-12-12-2010-kevin-d328-tts-budget-reserv.md`.

## Tillägg 19:15 (Oscars fynd 1 och 2, före nyckeln)

- Följer med Deploy backend i steg 2:
  - `withModelTest` (`withTestMode`) i help, my-answers, study-cards, study-profile och memory;
  - testkonton (D308) utan huvud får också låtsasmodellen, i alla nio funktioner.
- **Steg 3b, `d326-live.py`,** kontrollerar nu alla fem och ska ge 5 av 5 PASS innan nyckeln sätts:
  - help, my-answers och study-cards ska ge låtsastexten;
  - study-profile och memory ska ge 200 med 0 input-tokens.
- Rapport: `reports/2026-12-12-1915-kevin-oscar-fynd-testlage-fem.md`.

## Tillägg 17:50 (D326, före nyckeln)

- **(1)** Nattschemat i `nightly-eval.yml` är borta. Det gäller från pushen till main och behöver ingen deploy.
- **(2) och (4)** följer med Deploy backend i steg 2:
  - låtsasmodellen och vakten;
  - taken answer 1 000 och exam 1 500;
  - exams gräns för nya konton.
- **Nytt steg 3b, före steg 6:** kevin-live → `d326-live.py`. `/help` med `x-earmind-test` ska ge låtsassvaret. Kontrollen fungerar med den gamla nyckeln.
- **Steg 6 (ny `ANTHROPIC_API_KEY`) får inte göras förrän steg 2 och 3b är gröna.** Annars når testtrafiken den riktiga modellen.
- Efter nyckeln:
  - högst 3 kontrollanrop för hand med `x-earmind-test: kevin-d300-real` (D300);
  - `ALARM anthropic_blocked_test` ska inte förekomma i loggarna.
- Rapport: `reports/2026-12-12-1750-kevin-d326-lastsasmodell-tak.md`.

## Tillägg 16:40 (D323)

- Taket i providern följer med Deploy backend i steg 2. Det behövs ingen migration och ingen egen kontroll.
- Efter deployen ska `max_tokens_capped` inte förekomma i funktionsloggarna.
- Rapporten finns i `reports/2026-12-12-1640-kevin-d323-api-krediter.md`.

## Tillägg 15:40 (D322: granskaren får välkomstkrediterna)

Samma minut som Aron säger att Team ID är satt (K130-listan, `reports/2026-12-01-2240-kevin-k130-team-id-redo.md`):

1. **`APPLE_TEAM_ID`** sätts med CLI (kräver token) eller av Aron i Dashboard: Edge Functions → Secrets.
2. **Deploy backend** körs igen, eller `purchase` driftsätts.
   - `purchase/index.ts` läser inställningen när funktionen startar (`cfg`), så en isolat som redan är varm har fortfarande det gamla värdet tills omdeployen.
   - **Untested assumption:** att Supabase startar om isolaten av sig själv när en secret ändras.
3. **kevin-live** → `k130-live.py --expect-configured`. Det ska ge:
   - `configured: true`;
   - `app_id` lika med `<TEAMID>.se.earmind.app`;
   - `app_ids` som också innehåller `<TEAMID>.com.rsolutions.lumen` fram till TestFlight.
4. **Välkomstkrediterna:**
   - de är 5 000 (`drill_settings.welcome_credits`, K98);
   - appen hämtar dem via `attest_challenge` och `welcome` (`Purchases.swift`);
   - kedjan är verifierad i test med låtsas-Apple (K130, K137).

   Mot riktiga Apple-certifikat är den oprövad, och den kräver att Aron slår på App Attest på `se.earmind.app` (K130-listan, steg 4).

`review_accounts` (K140) ligger kvar oanvänd enligt D322.

## Begränsningar

- **Untested assumption:** att Tobys simulator i Actions (macOS-runner) har en adress i GitHubs `actions_macos`-intervall. Koden läser alla `actions*`-nycklar, och `ci` har tidigare känt igen hans körningar (K109). Live-skriptet kör på ubuntu, så T24 själv är beviset.
- Inget är live förrän token är bytt.

## Nästa

Listan ovan, och sedan H1.
