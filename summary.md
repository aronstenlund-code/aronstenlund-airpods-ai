## T77 tangentbordet på Start och i hjälpchatten (simulator, inte enhet, ljust läge): röd

```
T77 keyboard on Start: 1070 frames over 113.2 s (about 9.5 per second)

empty dark band at 84.68 s for 0.08 s (band 0.71 of the lower part)
empty dark band at 93.23 s for 0.09 s (band 0.71 of the lower part)
empty dark band at 103.23 s for 0.08 s (band 0.71 of the lower part)
empty dark band at 111.58 s for 0.73 s (band 0.65 of the lower part)

FEL an empty dark band while the keyboard came up, 4 times

launched -LumenScreenshot repHome
round 1: tapped at 1797110857.309, keyboard true, say.keyboardPlay false -
TEST TAP Klar (the keyboard down)
round 2: tapped at 1797110867.624, keyboard true, say.keyboardPlay false -
TEST TAP Klar (the keyboard down)
round 3: tapped at 1797110878.038, keyboard true, say.keyboardPlay false -

launched -LumenScreenshot repHelp
question 1: Hur fungerar trycken?
question 2: Hur ändrar jag rösten?
question 3: Hur blir vädret i morgon?
question 4: Vad gör tre tryck i AirPods?
question 5: Hur gör jag ett nytt prov?
after the fifth question: keyboard top 583, field bar top 500, the last answer (30, 325, 284×130) → above the keyboard
keyboard after dragging it down: false; the last answer (30, 691, 284×130)
after the field was tapped again: keyboard top 583, field bar top 500, the last answer (30, 691, 284×130) → NOT above the keyboard
FEL the last answer is behind the keyboard or the field (after the field was tapped again)
```
