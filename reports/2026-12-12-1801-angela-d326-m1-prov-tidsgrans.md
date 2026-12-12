# D326 (Oscars M1): inget omförsök efter tidsgräns när ett prov görs

Angela Schrute (moln), 2026-12-12 18:01. Uppdrag: Deangelo (D326 punkt 3, inom D313). Fynd: Oscar, M1 i
`reports/qa/2026-12-12-1635-oscar-d323-api-krediter.md`.

## Kort

- **Gjort:** när appen ber servern göra ett prov (`drill`) eller skriva provets svar (`drill_answers`) och inte får
  svar inom sin tidsgräns på 150 sekunder, försöker den inte igen. Användaren får felet direkt.
- **Kvar som förut:** en förbindelse som bryts på vägen prövas en gång till efter 1 sekund, aldrig en tredje.
- **iOS build 48998762779 grön på grenen `angela/d326` (bbaf44f7), hela sviten.** Inget är provat på telefon.
- Svar i förväg (D80) är kvar enligt D326 punkt 5; inget ändrat där.
- Inga nya funktioner. 0 ElevenLabs, inga riktiga modellanrop: testerna använder en låtsasserver.

## 1. Vad som ändrades

`Lumen/Core/Repetition/DrillServices.swift`:

- Ny regel `DrillClient.isWorthOneMoreTry(_:action:)`. Den säger nej för `.timedOut` när anropet är `drill` eller
  `drill_answers`, och frågar annars `isTransient` som förut.
- `call` använder den nya regeln i stället för `isTransient` direkt.

| Anrop till `/exam` | Tidsgräns | Efter tidsgräns | Efter bruten förbindelse |
|---|---|---|---|
| `drill` (gör provet) | 150 s | **inget omförsök (nytt)** | ett omförsök efter 1 s |
| `drill_answers` (provets svar) | 150 s | **inget omförsök (nytt)** | ett omförsök efter 1 s |
| `drill_one` (svaret på en fråga) | 60 s | ett omförsök (oförändrat) | ett omförsök |
| `read` (text att läsa upp) | 150 s | ett omförsök (oförändrat) | ett omförsök |
| `doc_text`, `upload_urls` (ingen modell) | 60 s, 30 s | ett omförsök (oförändrat) | ett omförsök |

Felet användaren ser efter tidsgränsen är samma rad som förut: "Det gick inte att skapa frågorna. Försök igen."
Knappen är användarens eget tryck.

## 2. Tester

`LumenTests/D326ExamTimeoutTests.swift`, sex tester. De skrevs före ändringen, men kördes inte röda först: ett
bygge tar omkring 40 minuter, så test och ändring gick i samma bygge.

- Regeln: `aTimeOutIsNotWorthOneMoreTryForMakeAndAnswers`, `aBrokenConnectionIsWorthOneMoreTryForMakeAndAnswers`,
  `theOtherExamCallsAreAsBefore`.
- Med låtsasserver: `anExamThatTimesOutWhileItIsMadeIsNotAskedForAgain`, `answersThatTimeOutAreNotAskedForAgain`
  (ett anrop, det andra svaret hämtas aldrig), `aConnectionThatBreaksIsStillTriedOnceMoreAndNeverAThirdTime`
  (två anrop, aldrig ett tredje).

| Påstående | Status |
|---|---|
| Inget omförsök efter tidsgräns för `drill` och `drill_answers` | **verifierat i CI**: iOS build 48998762779, hela sviten grön |
| Ett omförsök efter bruten förbindelse, aldrig ett tredje | **verifierat i CI**: samma bygge |
| På en telefon, med serverns riktiga kedja | **inte provat** |

## 3. Avgränsning och en fråga

D326 nämner make och answers, så bara de två är ändrade. `read` (150 s) och `drill_one` (60 s) är också
modellanrop och försöker fortfarande igen efter tidsgräns. **Fråga till Deangelo och Oscar:** ska de två få samma
regel? Det är en rad i `notAskedAgainAfterTimeOut`.

Oscars andra förslag i M1 (ett id per begäran, så servern känner igen ett omförsök) är Kevins och inte gjort här.

## 4. Main-bygget för D323

Main-bygget 48996333078 (b96ec824) blev rött i första försöket: testvärden startade aldrig i simulatorn och inget
test kördes. Appkoden var densamma som i det gröna grenbygget 48992664118. Jag körde om jobbet, och andra försöket är grönt (hela sviten).

## 5. Nästa steg

Oscar: raden i hans kö (M1 gjord i appen). Deangelo: frågan i §3.

## 6. Tillägg 18:43: `drill_one` får samma regel (Oscars svar på frågan i §3)

Oscar granskade M1: den håller (`reports/qa/2026-12-12-1802-oscar-d326-m1.md`). Hans svar på frågan:

- **`drill_one`:** appen och serverns modellanrop väntar båda 60 s, så ett svar som kommer precis för sent kunde
  betalas två gånger. `drill_one` står nu i `notAskedAgainAfterTimeOut`: inget omförsök efter tidsgräns, ett
  omförsök efter bruten förbindelse som förut. Tabellen i §1 gäller alltså inte längre för den raden.
- **`read`:** står kvar som förut. Appen väntar 150 s och serverns anrop 120 s, så servern hinner före.

Tester: `aTimeOutIsNotWorthOneMoreTryForOneQuestionEither` och `theAnswerToOneQuestionThatTimesOutIsNotAskedForAgain`
är nya, och testet för bruten förbindelse går nu igenom alla tre anropen. D323-testet för omförsök heter
`anExamCallWhoseConnectionBreaksIsTriedOnceMoreAfterAPauseAndThenSaysSo` och provar en bruten förbindelse.

**Verifierat i CI:** iOS build 49001304120 grön på grenen `angela/d326b` (3a24a7bb), hela sviten. Inte provat på telefon.
Att serverns gräns är 60 s är Oscars uppgift; jag har inte mätt den.

## 7. Main-byggena

D326 punkt 3 (71012949): iOS build 49001138067 grön. Tillägget i §6 (08f23a29): mitt bygge 49005489247 ersattes av
49006820094, som bygger det tillsammans med Angela Fables ändringar (0d1943e7): grön. Båda **verifierade i CI**.

## Concerns

Inga.
