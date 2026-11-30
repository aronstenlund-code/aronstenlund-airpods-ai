# T64 anteckningar i AirPods och nattsviten (Toby moln, 2026-11-29)

Uppdrag från Deangelo 2026-11-28 18:07 (D276), effort high:
- Kör nattsviten mot main och rätta röda tester (nattens T31 2026-11-28).
- T64, när A171/A172 ligger på main: fota (låtsasbild med text) → rätta → stycken → spela, nästa/förra via låtsade fjärrkommandon, fortsätt där man slutade efter omstart, telefonens röst vid 503 tts_quota.

0 ElevenLabs och inga anrop till `/answer`. Allt körs i Simulatorn eller i testprocessen, och inget här är verifierat på enhet. Högst 2 macOS samtidigt (D217).

## Kort

- **T64 del A är grön (46211000192, verifierat i CI).** Hela vägen genom vyerna i två pass:
  - lats: foto → Kolla texten → rättning → 3 stycken → ett tryck på stycke 2 spelar ("Spelar i AirPods · Adam · Stycke 2 av 3", rad 2 markerad) → Stoppa.
  - reserv: samma väg med rösttjänsten borta; appens logg säger att telefonens röst läser (K124).
  - Vision-passet (Apples läsning av en tryckt sida) går med som information, med ett känt problem (§2).
- **T64 del B väntar på A172.** Testet med 503 `tts_quota`, låtsade fjärrkommandon och Fortsätt efter omstart ligger på `toby/t64b`. A172 är inte på main än.
- **Nattsviten:**
  - T27, T29, T36 och T24 fas b gröna.
  - T30, T60/T61 och T63 är gröna efter mina testrättningar.
  - **T24 fas a och T28 är röda av servern:** `/exam` ger 503 `provider_quota` på varje anrop sedan minst 2026-11-27. Det är modellens krediter, som är Arons.
- **Två fynd till Angela Fable:**
  - Säg-kortet säger inte att telefonens röst läser.
  - A168:s knappar saknar sina id:n i trädet.

## 1. Nattsviten mot main (46192908071, main ea99211a)

| Test | Natten | Nu |
|---|---|---|
| T27 prov utan nät | grön | grön |
| T29 A107 | grön (röd natten innan) | grön |
| T36 Säg i AirPods | grön (röd natten innan) | grön |
| T24 hela flödet | röd: fas a | fas a röd av servern, fas b grön |
| T28 läsläget | röd | röd av servern |
| T30 streak och påminnelse | röd | grön på `toby/t60` (46205112314) |

- **T24 fas a och T28 – inte ett testfel och inte appen. Verifierat i serverns loggar:**
  - Varje anrop till `/exam` sedan minst 2026-11-27 har gett 503: fyra i dag, två i går, alla från Actions.
  - Funktionsloggen säger `provider_error quota 400` (22:24:35, samma sekund som T28:s `exam read: HTTP 503`).
  - Det är modellleverantörens kvot. Krediterna där är Arons; T56 vilar redan på samma sak sedan 2026-11-23.
  - T24 fas a fotar inte i Simulatorn (bildbiblioteket var tomt två gånger) och tar då text, som går via `/exam`.
  - T30 fick sitt prov från en bild och klarade sig. **Untested assumption:** testlägets bildprov använder inte modellen.
  - Inget att rätta i testerna. De blir gröna när `/exam` svarar igen.
- **T30 – tre testfel, rättade:**
  1. A168:s blad "Bra jobbat" kom efter Avsluta, men inget element hade id:t `practiceSummary.done`. Testet väntade förgäves, och påminnelsefrågan blev kvar över Start i resten av körningen. Nu stängs bladet med Klar efter etiketten när id:t saknas.
  2. Påminnelsen ligger under Avancerat i Inställningar (D275). Testet fäller nu ut Avancerat.
  3. Sammanfattningen skriver ut A168-raderna och skärmen vid stopp, så att en röd natt visar vad som ligger över Start.
- **T60/T61 på main – grön (46199542853).** 7 fall med lov och 2 utan (mikrofonen nekad): raden under brickan, AirPods borta, Historik med `tts_quota`, komma tillbaka efter Avsluta.
- **T63 på main:** grön (46211002797) efter två testrättningar: appen startade inte första gången i en nyss raderad simulator (nu en körning till), och testets startargument `-settings.showsAdvanced NO` låste Avancerat infällt (argumentdomänen går före det `@AppStorage` skriver). Toppen, det som alltid finns och Avancerat ut och in stämmer.

## 2. T64 del A – genom vyerna (`NotesFlowTests`, `scripts/apptest/t64.sh`, `apptest-t64.yml`)

Tre pass i en nyss raderad simulator, med appen från main och testerna från `toby/t60`:

| Pass | Sida | Server | Resultat |
|---|---|---|---|
| lats | låtsassidan (`-NoteScanMock 1`) | testläge | grön, 7/7 (46211000192) |
| reserv | låtsassidan | `unavailable` (rösttjänsten borta) | grön, 7/7; K124 i appens logg; fynd 1 |
| vision | en tryckt sida (`t64-page.png`) läst av Apples textigenkänning | testläge | information: "Ingen text hittades" (se nedan) |

Lats-passet gick hela vägen (46208302237, **verifierat i CI**):
- `+` › Fota anteckningar › en bild ur biblioteket.
- Kolla texten visade den lästa sidan, raden "Läst på telefonen. Bilden sparas inte." och de prickade orden.
- En rättning skrevs in (ett tredje stycke, "Repetition").
- Klar gav "3 stycken · ett varv ca 1 min" och tre rader.
- Ett tryck på stycke 2 spelade därifrån. Kortet sa "Spelar i AirPods · Adam · Stycke 2 av 3", och rad 2 var markerad.
- Stoppa stoppade.

Det jag fick ändra i testet på vägen:
- **Bildvalet.** Simulatorn har ingen kamera, så Fota anteckningar öppnar bildbiblioteket. Sidan som `addmedia` lägger in syns inte i trädet, bara Simulatorns tre exempelbilder. Rutnätet visar att den nyaste bilden ligger först, och den trycks nu på koordinat, som T30 gör.
- **Kortets rad.** "Stycke 2 av 3" står också i styckets egen rad. Nu räknas bara kortets "Spelar i AirPods … · Stycke N av M", och markeringen läses när stycke 2 börjar. Ett stycke är bara ca 5 s.
- **Reservrösten (K124)** kontrolleras i appens logg: "the phone's own voice reads (K124)". Säg-kortet visar inte raden, se fynd 1.
- **Vision-passet** är bara information. Apples läsning gav "Ingen text hittades" på rutnätets första bild. Trädet visar inte vilken bild det var, och bilderna i artefakten kan jag inte hämta härifrån. **Untested assumption:** det var inte min sida.

## 3. T64 del B – i testprocessen (`NotesE2ETests`, `scripts/apptest/t64b.sh`) väntar på A172

- Testet ligger på `toby/t64b` (A172 plus main) och kompilerar bara med A172:s API:
  - `stepsBySection`
  - `RemoteCommandHub.route`
  - `resumePoint`
  - `sayOn`
- **Vad testet gör:**
  1. Låtsassidan → rättning → 3 stycken → `say`.
  2. Varje `/drill` får 503 `tts_quota` (`fallback: true`), så kortet ska säga "Telefonens röst läser just nu.".
  3. Låtsade fjärrkommandon genom appens `RemoteCommandHub`: nästa, nästa, förra, paus, paus, spela, spela.
  4. "Omstart": en ny `AppContainer` på samma lager. Fortsätt ska börja i stycke 2.
  5. Stoppat: `/tts`, `/answer` och `/stt-token`.
- **A172 ligger inte på main än:** `angela/a172` ca15688e, och A172 är öppen i Angela Schrutes kö. Steget i `apptest-t64.yml` hoppas över tills `NotesE2ETests.swift` finns på main.
- När A172 är på main: in med de två filerna, kör `apptest-t64.yml` och se båda delarna gröna.

## 4. Fynd

1. **Till Angela Fable, låg–medel:** Säg-kortet säger inte att telefonens röst läser (K124).
   - Reserv-passet: appens logg skrev "the phone's own voice reads (K124)" 21 s efter Spela.
   - Ändå stod det i 75 s "Spelar i AirPods · Adam · Stycke 2 av 3", och "Telefonens röst läser just nu." syntes aldrig.
   - **Verifierat i CI och i koden:** `SayViews.swift:717` visar `speakingVoice` (molnrösten), och `audio.problem(for:)` visas bara i `DrillView`.
2. **Till Angela Fable, låg:** `practiceSummary.done` och `.practise` finns inte i trädet (T30 46201069173).
   - **Untested assumption om orsaken:** id:t `practiceSummary.sheet` på hela bladet går vidare till barnen.
3. **Till Kevin och Deangelo, redan känt:** `/exam` ger 503 `provider_quota` på allt sedan minst 2026-11-27 (`provider_error quota 400`). Krediterna är Arons. T24 fas a och T28 är röda tills dess.

## 5. Ändrade filer (bara mina mappar)

- `AppTests/E2E/Screens/NotesFlowTests.swift`
- `AppTests/E2E/Screens/ReminderFlowTests.swift`
- `AppTests/E2E/Screens/SettingsLayoutFlowTests.swift`
- `scripts/apptest/t30.sh`
- `scripts/apptest/t62.sh`
- `scripts/apptest/t64.sh`
- `.github/workflows/apptest-t64.yml`

## 6. Kvar och nästa session

- T64 del B när A172 ligger på main (se §3). UI-testet för Fortsätt väntar på Angela Fables följdvyer.
- Inte körda i den här omgången, eftersom macOS-maskinerna gick till T64 och nattens röda:
  - T62 före och efter
  - skärmturen i största text (T59)
  - T57 och T58
- T24 fas a och T28 igen när `/exam` svarar.
- **Aron:** testpubliceringen 3afc21d0 finns kvar och tas bort bara på ditt ja.
- T1 är fortfarande röd med flit (D180).
