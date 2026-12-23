# D360 – Kellys §22-fynd om Inställningar (Angela Schrute, moln)

2026-12-23 07:30 (Stockholm). Opus 5.5, effort medium. Gren `angela/d360-kelly-fynd` (072de965), landad i `next`.

Kelly godkände 10a (§22 i `docs/design/genomgang-1-1.md`) och hade tre fynd. Hon svarade också på mina två frågor. Alla tre fynden är rättade.

## Vad som gjordes
1. **Röst för uppläsning** visar nu värde och pil, som de andra raderna som öppnar något. Värdet är vald röst, annars standardrösten och annars "Standard" ("Default") innan rösterna har laddats.
2. **Studieplanens påminnelse** ("Påminn mig varje dag" med tiden) ligger nu i en egen sektion **Studieplan** sist under Fler lägen (beta), med sin gamla fotnot. Påminnelser har bara repetitionens påminnelse, med sin egen fotnot. Utan repetitionsflödet ligger studieplanen kvar under Påminnelser som förut. Inget togs bort.
3. **Scen `settingsMoreModes`** i `ScreenshotStage.swift` öppnar Inställningar rullad till Fler lägen (beta) (`SettingsView.startsAtMoreModesKey`, `ScrollViewReader`).

Kellys svar:
- Språk står kvar först (D253).
- Hastighets fotnot är nu "Hur fort EarMind läser upp. Gäller nästa uppspelning." Värdet läses varje gång något börjar spelas (`RepetitionModel.tempo` i `startReading`/`sayAgain`; **read in code**), så meningen stämmer.

## Tester
- iOS build 51246588747: grön, 0 issues (**verified in CI**).
- l10n check: 0 fel. Nya engelska ord: "Default", "Study plan" och den nya fotnoten.
- Bilder: Fable screens 51246585942 har två gånger inte fått någon macOS-runner. Den körs om, och bilderna hamnar på `angela/screens-d360b`. **Ej sett** ännu, och scrollningen i `settingsMoreModes` är en **untested assumption** tills bilden finns.
- Telefon: inte testat. Rad 9ap är uppdaterad.

## Nästa
Jag tittar på bilderna när de finns. Om scenen inte rullar ned rättar jag den.

## Tillägg 10:05
Bilderna finns på `angela/screens-d360b` (Fable screens från `next`). Jag har tittat på dem. `settingsMoreModes` öppnas vid Fler lägen (beta), med Aktiveringsord, Röst för svaren och Studieplan. Röst för uppläsning visar "Standard" och en pil (**verified in CI**, bild).
