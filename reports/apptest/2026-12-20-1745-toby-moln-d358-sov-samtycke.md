# D358: Sov kräver lyssnarsamtycket – T81 (Toby (moln), 2026-12-20)

Uppdrag: Deangelo 2026-12-20 13:10 (rad 375), Angela Schrutes D358 i `next` (32e0694f, rapport `reports/2026-12-20-1357-angela-d358-sov-samtycke.md`). Simulatorn, 0 ElevenLabs, inga modellanrop.

## Resultat

**T81 grön 4/4**, körning **50650108450** (`apptest-t81.yml`, ref `toby/next`, appen från `next` med D358). *(verifierat i CI, simulator – inte enhet)*

| Avsnitt | Resultat |
|---|---|
| Start › Fler lägen › Byt: Sov finns | OK ("Sov, Prat i sömnen och snarkning, bara på telefonen") |
| Sov utan lyssnarsamtycke: bladet, ingen natt | OK – bladet "Jag förstår, starta EarMind" med Avbryt; ingen "Sov gott" |
| Avbryt: ingen natt startar | OK – tillbaka på Fler lägen, ingen natt, bladet borta |
| Sov igen › Jag förstår: natten startar | OK – "Sov gott" med nattens text |

Appens logg (simulatorns `log stream`): **"Sleep refused: no consent" 2 gånger** (en per Sov utan samtycke) och **"Sleep mode started" 1 gång** (efter Jag förstår) – precis som D358 säger.

Första körningen (50648081290) visade samma sak i appen (tre avsnitt gröna, loggen 2 och 1); testet kraschade själv när det läste knappens etikett efter trycket. Rättat.

## Teknik (bara test)

- Nytt test `SayEasyFlowTests.testSleepNeedsConsent` (T81), `scripts/apptest/t81.sh`, `.github/workflows/apptest-t81.yml` (även på `main` med `[skip ci]`, så att det kan startas). Som T72: tysta WAV-filer i stället för mikrofonen, `x-earmind-test` på, en användare som läst en text (`-repetition.textControlsChecked`) men aldrig sagt ja till lyssnandet.
- Skriptet räknar loggraderna och skriver dem i sammanfattningen.

## Inte testat

- Med samtycke givet sedan tidigare startar Sov direkt – inte provat här (Angelas risk, *untested assumption*).
- Mikrofonen och natten på riktigt: **telefonrad 9ao**. Simulatorn räknas inte som enhet.

## Kostnad

0 ElevenLabs, inga modellanrop (inget sägs, inga frågor). Två macOS-körningar, en i taget.

## Nästa

- Rad 373: T65 `testSayEasy` för 1.1-Säg.
- T36 Stil (Mer i Uppspelning).
- Påminnelse till Aron: byt `ANTHROPIC_API_KEY` (Supabase) och `SUPABASE_ACCESS_TOKEN` (GitHub); 3afc21d0 tas bort först på hans ja.
