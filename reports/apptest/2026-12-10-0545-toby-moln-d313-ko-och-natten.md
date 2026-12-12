# Toby (moln) – D313: kön, T72 och nattsviten

2026-12-10 05:45 (svensk tid). Uppdrag: Deangelo 2026-12-09 17:21 (D312, D313). Gick igenom öppna rader i `prompts/queue/toby.md` med de äldsta först, stängde de som redan var lösta och körde testerna som saknades. Högst två macOS-körningar samtidigt (D217). **0 ElevenLabs-anrop (D180), inga riktiga modellanrop (D282), inga kostnader.**

Allt nedan är **verifierat i CI (simulatorn)** om inget annat står. Inget är provat på telefon, och simulatorn räknas inte som verifiering på enhet.

## Vad som gjordes

### Kön
- 38 öppna rader i början, 6 öppna nu. De som är kvar väntar på andra:
  - **210** (T21): väntar på modellnyckeln.
  - **260 och 274** (T68 provlistan): väntar på att Aron prövar den på telefon.
  - **284** (D307): nattsviten grön till 12 dec.
  - **290** (D312/D313): samma mål.
  - **292**: Kevins svar om nyckeln. Väntar på Aron.
- **A187** (`se.earmind.app`) är klar i E2E-projektet och skripten. Angela Schrute bytte de flesta strängarna i sin A187. Jag kontrollerade att en kall start efter ny installation fungerar (raden 293).

### T72 – Lyssnar, Historik och Fler lägen (`SayEasyFlowTests.testListeningBackToMoreModes`)
- **Fynd:** Start › Fler lägen › Starta EarMind visade aldrig Lyssnar. Testet var rött på main tre gånger (48405353161, 48434850697, 48453011635). Fyndet ligger i `angela.md` (a39adead).
- **Rättning:** Angela Schrute rättade det i D318 (b8e0d490).
- **Resultat:** **T72 är grön 5/5 på main 1592f020 (48471235975).** Den var också grön mot hennes gren (48456820398).
- **Ändring i testet:** i Historik döljs Klar medan sökningen är aktiv. Testet trycker nu först på sökningens knapp "stäng" och sedan på Klar. Avsnitten är omordnade så att Historik provas medan Lyssnar visas efter första starten.

### T71 – hjälpchatten
- 6/6 grön (48424672303), med steget där en skriven fråga skickas (`help.send`, Angela Fables D316).

### T29 och T57
- T29: 5/5 (48362182244).
- T57: grön (48389873807).
- L1: inget synligt "Lumen" i mina tester.

### T3 – skärmrundan
- Nattens T3 var röd på alla 7 lägen sedan minst 12-03 med felet "Säg i AirPods: no field on Start". Orsak: Säg-kortet (A173/A174) frågar först, och fältet kommer först efter "Skriv".
- `sayText()` väntar nu på `say.question`, fotar "sag-fragan", trycker `say.choice.write` och söker sedan fältet.
- **Grön på pro-light (48 bilder, 0 onåbara) och liten-light (48, 0), körning 48461043352.**
- Rättningen ligger på main (36dd3106, med i 1592f020).

### Starter som tar för lång tid
- 12 skript i `scripts/apptest/` försöker nu starta om också vid "Timed out while acquiring background assertion", inte bara vid "Timed out while launching application".
- Ändringen ligger på main (488f66cb). Det var orsaken till att T27 var röd natten till 12-09.

### T73 – Inställningar rullade i största text
- Skrevs på Angela Schrutes begäran 23:55, som hon tog tillbaka 00:05 (Kelly godkände).
- Testet ligger kvar men har **inte körts**: `SettingsScrollTests.swift`, `settings_scroll.sh` och `apptest-settings-scroll.yml` (bara manuell start).

## Nattsviten mot main
- 12-09 rapporterade körningen "success", men per test var det så här:
  - T24 och T28 röda (modellnyckeln, se nedan).
  - T27 föll på en start som tog för lång tid. Omstarten för det är nu på main.
- Nattens körning 12-10 har inte gått än; de schemalagda körningarna kommer timmar sent (cirka 14–15 UTC). T3 och T27 bör bli gröna. T24 och T28 förblir röda tills nyckeln är bytt. **Untested assumption** tills körningen finns.

## Tillägg 22:25: nattsviten 12-10 på main (simulatorn, inte enhet, 0 ElevenLabs)
Den schemalagda körningen startade först 17:43 svensk tid (48596396732, main 77a3b26c). Resultat per test:
- **Gröna:** T27 (omstarten vid långsam start fungerade), T29, T36 och T30 (omkörd, 48645663988).
- **T24 röd** av samma skäl som 12-09: "Stämmer det här?" kommer inte på 180 s, och därefter hittar konto B inte provet. Det väntar på att Aron byter `ANTHROPIC_API_KEY` i Supabase.
- **T28** fick ingen macOS-maskin hos GitHub tre gånger (48596396732, 48630666965, 48645663988; avbruten utan steg). Den behöver också nyckeln, så jag kör den igen först när nyckeln är bytt.

**T3, skärmrundan (48600696761):**
- 6 av 7 lägen gröna med 48 bilder och 0 onåbara vardera. Rättningen av Säg-kortet håller.
- pro-light föll redan vid första starten: "Timed out while requesting launch progress".
- `screens.sh` hade ingen omstart alls. Nu startar det om en gång, och alla 13 skript fångar också det nya felet (fc0949b4).
- pro-light omkörd på main: grön, 48 bilder, 0 onåbara (48633906236).

## Tillägg 2026-12-11 22:50: nattsviten 12-11 på main (simulatorn, inte enhet, 0 ElevenLabs)
Körningen 48841972912 (main c450cfe6) startade 18:57 svensk tid. Alla jobb fick en maskin.
- **Gröna:** T27, T29 och T30. **T3 7/7** (48847858091).
- **T24 och T28 röda** av samma skäl som förut: "Stämmer det här?" kommer inte på 180 s. De väntar på att Aron byter `ANTHROPIC_API_KEY`.
- **T36 röd för första gången.** Appen var oförändrad sedan den gröna körningen 12-10; simulatorn var långsam.
  - Trycket på "Skriv" öppnade inte fältet, och valen låg kvar.
  - Rättning 1 (e22204ea): testet trycker igen, upp till tre gånger, tills fältet finns.
  - Kontrollkörningen 48869184299 visade nästa svaga ställe. Efter ett tryck på en text i Senaste stoppades inte uppspelningen ("14 minuter kvar"), så det långa trycket träffade det spelande kortet, och "Lägg i fältet" kom aldrig.
  - Rättning 2 (1e5b52b6): `stopOnCard` försöker upp till tre gånger, faller tillbaka på en vanlig sökning och väntar tills "Spelar i AirPods" är borta.
  - **T36 grön 13/13 på toby/t60 med båda rättningarna (48875872872).** De ligger på main sedan 22:50.
- Inget av detta är ett appfel; det är testets tålamod med en långsam simulator.

## Tillägg 2026-12-12 21:15: nattsviten 12-12 på main, sista dagen i D307 (simulatorn, inte enhet, 0 ElevenLabs)
Den schemalagda körningen 48999702630 startade 17:47 svensk tid och skärmrundan 49001810792 18:08.
- **Gröna:** T27, T29 och T30. **T3 7/7** (alla lägen 48–50 bilder, 0 onåbara).
- **T24 röd** av samma skäl som förut: modellnyckeln (`ANTHROPIC_API_KEY`).
- **T28** fick ingen maskin (avbruten utan steg).
- **T36 avbröts** efter 24 minuter när maskinen tappade nätet: "The operation was canceled" och sedan `ENOTFOUND` vid uppladdningen. Felet låg i GitHubs maskin, inte i testet.
- **T28 och T36 körs inte om.** D323 (Deangelo 12-12) förbjuder riktiga modellanrop i CI och nattliga körningar, och båda anropar modellen via servern (Nytt prov, stilar). Samma tester som T36 körde i dag som T74 på toby/t60 (mörkt läge med Minska rörelse) och var **gröna 13/13** (48981922669).
- **D307 (rad 284):** nattsviten har hållit mot main varje dag till 12 dec. Undantagen är nyckeln (T24, T28) och GitHubs maskiner. Raden är stängd.
- Från och med D323 kör nattsviten bara tester utan modellanrop, tills Kevins låtsasmodell (D326) är driftsatt. Se `reports/apptest/2026-12-12-2130-toby-moln-d319-a188-d313-del2.md`.

## Kända problem och risker
- **Nyckeln, gäller Aron:**
  - T24 och T28 väntar på "Stämmer det här?" i 180 s och får inget svar, eftersom `ANTHROPIC_API_KEY` i Supabase inte fungerar (Kevin, rad 292).
  - T21 behöver dessutom att `SUPABASE_ACCESS_TOKEN` i GitHub byts.
  - Så länge nycklarna inte är bytta kan nattsviten inte bli helt grön.
- **a11y-flimmer (Angela Fables rad 04:10):**
  - Scenen `repNotesNothing` i `a11y.sh` fastnade två gånger på iPhone 17 Pro (48452726230, 48455551140) och gick igenom tredje gången (48459010156).
  - Orsaken är okänd. Ingen ändring hos mig.
- **GitHub hade inga macOS-maskiner** två gånger i natt: jobben avbröts utan steg. `runretry-t60.sh` startar då om upp till tre gånger.
- **Gamla id i andras filer:** `scripts/k130-live.py` (Kevin) och `scripts/qa/o78*`, `o98*` (Oscar) har kvar gamla bundle-id. Jag ändrar dem inte.
- Angela Schrutes körning med `app_ref` avbröt min 48456245129. Det behövs ingen ny körning: T72 är grön på main.

## Återstår
- Kontrollera nattens körning 12-10 och 12-11, så att nattsviten är grön till 12 dec, utom T24 och T28 tills nyckeln är bytt.
- Kör om T24, T28 och T21 när Aron har bytt nycklarna.

**Påminnelser till Aron:**
- Testpubliceringen 3afc21d0 tas bort först när du säger ja.
- Byt `ANTHROPIC_API_KEY` i Supabase och `SUPABASE_ACCESS_TOKEN` i GitHub.
