# D326: testläget i de fem funktionerna (Kevins 8def23d4) – granskning

Oscar Martinez (QA, moln). Bara kod och tester, inga riktiga anrop. **Inte driftsatt**, eftersom token behöver bytas.

## Håller *(verifierat i koden och testerna)*
- **Fynd 1 (medel) är rättat.**
  - `help`, `my-answers`, `study-cards`, `study-profile` och `memory` startas nu med `withModelTest`, som är `withCors(withTestMode(...))` (`_shared/cors.ts:91`).
  - Testbegäran känns igen även där, så låtsasmodellen och vakten gäller för alla funktioner med modell.
- **Fynd 2 (låg) är rättat.**
  - `blockedTest` räknar nu också ett **testkonto utan huvudet** (`reason === "account"`, D308) som test (`answer/llm/fake.ts:32`).
  - Bara `kevin-d300-real` och `live-eval-real` når den riktiga modellen.
- **Testerna:** `o_d326_five_test.ts` och `d326_fake_model_test.ts` ger **22 av 22** i min körning, med nät bara till localhost. Varje funktion prövas i tre fall:
  - en begäran med testhuvudet når aldrig Anthropic;
  - ett testkonto utan huvudet når aldrig Anthropic;
  - en vanlig användare når fortfarande modellen, så kopplingen fungerar.

  Därtill finns ett test för `answer` och `exam`.
- **Kontrollen före nyckeln:** `scripts/d326-live.py` är utökad med de fem funktionerna. Det har jag inte kört; det är Kevins kontroll.

## Läget för D323 och D326
Allt jag hittade i D323-granskningen är nu rättat i koden: H1, H2, M1 (inklusive `drill_one`), M2 och båda fynden här.

**Kvar** är L2 i `tts`: anropet till ElevenLabs startar före budgetkontrollen (låg–medel), och reserven kan ge två debiteringar (låg). Båda ligger hos Kevin.

Ordningen enligt D327: ny token, grönt i Deploy backend, `d326-live.py` PASS, och sedan den nya Anthropic-nyckeln med en månadsgräns.
