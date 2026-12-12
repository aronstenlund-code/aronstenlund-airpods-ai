# Kevin (moln) 2026-12-12 19:15 – Oscars fynd 1 och 2: testläget i de fem funktionerna och testkonton

Underlag: `reports/qa/2026-12-12-1838-oscar-d326-d327.md`.

Förutsättningar:
- Inga riktiga modellanrop och 0 ElevenLabs.
- Inget är driftsatt eftersom token saknas.
- Allt nedan är **verifierat i test** med låtsas-Anthropic och injicerad fetch, om inget annat sägs.

## Fynd 1: help, my-answers, study-cards, study-profile, memory

**Rättelse till granskningen:**
- Sedan D326 satte `withCors` redan testkontexten för `x-earmind-test` i alla nio modellfunktioner, också i de här fem. En begäran med huvudet fick alltså redan låtsasmodellen. Testet "withCors carries the test header" i `answer/d326_fake_model_test.ts` visar det.
- `answer` och `exam` har inte heller `withTestMode`. Testkontexten får de från `withCors`.
- Det som faktiskt saknades var testkonton (fynd 2), skript och CI, samt registreringen `test_request` i loggen.

**Gjort, som Deangelo bad om:**
- Ny funktion `withModelTest(fn, handler, extra)` i `_shared/cors.ts`, som är `withCors(withTestMode(fn, handler))`.
- De fem `index.ts` använder den. Testet bygger funktionerna på samma sätt.
- Följd: kallstart läser CI-intervallen innan första svaret, som `drill` redan gör (cache i 12 h per isolat). Med huvudet väntar den inte.

**Låtsasformat för Mina svar och studiekorten**, så att alla fem ger 200 med låtsassvar:
- förslag och inspelat svar: `{"q", "answer"}`;
- stavning: `{"q", "a"}` oförändrat;
- kort: `<count>` kort och 5 testfrågor.

Förut gav de 502 med låtsassvaret. Det kostade inget, men var otydligt i livekontrollen.

## Fynd 2: testkonto (D308) utan huvudet

- `blockedTest()` (`answer/llm/fake.ts`) gäller nu skälet `account` också, inte bara `header`. Bara de handkörda taggarna (`kevin-d300-real`, `live-eval-real`) släpps igenom.
- `withCors` sätter skälet `account` när JWT:n säger `app_metadata.test` eller `user_metadata.test` och huvudet saknas. Det gäller alla nio funktioner, också `answer` och `exam`.
- Påståendet i JWT:n är overifierat, men det kan bara ta bort den riktiga modellen, aldrig ge något.
- Skälen `script` och `ci` spärras inte. Det står inte i fynden och skulle stoppa Oscars och mina handkörda skript.

**Risk:** ett skriptkonto som `registerTest` har markerat får låtsassvar när dess token förnyas. Det gäller de handkörda eval-stegen (Provläge-banken, demospråket och `reported-cases`). En nyskapad token har inte markeringen, så en körning på under en timme påverkas inte (**untested assumption**).

## Tester

| Kontroll | Resultat |
|---|---|
| `_shared/o_d326_five_test.ts` | 16 tester (se nedan) |
| `deno task test` | **1084/1084** |
| `deno task check` | 0 fel |
| K122-regressionen | **478/478 oförändrade** |

Testerna i `_shared/o_d326_five_test.ts`, för var och en av de fem:
- en begäran med huvudet gör 0 fetch till Anthropic och ger 200;
- ett testkonto utan huvud gör 0 fetch;
- en riktig användare når modellen, vilket visar att kopplingen fungerar.

Därtill ett test av att `withCors` ger kontot skälet `account`.

## Driftsättningslistan

Tillägg 19:15 i `reports/2026-12-12-1420-kevin-k138-k139-testkrediter-falsklarm.md`:
- Allt följer med Deploy backend (steg 2).
- `d326-live.py` (steg 3b) täcker nu alla fem: help, my-answers och study-cards med låtsastext, study-profile och memory med 0 input-tokens.
- Allt detta kommer före nyckelsteget.

## Nästa

Driftsättningslistan när token finns.
