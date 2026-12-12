# Kevin (moln) 2026-12-12 18:20 – D327: scheman av, live-eval bara med Arons ja

Svar på Deangelos D327. Inga riktiga modellanrop, 0 ElevenLabs och ingenting är driftsatt. GitHub-ändringarna gäller från main.

## (1) Schemalagda flöden som når den riktiga modellen

Jag gick igenom alla arbetsflöden med `schedule:` (**verifierat i koden**):

| Flöde | Når riktiga modellen? | Åtgärd |
|---|---|---|
| `reported-cases.yml` | ja: riktiga `/answer` + en Sonnet-domare, utan testhuvud | **schemat borttaget**, bara `workflow_dispatch` |
| `nightly-eval.yml` | ja | schemat togs bort redan i D326 |
| `apptest-chain.yml` | ja (Scribe + `/answer`) | redan avstängd: första steget avslutar med fel (D180) |
| `apptest-nightly.yml`, `apptest-screens.yml` | nej: appens UI-tester skickar `x-earmind-test` (`LUMEN_TEST_HEADER`), så de får låtsasmodellen när D326 är driftsatt | ingen |
| `real-users.yml`, `schools-sync.yml`, `storage-report.yml` | nej, inga modellanrop | ingen |

Obs för `apptest-nightly` och `apptest-screens`: de skyddas först när D326 är driftsatt. Därför gäller ordningen i (3).

## (2) live-eval mot riktiga modellen bara för hand

- `nightly-eval.yml` har en obligatorisk indata, `aron_ja` (datum och tid för Arons ja i chatten). Är den tom avslutas körningen med fel innan något körs. Hela arbetsflödet anropar den riktiga modellen: live-eval, Provläge-banken och demospråket.
- live-eval skickar `x-earmind-test: live-eval live-eval-real` bara när arbetsflödet sätter `EVAL_TEST_HEADER`. Annars skickar skriptet `live-eval` och får låtsassvar.
- Servern (`answer/llm/fake.ts`) släpper igenom två taggar till den riktiga modellen: `kevin-d300-real` och `live-eval-real`. Testet är utökat: `live-eval live-eval-real` släpps igenom, men inte `live-eval` ensamt.
- Begränsning: Provläge-banken och demospråket skickar inget testhuvud och anropar alltid den riktiga modellen. Spärren är `aron_ja`-indatan.

## (3) Ordningen

1. Token.
2. Deploy backend grönt.
3. `d326-live.py` ger PASS.
4. Först då den nya Anthropic-nyckeln.

Ordningen står i driftsättningslistan (rapporten 14:20, tillägget 17:50). Deangelo säger det till Aron.

## Tester

- `deno task test`: 1068/1068.
- `scripts/test_live_eval.py`: ok.
- K122-regressionen: 478/478 oförändrade.
- YAML-filerna parsas, och båda flödena har bara `workflow_dispatch`.

## Nästa

Driftsättningslistan när token finns.
