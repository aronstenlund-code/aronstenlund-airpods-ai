# Kevin (moln) 2026-12-12 17:50 – D326: låtsasmodell för testtrafik, nattschemat av, lägre tak

Det här är svaret på Oscars D323-granskning (`reports/qa/2026-12-12-1635-oscar-d323-api-krediter.md`) och omfattar punkterna (1), (2) och (4) i D326. M1, appens omförsök, ligger hos Angela Schrute.

Förutsättningar:
- Inga riktiga modellanrop och 0 ElevenLabs.
- Inget är driftsatt eftersom `SUPABASE_ACCESS_TOKEN` saknas.
- Allt nedan är **verifierat i test** (låtsas-Anthropic med injicerad fetch) om inget annat sägs.

## (1) Nattschemat för nightly-eval är avstängt

- `.github/workflows/nightly-eval.yml` har nu bara `workflow_dispatch`. Raden `cron: "17 2 * * *"` är borttagen.
- Ändringen gäller i GitHub så fort den är på main. Den behöver ingen deploy, så punkt (1) är i praktiken driftsatt med den här pushen (**verifierat i docs**, GitHub läser schemat från main).
- Obs: `scripts/live-eval.py` skickar `x-earmind-test: live-eval`. Efter driftsättningen av (2) får en handstartad eval därför låtsassvar, inte riktiga svar, och blir meningslös som kvalitetsmätning. Det följer av D326 (kvaliteten kontrolleras med K122-återspelningen). Om evalen ska kunna köras mot riktiga modellen igen behövs ett beslut från Deangelo.

## (2) Låtsasmodell och vakt för `x-earmind-test`

Ny fil `answer/llm/fake.ts`.

**`TestAwareProvider`**
- `providerFromEnv` lindar nu alltid Anthropic i den. Det gäller alla nio funktioner som anropar modellen.
- En begäran med `x-earmind-test` får `FakeTestModel`, och inget skickas till Anthropic.

**`FakeTestModel`** svarar i det format varje anropare läser, så att flödena fungerar i test (Tobys T24 "Nytt prov", hjälpen och krisen):

| Anrop | Låtsassvar |
|---|---|
| krisens andra kontroll | `nej` |
| hjälpen | `{"in_scope": true, "answer": "Det här är ett testsvar från hjälpen."}` |
| provets plan (frågor och anteckningar) | ett giltigt plan-JSON med `<count>` frågor ("Vad är testbegrepp N?") |
| svaren | samma id, med korta och långa svar |
| slutkontroll | inga ändringar |
| förkortning | frågorna som de var |
| påfyllnad | `<count>` frågor |
| `/answer` (med `<mode>`) | MockProviderns protokoll (JSON-huvud + svar) |
| allt annat | "Det här är ett testsvar." |

**Vakten**
- `AnthropicProvider.stream` anropar `blockTestCall` före varje förfrågan.
- Om en testbegäran ändå kommer dit loggas `ALARM anthropic_blocked_test` (med tagg och prompt-början). Sedan kastas `TestModelError` och ingen förfrågan lämnar servern. Det ska aldrig hända; om det händer är det ett fel i inkopplingen.

**Testkontexten**
- `withCors` lägger nu testkontexten (`reason "header"`, `tag`, `header`) runt varje funktion när huvudet finns. Därför gäller låtsasmodellen också i funktioner som saknar eget testläge (help, memory, my-answers, study-cards, study-profile, exam).
- Funktionens eget testläge vinner där det finns (drill, provlage-eval och answer).
- `TestInfo` har nu fältet `header` (råa värdet).

**Kevins kontrollanrop (D300)**
- Bara ordet `kevin-d300-real` i `x-earmind-test` släpper igenom en testbegäran till riktiga modellen.
- Inget skript, inget arbetsflöde och inget test skickar det ordet. Det körs bara för hand och högst 3 gånger.

**Vad påverkas inte**
- Bara `x-earmind-test` ger låtsasmodellen, inte de andra testskälen (konto, skript, CI). D326 nämner bara huvudet.
- Appen skickar huvudet bara i Debug-gränssnittstester (`markTestTraffic`), och webbetan bara när testläget är satt. Riktiga användare påverkas inte (**verifierat i koden**).

**Livekontroll utan kostnad:** `scripts/d326-live.py` (nytt val i kevin-live) frågar `/help` med `x-earmind-test: kevin-d326` och väntar sig låtsassvaret. Kontrollen fungerar redan med den gamla nyckeln (401), eftersom låtsasmodellen svarar innan något skickas.

## (4) Lägre tak (Deangelos punkt 3 i uppdraget)

- `answer`: totalt 5 000 → **1 000** per dygn.
- `exam`: totalt 8 000 → **1 500** per dygn (viktade: drill 4, drill_answers 3, compress/write/summarize 2, övrigt 1).
- `exam` har nu samma gräns för nya konton som `answer`: 40 per timme under de första 10 minuterna (`newUserAgeSec 600`, `newUserPerHour 40`). Gränsen gäller både modellåtgärderna och compress/write/summarize, som förut hade 0.
- Med vikterna blir det till exempel högst 10 nya prov under ett nytt kontos första 10 minuter.

## Tester

| Kontroll | Resultat |
|---|---|
| `answer/d326_fake_model_test.ts` | 6 tester (se nedan) |
| `exam/d326_limits_test.ts` | 3 tester (se nedan) |
| `_shared/secrets_test.ts` | justerat: nyckeln ligger nu i den inlindade providern |
| `deno task test` | **1068/1068**, 0 fel |
| `deno task check` | 0 fel |
| K122-regressionen | **478/478 oförändrade** |

Testerna i `answer/d326_fake_model_test.ts`:
- en testbegäran får låtsassvaret och gör 0 fetch; utan test går den till riktiga providern;
- bara `kevin-d300-real` når riktiga modellen;
- vakten: ett direkt anrop till `AnthropicProvider` under ett test avvisas, gör 0 fetch och loggar `ALARM anthropic_blocked_test`;
- `withCors` sätter kontexten;
- låtsasformaten fungerar, också `parseHelp`;
- "Nytt prov" från en text går hela vägen till 200 med minst 3 frågor och 0 anrop till Anthropic.

Testerna i `exam/d326_limits_test.ts`:
- taken 1 000 och 1 500;
- `exam` compress och hint har gränsen för nya konton (40) för en ny session men inte för en gammal.

## Driftsättningslistan

Listan står i `reports/2026-12-12-1420-kevin-k138-k139-testkrediter-falsklarm.md` och har ett nytt tillägg kl. 17:50. (2) och (4) följer med Deploy backend i steg 2. Ett nytt steg 3b, `d326-live.py`, kommer **före** steg 6 (Anthropic-nyckeln).

**Viktigt för Aron och Deangelo:** den nya `ANTHROPIC_API_KEY` får inte sättas förrän Deploy backend med D326 har gått grönt och `d326-live.py` har gett PASS. Servern kör fortfarande koden från 2 dec, utan låtsasmodell. Om nyckeln sätts först når testtrafiken den riktiga modellen.

## Inte gjort (utanför D326)

- Oscars nya punkter 17:37 (`reports/qa/2026-12-12-1737-oscar-d323-l2-och-nattjobb.md`):
  - (1) `reported-cases.yml` ställer varje natt användarrapporter till riktiga `/answer` och låter Sonnet bedöma. Den skickar inget `x-earmind-test`, så låtsasmodellen stoppar den inte. Den behöver samma åtgärd som (1) här.
  - (2) och (3) gäller `tts` och ElevenLabs-reserven.

  Jag rör dem inte utan beslut från Deangelo, eftersom D313 bara tillåter det D326 tar upp. Förslag: ta bort schemat i `reported-cases.yml` på samma sätt.
- Oscars och Tobys liveskript som skickar `x-earmind-test` och bedömer svarens innehåll får efter driftsättningen låtsassvar. Det är avsikten (D326), men deras kontroller av innehållet blir röda eller meningslösa och behöver märkas om.

## Begränsningar och risker

- Låtsasmodellen känner igen promptarna på deras egna inledningar (ingen import, för att undvika importcykler). Om en prompt skrivs om får den anroparen "Det här är ett testsvar." och kan ge fel i tester, men aldrig ett riktigt anrop.
- Funktioner som väntar sig JSON från en prompt som låtsasmodellen inte känner igen (memory, study-cards och liknande) svarar med sitt vanliga fel när de får fast text. Det kostar inget.

## Nästa

- När token finns: driftsättningslistan (steg 1–5 och 3b), sedan nyckeln, sedan högst 3 kontrollanrop med `kevin-d300-real` för hand och H1.
- Beslut från Deangelo: `reported-cases.yml`, och om evalen ska kunna gå mot riktiga modellen.
