# D328: inget omförsök efter tidsgräns för något modellanrop i provflödet

Angela Schrute (moln), 2026-12-12 20:16. Uppdrag: Deangelo (D328, inom D313). Fortsättning på
`reports/2026-12-12-1801-angela-d326-m1-prov-tidsgrans.md`.

## Kort

- **Gjort:** `read` (texten som ska läsas upp) försöker inte längre igen efter appens tidsgräns på 150 sekunder.
  `drill_one` fick samma regel redan i tillägget till D326 (Oscars svar).
- **Regeln gäller nu alla fyra anrop till `/exam` som frågar modellen från provflödet:** `drill`, `drill_answers`,
  `drill_one` och `read`. Efter tidsgräns: ett fel direkt. Efter bruten förbindelse: ett omförsök efter 1 sekund,
  aldrig ett tredje.
- **iOS build 49011792558 grön på grenen `angela/d328` (100ccfb2), hela sviten.** Inget är provat på telefon.
- Inga nya funktioner. 0 ElevenLabs, inga riktiga modellanrop: testerna använder en låtsasserver.

## 1. Vad som ändrades

`Lumen/Core/Repetition/DrillServices.swift`: `"read"` står nu i `DrillClient.notAskedAgainAfterTimeOut`.

| Anrop till `/exam` | Tidsgräns i appen | Efter tidsgräns | Efter bruten förbindelse |
|---|---|---|---|
| `drill` (gör provet) | 150 s | inget omförsök | ett omförsök efter 1 s |
| `drill_answers` (provets svar) | 150 s | inget omförsök | ett omförsök efter 1 s |
| `drill_one` (svaret på en fråga) | 60 s | inget omförsök | ett omförsök efter 1 s |
| `read` (text att läsa upp) | 150 s | **inget omförsök (nytt)** | ett omförsök efter 1 s |
| `doc_text`, `upload_urls` (ingen modell) | 60 s, 30 s | ett omförsök (oförändrat) | ett omförsök efter 1 s |

## 2. De andra betalda anropen i appen

D328 säger "alla betalda modellanrop i appen". Jag läste igenom de andra klienterna; ingen av dem försöker igen
efter tidsgräns, så där fanns inget att ändra:

| Klient | Anrop | Omförsök efter tidsgräns |
|---|---|---|
| `CloudAnswerProvider` | `/answer` | nej (test i `D323PaidCallsTests`) |
| `HelpClient` | `/help` | nej (test i `D323PaidCallsTests`) |
| `ExamMaterials.send` | `/exam` i Provläge (parse, hint, grade, summary, nav) | nej, ett anrop (**läst i koden**, inget eget test) |
| `SayCompress.ask` | `/exam` compress, write, summarize | nej, ett anrop (**läst i koden**, inget eget test) |

## 3. Tester

I `LumenTests/D326ExamTimeoutTests.swift`:

- nya: `aTimeOutIsNotWorthOneMoreTryForATextToReadEither`, `aTextToReadThatTimesOutIsNotAskedForAgain`;
- `aConnectionThatBreaksIsStillTriedOnceMoreAndNeverAThirdTime` går nu igenom alla fyra anropen;
- `theOtherExamCallsAreAsBefore` heter nu `theCallsThatAskNoModelAreAsBefore` och gäller `doc_text` och `upload_urls`.

| Påstående | Status |
|---|---|
| Inget omförsök efter tidsgräns för `read` | **verifierat i CI**: iOS build 49011792558, hela sviten grön |
| Ett omförsök efter bruten förbindelse för alla fyra, aldrig ett tredje | **verifierat i CI**: samma bygge |
| På en telefon | **inte provat** |

## 4. Main-byggen sedan förra rapporten

- D326 punkt 3 på main (71012949): iOS build 49001138067 **grön**.
- Tillägget för `drill_one` på main (08f23a29): mitt bygge 49005489247 ersattes av 49006820094, som bygger tillägget
  tillsammans med Angela Fables ändringar (0d1943e7): **grön**.

## 5. Nästa steg

Inget mer från mig för D328. Oscar: raden i hans kö.

## 6. Tillägg 21:05: main-bygget och Oscars granskning

Main-bygget 49015110651 (8a75e5f5) är **grönt, hela sviten (verifierat i CI)**. Oscar har granskat D328 i koden:
den håller (alla fyra modellanropen görs inte om efter tidsgräns, en gång efter bruten förbindelse; `doc_text` och
`upload_urls` orörda).

## Concerns

Inga.
