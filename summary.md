## T78 uppläsningen i örat på next (D338), simulator, inte enhet: grön

```
T78 (simulator, inte enhet), x-earmind-test=1, låtsasljud

Avsnitt:
OK  Första starten till Start: 28 s
OK  Lång text: 30 stycken, tid till första ljudet, hopp framåt: 161 s
OK  Skriva: en text i ett stycke, Spela, tryck per mening, Stoppa mitt i: 84 s
OK  Omstart: Fortsätt där du slutade från rätt mening: 27 s
OK  Klistra in: sex stycken, Spela, paus i stycke 3, tryck per stycke, Avsluta: 102 s
OK  Fortsätt vid stycke N från rätt mening (utan omstart): 19 s
OK  Utan nät: Fortsätt och Senaste spelar sparat ljud: 88 s
OK  Foto: Fota anteckningar (låtsassida) till Spela: 168 s
OK  Länk: Klistra in länk (example.com) till Spela: 57 s
OK  Fil: Lägg till fil (T78-fil.txt) till Spela: 62 s

Tid från tryck till Spelar i AirPods (UI-avläsning, ca 0,1–0,4 s upplösning):
- lång text (30 stycken, 979 tecken): 30.8 s från tryck till Spelar i AirPods (Gör ljudet syntes först)
- lång text: 5 stycken fram, till ljud: 1.6 s (spelar)
- skriva (10 meningar, 1 stycke): 12.7 s från tryck till Spelar i AirPods (Gör ljudet syntes först)
- Fortsätt efter omstart (sparat ljud): 1.0 s från tryck till Spelar i AirPods
- klistra in (6 stycken, 18 meningar): 17.6 s från tryck till Spelar i AirPods (Gör ljudet syntes först)
- Fortsätt vid stycke (sparat ljud): 0.6 s från tryck till Spelar i AirPods
- utan nät: Fortsätt (sparat ljud): 0.7 s från tryck till Spelar i AirPods
- utan nät: Senaste (sparat ljud): 1.3 s från tryck till Spelar i AirPods
- foto (låtsassidan) via Kolla texten › Spela i AirPods: 18.9 s från tryck till Spelar i AirPods (Gör ljudet syntes först)
- länk (example.com): 6.3 s från tryck till Spelar i AirPods (Gör ljudet syntes först)

Fynd:
- Oklart: the file picker did not show T78-fil.txt in the Simulator; the file path is a phone row (9q)

Log:
```

Detaljer:
```
T78 (simulator, inte enhet), x-earmind-test=1, låtsasljud
TAP at   18.7 s: Fortsätt
TAP Klistra in (say.paste), the long text
T78 long text in the field: 979 characters (pasted 979)
T78 Spela: Spela i AirPods
MARK SPELA lång text (30 stycken, 979 tecken) at 2026-12-19T17:00:26Z (156.1 s)
MARK SOUND lång text (30 stycken, 979 tecken) at 2026-12-19T17:00:56Z (186.3 s)
T78 TIME lång text (30 stycken, 979 tecken): 30.8 s från tryck till Spelar i AirPods (Gör ljudet syntes först)
T78 long text: Mening 2 av 30
T78 long text after 5 × 2 presses: Mening 8 av 30
TAP Stoppa on the card
T78 Spela: Spela i AirPods
MARK SPELA skriva (10 meningar, 1 stycke) at 2026-12-19T17:01:58Z (248.1 s)
MARK SOUND skriva (10 meningar, 1 stycke) at 2026-12-19T17:02:10Z (260.3 s)
T78 TIME skriva (10 meningar, 1 stycke): 12.7 s från tryck till Spelar i AirPods (Gör ljudet syntes först)
T78 one stycke, paused: Mening 1 av 10
T78 press 2: Mening 2 av 10, playing false
T78 one stycke, after 2 presses: Mening 2 av 10
T78 press 2: Mening 3 av 10, playing false
T78 one stycke, after 2 presses again: Mening 3 av 10
T78 press 3: Mening 2 av 10, playing false
T78 one stycke, after 3 presses: Mening 2 av 10
T78 press 2: Mening 3 av 10, playing false
T78 press 2: Mening 4 av 10, playing false
T78 one stycke, left at: Mening 4 av 10 (playing: false)
TAP Stoppa on the card
T78 resume after Avsluta: say.play 'Fortsätt', line 'Mening 4 av 10'
T78 resume after relaunch: say.continue 'Fortsätt där du slutade. Punkt 1 i körning 69947…'
MARK SPELA Fortsätt efter omstart (sparat ljud) at 2026-12-19T17:02:56Z (306.4 s)
MARK SOUND Fortsätt efter omstart (sparat ljud) at 2026-12-19T17:02:56Z (306.5 s)
T78 TIME Fortsätt efter omstart (sparat ljud): 1.0 s från tryck till Spelar i AirPods
T78 after Fortsätt: Mening 4 av 10, left at 4
TAP Stoppa on the card
TAP Klistra in (say.paste)
T78 Spela: Spela i AirPods
MARK SPELA klistra in (6 stycken, 18 meningar) at 2026-12-19T17:03:53Z (363.1 s)
MARK SOUND klistra in (6 stycken, 18 meningar) at 2026-12-19T17:04:10Z (379.9 s)
T78 TIME klistra in (6 stycken, 18 meningar): 17.6 s från tryck till Spelar i AirPods (Gör ljudet syntes först)
T78 six stycken, paused: Mening 8 av 18
T78 press 2: Mening 9 av 18, playing false
T78 six stycken, after 2 presses: Mening 9 av 18
T78 2 presses: by sentence (Angela's change after D338)
T78 press 3: Mening 8 av 18, playing false
T78 six stycken, after 3 presses: Mening 8 av 18
T78 six stycken, left at: Mening 8 av 18
TAP Stoppa on the card
T78 resume: say.play 'Fortsätt'
MARK SPELA Fortsätt vid stycke (sparat ljud) at 2026-12-19T17:04:55Z (425.3 s)
MARK SOUND Fortsätt vid stycke (sparat ljud) at 2026-12-19T17:04:55Z (425.3 s)
T78 TIME Fortsätt vid stycke (sparat ljud): 0.6 s från tryck till Spelar i AirPods
T78 after Fortsätt vid stycke: Mening 8 av 18, left at 8
T78 six stycken, left at (for the offline part): Mening 8 av 18
TAP Stoppa on the card
MARK NET-OFF request at 2026-12-19T17:05:12Z (442.2 s)
MARK NET-OFF done at 2026-12-19T17:05:18Z (448.2 s)
T78 offline resume: say.play 'Fortsätt'
MARK SPELA utan nät: Fortsätt (sparat ljud) at 2026-12-19T17:05:25Z (455.6 s)
MARK SOUND utan nät: Fortsätt (sparat ljud) at 2026-12-19T17:05:25Z (455.6 s)
T78 TIME utan nät: Fortsätt (sparat ljud): 0.7 s från tryck till Spelar i AirPods
T78 offline playing on:
MARK SPELA utan nät: Senaste (sparat ljud) at 2026-12-19T17:05:59Z (489.6 s)
MARK SOUND utan nät: Senaste (sparat ljud) at 2026-12-19T17:05:59Z (489.6 s)
T78 TIME utan nät: Senaste (sparat ljud): 1.3 s från tryck till Spelar i AirPods
MARK NET-ON request at 2026-12-19T17:06:09Z (499.5 s)
MARK NET-ON done at 2026-12-19T17:06:15Z (505.6 s)
T78 the field before the photo: 180 characters
TAP say.snap (Fota)
T78 Kolla texten has Spela i AirPods (noteCheck.play)
MARK SPELA foto (låtsassidan) via Kolla texten › Spela i AirPods at 2026-12-19T17:08:56Z (666.3 s)
MARK SOUND foto (låtsassidan) via Kolla texten › Spela i AirPods at 2026-12-19T17:09:14Z (684.5 s)
T78 TIME foto (låtsassidan) via Kolla texten › Spela i AirPods: 18.9 s från tryck till Spelar i AirPods (Gör ljudet syntes först)
TAP Stoppa
TAP Fler sätt (say.choice.material, try 1): Fler sätt, Fil, länk, inspelning eller video.
TAP at  725.7 s: Klistra in länk
TAP at  730.7 s: Lägg till
T78 link text in the field: This domain is for use in documentation examples without needing permission. This is not a service; avoid relying on it for testing and monitoring purposes.
T78 Spela: Spela i AirPods
MARK SPELA länk (example.com) at 2026-12-19T17:10:05Z (735.8 s)
MARK SOUND länk (example.com) at 2026-12-19T17:10:11Z (741.7 s)
T78 TIME länk (example.com): 6.3 s från tryck till Spelar i AirPods (Gör ljudet syntes först)
TAP Stoppa
TAP Fler sätt (say.choice.material, try 1): Fler sätt, Fil, länk, inspelning eller video.
TAP at  780.6 s: Lägg till fil
TAP at  811.4 s: close the sheet
UNCLEAR: the file picker did not show T78-fil.txt in the Simulator; the file path is a phone row (9q)
```

Appens logg (Say:, Reading:, ljudet):
```
2026-12-19 16:58:02.983 I  Lumen[20969:f970] [se.earmind.app:repetition] Test presses: listening for earmind.test.press.1, earmind.test.press.2, earmind.test.press.3
2026-12-19 17:00:25.882 I  Lumen[20969:f970] [se.earmind.app:repetition] Say: Spela pressed (attempt 1, online true)
2026-12-19 17:00:25.962 I  Lumen[20969:f970] [se.earmind.app:repetition] Say: Spela cannot be pressed (a press is waiting for its answer)
2026-12-19 17:00:33.987 I  Lumen[20969:f970] [se.earmind.app:repetition] Drill audio started: 0/30
2026-12-19 17:00:34.822 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: start at sentence 1 of 30
2026-12-19 17:00:34.837 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: waiting for the sound of part 1
2026-12-19 17:00:34.871 I  Lumen[20969:f970] [se.earmind.app:repetition] Say: answered (plays true, line -)
2026-12-19 17:00:35.266 I  Lumen[20969:f970] [se.earmind.app:repetition] Say: Spela can be pressed
2026-12-19 17:00:35.604 I  Lumen[20969:f970] [se.earmind.app:repetition] Say: the wait counts from now (on the card true, the phone reads false)
2026-12-19 17:00:56.000 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: waiting for the sound of part 2
2026-12-19 17:00:58.501 I  Lumen[20969:f970] [se.earmind.app:repetition] Test press earmind.test.press.2 → short
2026-12-19 17:00:58.501 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: next → sentence 4
2026-12-19 17:00:59.304 I  Lumen[20969:f970] [se.earmind.app:repetition] Test press earmind.test.press.2 → short
2026-12-19 17:00:59.305 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: next → sentence 5
2026-12-19 17:00:59.320 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: waiting for the sound of part 5
2026-12-19 17:01:00.106 I  Lumen[20969:f970] [se.earmind.app:repetition] Test press earmind.test.press.2 → short
2026-12-19 17:01:00.106 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: next → sentence 6
2026-12-19 17:01:00.912 I  Lumen[20969:f970] [se.earmind.app:repetition] Test press earmind.test.press.2 → short
2026-12-19 17:01:00.912 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: next → sentence 7
2026-12-19 17:01:01.712 I  Lumen[20969:f970] [se.earmind.app:repetition] Test press earmind.test.press.2 → short
2026-12-19 17:01:01.713 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: next → sentence 8
2026-12-19 17:01:09.027 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: stop
2026-12-19 17:01:58.066 I  Lumen[20969:f970] [se.earmind.app:repetition] Say: Spela pressed (attempt 2, online true)
2026-12-19 17:01:58.110 I  Lumen[20969:f970] [se.earmind.app:repetition] Say: Spela cannot be pressed (a press is waiting for its answer)
2026-12-19 17:02:06.220 I  Lumen[20969:f970] [se.earmind.app:repetition] Drill audio started: 0/1
2026-12-19 17:02:07.061 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: start at sentence 1 of 10
2026-12-19 17:02:07.063 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: waiting for the sound of part 1
2026-12-19 17:02:07.115 I  Lumen[20969:f970] [se.earmind.app:repetition] Say: answered (plays true, line -)
2026-12-19 17:02:07.152 I  Lumen[20969:f970] [se.earmind.app:repetition] Say: Spela can be pressed
2026-12-19 17:02:07.308 I  Lumen[20969:f970] [se.earmind.app:repetition] Say: the wait counts from now (on the card true, the phone reads false)
2026-12-19 17:02:10.506 I  Lumen[20969:f970] [se.earmind.app:repetition] Test press earmind.test.press.1 → long
2026-12-19 17:02:10.537 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: paused
2026-12-19 17:02:13.745 I  Lumen[20969:f970] [se.earmind.app:repetition] Test press earmind.test.press.2 → short
2026-12-19 17:02:13.745 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: next → sentence 2
2026-12-19 17:02:15.582 I  Lumen[20969:f970] [se.earmind.app:repetition] Test press earmind.test.press.2 → short
2026-12-19 17:02:15.582 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: next → sentence 3
2026-12-19 17:02:17.080 I  Lumen[20969:f970] [se.earmind.app:repetition] Test press earmind.test.press.3 → pauseToggle
2026-12-19 17:02:17.080 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: previous → sentence 2
2026-12-19 17:02:20.923 I  Lumen[20969:f970] [se.earmind.app:repetition] Test press earmind.test.press.2 → short
2026-12-19 17:02:20.923 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: next → sentence 3
2026-12-19 17:02:22.204 I  Lumen[20969:f970] [se.earmind.app:repetition] Test press earmind.test.press.2 → short
2026-12-19 17:02:22.204 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: next → sentence 4
2026-12-19 17:02:25.380 I  Lumen[20969:f970] [se.earmind.app:repetition] Reading: stop
2026-12-19 17:02:45.554 I  Lumen[30116:15717] [se.earmind.app:repetition] Test presses: listening for earmind.test.press.1, earmind.test.press.2, earmind.test.press.3
2026-12-19 17:02:56.263 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: start at sentence 4 of 10
2026-12-19 17:02:56.667 I  Lumen[30116:15717] [se.earmind.app:repetition] Test press earmind.test.press.1 → long
2026-12-19 17:02:56.703 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: paused
2026-12-19 17:03:01.029 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: stop
2026-12-19 17:03:52.850 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Spela pressed (attempt 1, online true)
2026-12-19 17:03:52.986 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Spela cannot be pressed (a press is waiting for its answer)
2026-12-19 17:03:58.290 I  Lumen[30116:15717] [se.earmind.app:repetition] Drill audio started: 0/6
2026-12-19 17:03:59.035 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: start at sentence 1 of 18
2026-12-19 17:03:59.037 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: waiting for the sound of part 1
2026-12-19 17:03:59.073 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: answered (plays true, line -)
2026-12-19 17:03:59.075 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: the wait counts from now (on the card true, the phone reads false)
2026-12-19 17:03:59.386 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Spela can be pressed
2026-12-19 17:04:21.166 I  Lumen[30116:15717] [se.earmind.app:repetition] Test press earmind.test.press.1 → long
2026-12-19 17:04:21.194 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: paused
2026-12-19 17:04:25.118 I  Lumen[30116:15717] [se.earmind.app:repetition] Test press earmind.test.press.2 → short
2026-12-19 17:04:25.118 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: next → sentence 9
2026-12-19 17:04:27.500 I  Lumen[30116:15717] [se.earmind.app:repetition] Test press earmind.test.press.3 → pauseToggle
2026-12-19 17:04:27.500 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: previous → sentence 8
2026-12-19 17:04:42.651 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: stop
2026-12-19 17:04:55.196 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Fortsätt pressed (sentence 8 of 18)
2026-12-19 17:04:55.240 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: start at sentence 8 of 18
2026-12-19 17:04:55.513 I  Lumen[30116:15717] [se.earmind.app:repetition] Test press earmind.test.press.1 → long
2026-12-19 17:04:55.551 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: paused
2026-12-19 17:05:02.364 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: stop
2026-12-19 17:05:25.413 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Fortsätt pressed (sentence 8 of 18)
2026-12-19 17:05:25.477 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: start at sentence 8 of 18
2026-12-19 17:05:42.455 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: end of the text
2026-12-19 17:05:59.573 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Spela pressed (attempt 2, online false)
2026-12-19 17:05:59.605 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Spela cannot be pressed (a press is waiting for its answer)
2026-12-19 17:05:59.608 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: stop
2026-12-19 17:05:59.610 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: start at sentence 1 of 10
2026-12-19 17:05:59.633 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: answered (plays true, line -)
2026-12-19 17:05:59.691 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Spela can be pressed
2026-12-19 17:06:09.713 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: end of the text
2026-12-19 17:08:57.129 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Spela pressed (attempt 3, online true)
2026-12-19 17:08:57.431 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Spela cannot be pressed (a press is waiting for its answer)
2026-12-19 17:09:09.622 I  Lumen[30116:15717] [se.earmind.app:repetition] Drill audio started: 6/7
2026-12-19 17:09:10.222 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: stop
2026-12-19 17:09:10.255 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: start at sentence 1 of 11
2026-12-19 17:09:10.263 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: waiting for the sound of part 1
2026-12-19 17:09:10.361 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: answered (plays true, line -)
2026-12-19 17:09:10.470 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Spela can be pressed
2026-12-19 17:09:11.307 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: the wait counts from now (on the card true, the phone reads false)
2026-12-19 17:09:17.699 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: stop
2026-12-19 17:10:05.762 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Spela pressed (attempt 4, online true)
2026-12-19 17:10:05.799 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Spela cannot be pressed (a press is waiting for its answer)
2026-12-19 17:10:11.151 I  Lumen[30116:15717] [se.earmind.app:repetition] Drill audio started: 1/1
2026-12-19 17:10:11.651 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: start at sentence 1 of 2
2026-12-19 17:10:11.691 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: answered (plays true, line -)
2026-12-19 17:10:11.720 I  Lumen[30116:15717] [se.earmind.app:repetition] Say: Spela can be pressed
2026-12-19 17:10:14.719 I  Lumen[30116:15717] [se.earmind.app:repetition] Reading: stop
```

Nätet (runner):
```
17:05:12 network off
17:06:10 network on
scripts/apptest/t78.sh: line 22: 36301 Terminated: 15          ( sleep 300; echo "$(date -u +%H:%M:%S) watchdog: network on" >> "$OUT/logs/net.log"; net_on )
curl: (6) Could not resolve host: api.github.com
curl: (6) Could not resolve host: api.github.com
```
