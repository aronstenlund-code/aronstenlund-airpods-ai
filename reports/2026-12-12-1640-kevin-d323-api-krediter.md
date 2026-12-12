# Kevin (moln) – D323: gränser för Anthropic-anrop och spärr mot riktiga anrop i testerna

**Datum:** 2026-12-12 16:40.
**Uppdrag:** Deangelo, D323, inom D313 (inga nya funktioner).
**Regler:** inga modellanrop, 0 ElevenLabs.
**Svit:** 1059/1059 med `deno task test`. `deno task check` är ren.
**K122-regressionen:** 478/478 oförändrade.
**Driftsatt:** nej (token saknas). Steget ligger i driftsättningslistan.

## (1) Vad som finns i dag (verifierat i koden)

En installation är ett anonymt konto, och servern räknar per konto. "Per nät" betyder per hashad IP.

| Funktion | Modellanrop | Per konto och dygn | Övrigt | Största `max_tokens` |
|---|---|---|---|---|
| `/answer` | svar, kontrollanrop, kris | 400 svar (20/min), 20 webbsvar, 300 kommandon | totalt 5 000/dygn; 1 500 per nät; nya konton 40/h första 10 min | 1 100 (text), studie 800, sök 680, plus längd som användaren ber om, högst 600 ord ≈ 2 000 |
| `/exam` | prov, läsning, skriv/sammanfatta, kris | 300 vägda enheter (12/min; ett prov väger 4) | totalt 8 000; 3 000 per nät; uppladdning 200/dygn; krediterna betalar ljudet | 8 000 (+6 000 vid tänkande) |
| `/drill` | stiltaggar (Haiku) för nytt ljud | 60 000 tecken nytt ljud (`drill_tts`) | totalt 600 000 tecken; import 50 och 200; krediterna | 4 000 |
| `/help` | hjälpchatten | 200 (10/min), prova 20 | totalt 200 000 | i handlern |
| `/memory` | minnen | 300 (10/min) | totalt 10 000; per nät | 220 |
| `/my-answers` | Mina svar | 200 (10/min) | totalt 6 000; per nät | 1 200 |
| `/study-cards` | kort | 40 (4/min) | totalt 3 000; per nät | 1 400 |
| `/study-profile` | profil | 60 (6/min) | totalt 5 000; per nät | 1 200 |
| `/provlage-eval` | evalen (svar, bedömning) | 700 + 700 | totalt 2 500 och 1 500; 1 500 per nät | 1 200 |
| `anthtest`, `evallab` | inga | – | 410-stubbar sedan 7 nov | – |

**Slutsats:** ingen funktion saknar gräns per installation och dygn eller totalt dygnstak. Varje anrop har `max_tokens`, eftersom typen kräver det. Värden som räknas från indata är begränsade av funktionernas egna gränser för indata.

**Det som läggs till, som extra skydd mot buggar:** ett hårt tak i själva providern (`answer/llm/anthropic.ts`).
- `MAX_OUTPUT_TOKENS = 8 000`, det största som någon funktion använder i dag. Tänkande får sina fasta 6 000 ovanpå.
- En summa som blir större, `NaN` eller negativ skickas aldrig. Den kapas, och servern loggar `max_tokens_capped`.
- Inget anrop ändras i dag. Regressionen och `k122-prompts` är oförändrade.

**Test:** `answer/d323_max_tokens_test.ts`, mot låtsas-Anthropic med injicerad fetch.

## (2) Spärren i testerna (verifierat)

`deno task test`, som är det deploy-backend kör, tillät redan bara nätverk till `127.0.0.1` och `localhost`. Nu finns också `_shared/d323_no_real_calls_test.ts`:
- Det failar om testkörningen har nätverksbehörighet till:
  - `api.anthropic.com`;
  - `api.elevenlabs.io`;
  - `api.us.elevenlabs.io`;
  - `api.eu.residency.elevenlabs.io`.
- Det failar om testkommandot i `deno.json` får `-A`, ett öppet `--allow-net` eller en annan värd än localhost.

**Prövat:** med `deno task test` går det igenom. Med `deno test -A` failar det, som avsett. Ett test som glömmer sin låtsas-provider stoppas alltså av behörigheten, i stället för att använda krediter. Ingen riktig förfrågan görs i testet.

## Driftsättningslistan (tillägg i `reports/2026-12-12-1420-kevin-k138-k139-testkrediter-falsklarm.md`)

Taket följer med Deploy backend i steg 2, och det behövs ingen migration.

Efter deployen: `max_tokens_capped` ska inte förekomma i funktionsloggen. Om det dyker upp betyder det att en anropare räknar fel. Felet syns då i loggen, men kostar inte mer än taket.

## Begränsningar

- Gränserna är räknade per konto. En användare som installerar om får ett nytt konto. Mot det skyddar gränserna per nät, de totala dygnstaken och kraven på nya konton i `/answer`.
- Det finns inget budgettak i kronor på serversidan. Det sätts hos Anthropic (Console → Limits), vilket är Arons sak och inte en kodändring.
