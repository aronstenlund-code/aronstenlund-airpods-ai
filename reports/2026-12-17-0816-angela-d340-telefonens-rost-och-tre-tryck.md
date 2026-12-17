# D340 punkt 1 och 2 (Deangelos ordning): telefonens röst när ljudet inte kommer, tre tryck = förra meningen

Angela Schrute (moln). Landat i `next` 2026-12-17 (gren `angela/d340-rost`, c91ec17c). Beslut D346 (först skrivet som D343, numret var Deangelos). Inte i 1.0.

## Vad som gjordes
1. **Telefonens röst tar över när ljudet inte kommer (Kellys förslag, D340).** När en text spelas och nästa
   menings ljud inte har kommit:
   - efter **20 s + 1 s per 100 tecken (högst 95 s)** när nätet finns,
   - efter **4 s** när telefonen är utan nät,
   - **direkt** om telefonen redan läser texten,
   - och vid **Spela** utan kontakt (offline eller serverfel 5xx), eller när servern inte svarat på 15 s,
   gör telefonens egen röst (AVSpeechSynthesizer, ingen ElevenLabs, inget modellanrop) först den mening som
   väntas och sedan resten, och uppläsningen går vidare från **samma mening**. Kommer serverns ljud senare tas det
   när allt finns.
   Går inte ens det säger telefonens röst **"Ljudet gick inte att göra. Öppna EarMind."** en gång och uppläsningen
   pausas; ett tryck försöker igen.
2. **Tre tryck = förra meningen.** Har meningen spelat mer än 3 s (räknat i hörd tid, med tempot) börjar den om i
   stället. Gäller alla texter, också i paus och på låsskärmen. "Igen" inom de första 3 s = meningen före (Kelly).

## Teknik
- Ny `Lumen/Core/Repetition/PhoneLine.swift`: `PhoneLineSpeaking`, `SystemPhoneLine`, `NoSoundText` (raden, tiderna).
- `RepetitionModel`: `phoneFallback` (nil = av, som förut; kopplas bara in med molnets ljud i `AppContainer`),
  `waitsForSound`, `phoneReads`, `startAudioOrGoOn`, `soundCouldNotBeMade` (för vyerna).
- `CloudDrillAudio.phoneTakesOver(_:from:)`, `startGotNoContact`; `DeviceVoiceDrillAudio.prepare(_:parts:unless:)`
  gör en fil i taget.
- `ReadingPlayer.move(by:)`, `readAgain`, `pauseForNoSound`; `RepetitionSession.pauseForNoSound`.
- Text: "Ljudet gick inte att göra. Öppna EarMind." / "The sound couldn't be made. Open EarMind."

## Tester
- `LumenTests/D340NoSoundTests.swift` (17 tester med låtsastjänster: övertagande efter 20 s, 4 s offline, direkt
  när telefonen redan läser, raden en gång + paus + ett tryck försöker igen, utan fallback som förut, Spela utan
  kontakt, ett nej från servern läses inte, långsamt svar, fyra tester för tre tryck).
- **Verifierat i CI:** iOS build 49127928982 på grenen grön, `Suite D340NoSoundTests passed`. Hela sviten grön.
- l10n-kontrollen: 0 fel. Inget ElevenLabs- eller modellanrop i testerna.
- **Inte provat på telefon.** Telefonrader 9ö–9ac i provlistan.

## Val och risker
- Telefonen tar bara över vid **tekniska fel** (inget nät, serverfel, ljud som inte kommer). När servern säger
  **nej** (krediter, gränser) läser telefonen inte: då gäller serverns egna ord som förut. Se "Till Deangelo".
- Gäller texter som läses med Spela (Säg och textprov). Band och prov med frågor har inte fallbacken.
- Tiderna (4 s, 20 s + tecken/100, 15 s) är beräknade, inte uppmätta. Vyns egen "ger upp" (25 s) ligger efter.
- **Obekräftat antagande:** att AVSpeech-raden hörs med låst skärm genom appens ljudsession. Telefonrad 9aa.
- Tobys T64-tester med `-SayServerDelay 22` hör nu telefonens röst börja efter 15 s.

## Till Deangelo
1. Ska telefonens röst läsa också när servern säger nej för att krediterna är slut? Jag har sagt nej (det
   skulle ge gratis uppläsning förbi kreditgränsen och dölja serverns besked).
2. Ska band få samma fallback? Inte byggt.

## Nästa
Punkt 3: Dela till EarMind (grenen `angela/dela-till-earmind` finns, ett test av aktiveringsregeln rättas).
