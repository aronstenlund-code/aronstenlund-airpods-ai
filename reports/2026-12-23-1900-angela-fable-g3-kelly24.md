# Kellys genomgång 3 (§24): Fables punkter (Angela Fable, moln)

Gren `fable/next-g3` från `next` 7a03501e. Underlag: `docs/design/genomgang-1-1.md` §24 och Kellys rad i `prompts/queue/angela-fable.md`, båda på `origin/main` (pushade 23 dec 17:00, inte på `next`). Ljudlogiken orörd.

## Punkt för punkt

| § | Kellys punkt | Vad jag gjorde |
|---|---|---|
| 1 | Ta bort "Spela in själv" från Start | **Inte gjort**, väntar på Deangelos beslut. |
| 2 | "Läs mer" på Välkommen `.footnote` med 44 pt | Fanns redan (A95): `.font(.footnote)`, `.frame(minHeight: 44)`, hela raden är knappen (`WelcomeView.swift`). Ingen ändring — **read in code**. |
| 3 | Platshållaren i `secondaryText` | Ändrat: platshållaren i Säg-fältet har nu `SayText.dim` (= `LumenColor.secondaryText`) i stället för `label` på 60 %. Kontrasten var redan ca 6:1 enligt A148 (kommentaren i koden), inte 3:1; nu samma grå som övriga hjälptexter. **verified in picture** (ser rätt ut ljust och mörkt), kontrasten inte uppmätt. |
| 4 | Uppspelning-bladet: "Mer" hopfälld | Fanns redan: "Mer" öppnas bara av sig själv när en stil är vald (`SayStart.moreStartsOpen(style:)`). Ny bild `repSayMore`: en rad "Mer ›" under fotnoten — **verified in picture**. |
| 5 | Fortsätt i bild | Ny bildscen **`repSayLeft`**: samma text i fältet spelades förut och lämnades mitt i. Bilden visar **Fortsätt** som enda fyllda knapp och "Mening 4 av 7 · Börja om · Ändra" under den — **verified in picture**. (Kelly bad om `repHome`; Fortsätt för en text står på Start-fältet, inte i provet. För prov finns Fortsätt i provets knapp, `DrillView`.) |
| 6 | Vändkort bara i provet | Notering utan åtgärd. |
| 7 | Dela-ångra `.footnote` och 10 s | Fanns redan (§19.10): raden är `.footnote`, `SayShare.rowSecondsInRecent = 10`. Ny bild `repSayShared` — **verified in picture**. |
| 8 | Studieplan under Fler lägen för ny elev | Fanns redan: ordet "Studieplan" står bara som rubrik under "Fler lägen (beta)" i Inställningar (`SettingsView.moreModesSections`); utan upprepningsflödet heter raden "Påminn mig varje dag" under Påminnelser. **read in code**. Rättelse till §24: "Fler lägen (beta)" visas alltid i Inställningar, inte först när en text har startats (D355 handlar om annat). |

Dessutom: bildscenerna glömmer de ospelade texterna (D353, prickarna) från en tidigare scen; i första körningen syntes "Fotosyntesen" med prick i engelska bilder.

## Testresultat

- iOS build 51426082232 (8385e90): **grön** (enhetsbygge med varningar som fel + LumenTests) — **verified in CI**. Första bygget (51410178875) föll på `A148AccessibilityTests.thePlaceholdersOnTheSayCardPassAA`, som räknade med den borttagna `promptOpacity`; testet mäter nu `SayText.dim` på kortet (≥ 4,5:1 ljust och mörkt).
- l10n `check.py`: 0 fel.
- Bilder iPhone 17 Pro (51403904975, c6e0fe8) och iPhone SE 3:e gen. (51410302598, 33548eb), standardstorlek, sv/en, ljust/mörkt, `repSayLeft repSayMore repSayShared repSayStart`: grenar `fable/screens-g3-17pro`, `fable/screens-g3-se` — **verified in picture, simulator**. Fortsätt + "Mening 4 av 7 · Börja om · Ändra", "Mer ›" hopfälld, Dela-raden med Ångra, platshållaren grå.
- Bildscenerna: prickade ospelade texter från en tidigare scen syntes under Senaste i bilderna (en scenbrist, inte appens). Rättat i 8385e90 (listan läses innan den töms); ny 17 Pro-körning (51448042184, ea86e06f, gren `fable/screens-g3-17pro-b`): Senaste visar bara scenens egna texter, inga prickar, sv och en — **verified in picture, simulator**. (51435225509 tog bilderna men kunde inte pusha till den befintliga bildgrenen.)
- Inte på telefon.

## Farhågor

Inga.

## Nästa session

- Kelly: granska bilderna.
- Deangelo: beslut om punkt 1.
