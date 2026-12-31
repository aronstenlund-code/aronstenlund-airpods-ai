# Angela Fable (moln): tillgänglighetsgranskning av 1.1 med Apples audit

Datum: 2026-12-31 03:30 UTC. Gren `fable/next-1-1k`, landad i `next`. Uppdrag från Deangelo (D374).

## Vad som gjordes

- **Testet:** Apples `performAccessibilityAudit()` på tio skärmar, på svenska. Det körs av Tobys befintliga UI-test `AppTests/E2E/Screens/AccessibilityAuditTests.swift` via `a11y-pictures.yml` (Schrute, A148), på två sätt:
  - iPhone 17 Pro med standardtext
  - iPhone SE (3:e gen.) med största text (AX5)

  Jag skrev inget eget test. Ett till hade gjort samma sak, och testet är Tobys, så jag ändrade inget i det.
- **Skärmarna (scen):**
  - Start (`repHome`)
  - Säg-fältet (`repSayText`)
  - Kolla texten (`repNotesCheck`)
  - spelaren (`repSayOnCard`)
  - bandet (`repSayBand`)
  - provets skärm (`repPlayAnswer`)
  - frågorna (`repList`)
  - Klart-bladet (`repSummary`)
  - butiken (`repShop`)
  - Inställningar (`settings`)
- **Rättat: spelarkortet med största text** (`SayViews.swift`, `playCard`). Bredvid den runda knappen och Stoppa fick orden bara en tredjedel av raden, så namnet blev "Fotosy…" och tiden som var kvar klipptes ("Varv 3 · 7:04…").
  - Med största text står knapparna nu på en egen rad, och orden har hela bredden under dem.
  - Namnet får tre rader, och raden med var det är och tiden som är kvar får så många rader den behöver.
  - Vanlig textstorlek är oförändrad. Kortet är delat i `playCardPause`, `playCardButton` och `playCardStop`.

## Fynd och bedömning

| Skärm | SE största text, före → efter | 17 Pro standard | Bedömning |
|---|---|---|---|
| Start | 6 → 6 | 9 | Avsiktliga tak och text under bottenraden |
| Säg-fältet | 4 → 4 | 13 | Tak; " · " i raden "Nu, en gång · Astrid" (falsklarm, se nedan) |
| Kolla texten | 3 → 3 | 3 | Tak på knapparna och systemets Avbryt |
| Spelaren | **9 → 3** (textClipped 3 → 1) | 10 | **Rättat**; kvar: tak och "Lägg in något nytt", som står hel i bilden |
| Bandet | 4 → 4 | 18 | Tak; kontrast under bottenraden |
| Provets skärm | 0 | 0 | Inga fynd |
| Frågorna | 4 → 4 | 5 | Tak; rubriken bryts med bindestreck, som SYSTEM.md §10 tillåter |
| Klart-bladet | 0 | 17 | Falsklarm: granskningen tog bladet mitt i öppningen (ramarna är skalade); i bilden står allt helt |
| Butiken | 1 → 1 | 12 | Tak; "Contrast nearly passed" är varningar, inte fel |
| Inställningar | 2 → 2 | 12 | Schrutes vy → rad i hans kö |

Så här har jag bedömt fynden:

- **"Dynamic Type partially unsupported"** (flest fynd) kommer från de avsiktliga taken. Kortens knappar och rader slutar växa vid AX2 och bottenraderna vid AX1. Det beslutades i A95, A148 och A153 och bedömdes likadant i D313-granskningen 9 dec (`reports/2026-12-09-1830-angela-fable-d313-tobys-fynd-och-tillganglighet.md`).
- **Kontrastfynden** gäller text som delvis ligger under den genomskinliga bottenraden när sidan inte är rullad, och avskiljaren " · ". Andratexten `LumenColor.secondaryText` (#5C5C63) är räknad till cirka 6,6:1 mot vitt, över kravet 4,5:1.
- **"Text clipped"** gäller utöver spelarkortet etiketter med symbol och bladet som öppnas. I bilderna står texten hel. Två fynd har inget utpekat element.

## Testresultat

- **verifierat i CI:** iOS-bygget 52881861967 är grönt på f7f15bd7, som är spelarkortets rättning. Sammanslagningen med next därefter förde bara in en E2E-fil och köfiler, som bygget inte tar med.
- **verifierat i CI (simulatorn):**
  - Före: audit 52862350398, grenen `fable/a11y-11-1-se-ax5`; jobbet på 17 Pro fick aldrig någon runner.
  - Efter: audit 52887877785 på båda enheterna, grenarna `fable/a11y-11-2-17pro` och `fable/a11y-11-2-se-ax5`.
- **verifierat i bild:** `fable/screens-p42-sax2-c1` visar spelarkortet med största text på iPhone SE, svenska och engelska. Tiden syns hel och knapparna står på egen rad. Både bilden före (`fable/screens-p42-sax-c1`) och bilden efter är granskade.
- **Inte verifierat:** VoiceOver och största text på en riktig telefon (untested assumption). Inga modell- eller ElevenLabs-anrop gjordes.

## Till andra

- **Schrute** (`prompts/queue/angela.md`): "Språk" i Inställningar ger textClipped och dynamicType.
- **Deangelo** (`prompts/queue/deangelo.md`): frågan om AX2-taken ska lyftas. Taken är redan beslutade, så den behöver bara svar om du vill ändra dem.

## Farhågor

Inga.
