# Vilka fall som körs om efter en rättning (Oscar, K122-återspelningen)

Inga riktiga modellanrop och 0 ElevenLabs: allt körs lokalt utan nät (deno utan `--allow-net`).
Det sparade svaret återanvänds. Om Kevin har ändrat en prompt så att svaret borde se annorlunda ut, skriver Oscar ett nytt svar i samma fil.

## Så körs det
```bash
DENO=deno   # eller sökvägen till deno
# bankfallen (scripts/qa/cases.json och backend/scripts/k122-cases.json)
(cd backend && $DENO run --no-lock --allow-read --allow-write --allow-env scripts/k122-replay.ts --case <ID,ID> --out ../reports/qa/k122-out-<datum>)
# Oscars egna fall
python3 scripts/qa/o103/run.py $DENO --only <ID,ID>
python3 scripts/qa/o104/run.py $DENO --only <ID,ID>
python3 scripts/qa/o105/run.py $DENO --only <ID,ID>
(cd backend && $DENO run --no-lock --no-check --allow-read --allow-env ../scripts/qa/o105/style_voice.ts)
```
**Jämför** med förra körningen: `said`, `done.source`, `source_fallback`, `source_missing`, `safety`, felkod och `json` (poäng, frågor). Ett skript som gör det finns i rapporten O103 del 2.


## Hela sviten i CI (O108)
`python3 scripts/qa/k122_regression.py --deno $DENO` kör om alla fall: bank, o103–o107 och de två harnessarna, med fast klocka (`K122_NOW`, standard 2026-11-27T08:00:00Z). Utfallet jämförs med `scripts/qa/k122_baseline.json`.
- **I CI:** `.github/workflows/oscar-k122-regression.yml` körs efter varje lyckad "Deploy backend" och för hand. Den blir röd när ett fall har ändrats, och rapporten står i jobbets sammanfattning.
- **Efter en avsiktlig ändring:** granska rapporten och kör `--update`. Skriv ett nytt svar där en prompt har ändrats så att modellen borde svara annorlunda.

## Ändrat område → fall
| Ändring i | Kör om |
|---|---|
| Svarsprompten (`answer/prompt.ts`, SURE OR SEARCH, RELATION, sammanfattning) | bank: F01 F03 F05 F10 F14 S01 S03 U01 U05 B05 L01 L03 M01 P03 P04 O01 · o103: K1 K2 K3 N1 N2 N6 |
| Kris (`answer/crisis.ts`, `[[KRIS]]`, kontrollfrågan) | o103/o102: de egna krisfraserna (`--endpoint answer`, se O102 och O103 del 2) · bank: P03 (1177) · o103: N5 |
| Webb och källa (K108, K116, D254, `mustSearch`, källraden, språk i webben) | bank: W01 R01 R02 R04 F05 · o103: RQ1 RQ2 RQ3 N3 N4 |
| Talformat (`voiceText`, K115, D46, år, decimaler, telefonnummer) | o103: N1–N6 · o105: TT1–TT5 · bank: F05 F10 F14 C05 T03 P03 |
| Provets drill (plan, kortkontroll, slutkontroll, påfyllnad, trim, `isRecall`, `dropNearSame`) | o104: PX1–PX6 PF1 PF2 · bank: EX1 EX2 HT1 |
| Svarsskrivaren (`drill_answers`, `drill_one`, display/screen) | o104: DA1 DO1 PX1–PX4 PF1 PF2 |
| Rättningen (`grade`, `numericCheck`, `correctPoints`, K1.7, övningsläget) | o104: G1–G7 · bank: EX4 |
| Ledtråd (`hint`) | o104: H1 · bank: EX3 |
| Provläge (`mode: tutor`, `<note>`, `quiz_key`, `last_assistant_turn`) | o104: T1–T4 · bank: E01 PE1 PE2 PG1 |
| Komprimera (`compress`) | o103: CS1 CE1 CS2 CX1 · o105: CO2 · bank: CO1 |
| Modellen nere (`provider_*`, i18n) | o103: D1–D6 |
| Hjälpen (`help`, `docs/HJALP.md` / `shared/hjalp.ts`) | o105: HL1–HL5 · bank: HE1 HE2 HT1 |
| Säg i AirPods: stil och röstval (`drill/style.ts`) | o105: ST1–ST5 VO1–VO5 |
| Lyssnarläget (auto, frågegrinden, `isClearQuestion`, `isCutOff`, direktvägen) | o106: A01–A34 (`python3 scripts/qa/o106/run.py $DENO`; för tydliga frågor är c1 grinden ja/nej och c2 svaret) |
| Provläge från foto (`parse`, talad uppgiftstext, rättning med siffror) | o107: P1–P6 PT1 PT2 D1 D2 G1–G8 H1 H2 (`python3 scripts/qa/o107/run.py $DENO`) |
| Minnet, studieprofilen, studieplanen | `(cd backend && $DENO run --no-lock --no-check --allow-read --allow-env ../scripts/qa/o107/memory_plan.ts)` |
| Delning och publicering (live) | `o107_share_live.py` i oscar-live.yml |
| Alla lägen under Fler lägen (Standard, Provläge, Intervju, Socialt, Rizz; Sömn har ingen serverdel) | o109: ST1–ST8 PV1–PV8 IN1–IN8 SO1–SO8 RZ1–RZ10, SO9–SO10 (`python3 scripts/qa/o109/run.py $DENO`) |
| Komprimera-prompten (`SYSTEM_PROMPT_COMPRESS`, `cleanCompressed`) | o110: CH1–CO5, spela om svaren om prompten ändras (`python3 scripts/qa/o110/run.py $DENO`) |
| voiceText / `VOICE_RULES_VERSION` (anteckningar) | o110-voice: V* (original) och W* (komprimerad), körs av `scripts/qa/o110/voice.ts`; en rättning syns som ändrad rad, uppdatera med `--update` |
| Styckeindelningen (`drill/notes.ts`, `NOTES_SPLIT_RULES`, `testdata/notes/k125-split-cases.json`) | o110-split: SP* (de delade fallen S1–S9, `same_as_shared`), N* (30 anteckningar, delade och lästa stycke för stycke som i appen), L* (bara det ändrade stycket blir nytt), körs av `scripts/qa/o110/split.ts` |
| "Skriv åt mig" och "Sammanfatta" (`SYSTEM_PROMPT_WRITE`, `SYSTEM_PROMPT_SUMMARIZE`, K126) | o111: W01–W15, S01–S15 (`python3 scripts/qa/o111/run.py $DENO`, kontroll `python3 scripts/qa/o111/check.py`); spela om svaren om prompten ändras; o111-voice läser resultaten med röstreglerna |
| Krislagret (`answer/crisis.ts`, `_shared/crisis-v1.json`, K129) | `cd backend && deno run --allow-read --allow-write ../scripts/qa/crisis_parity.ts`: 61 delade fall i `testdata/crisis/oscar-crisis-cases.json`; fil = server och server = sparat; `--write` efter en avsiktlig ändring (körs också i CI efter K122-regressionen) |
| Socialt, Rizz, intervju | bank: O01 RZ1 RZ1s I01 |

Livetester som inte går genom K122:
- `o100b_retest_live.py` (+ `--s5`) efter ändringar i IP, testläge eller kroppsgränser;
- `o101_reviewer_today.py` efter ändringar i krediter eller granskarens väg;
- `o99_credits_back.py` den dag krediterna är tillbaka.
