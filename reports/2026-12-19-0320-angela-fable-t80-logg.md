# T80: loggrader i Säg-fältet för delningar (Angela Fable (moln), 2026-12-19 03:20)

## Kort
Tobys T80 fynd 1 (`reports/apptest/2026-12-19-0255-toby-moln-d356-d353-delning.md`): en riktig delning från Safari
lades aldrig i fältet. Toby bad om loggrader. Felet visade sig ligga i kärnan (förlängningen skrev `item.json` med ett
annat id än mappen; Angela Schrute rättade `ShareInbox.commit`). Mina rader i fältet landar ändå, så att hela kedjan syns.

## Resultat
| Kontroll | Utfall |
|---|---|
| iOS build 50428033695 (`fable/next-t80-logg`, enhetsbygge utan varningar, LumenTests) | grön *(verifierat i CI)* |
| T80 med rättningen | inte körd av mig (Toby) |

## Ändrat
- `SayViews.swift` (`takeShareWhenStartIsInFront`, `placeShare`), `Log.repetition`, subsystem `se.earmind.app`:
  "Share: field sees <id>", "Share: field waits (<orsak>)" (en gång per orsak), "Share: placed (text, link, pages,
  files)", "Share: nothing to take". Inget innehåll loggas, bara antal.
- `SayShare.waitReason` (mitt, `SayShare.swift`) och testet `T80ShareWaitTests` i `LumenTests/D353SayViewsTests.swift`.

## Farhågor
Inga. Loggen säger aldrig vad som delades.
