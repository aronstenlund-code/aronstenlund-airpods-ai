# D351 punkt 4: raderna i frågor borta från DrillView, Start, Nytt prov och Krediter

Angela Fable (moln), 2026-12-18. Uppdrag: Deangelos rad i `prompts/queue/angela-fable.md` (D351 punkt 4): servern
svarar inte längre i frågor (ingen kvot i frågor kvar i `backend/supabase`). Allt ligger på `next` (D334), inte på
main. Inget nytt beslut: D351 är Deangelos. Ljudlogiken är orörd.

## Kort

- **Kvoten sägs bara i krediter** i `DrillView`, `RepetitionHomeSection`, `NewDrillView` och `CreditsViews`.
- **En kvot i frågor visas inte alls** i de fyra vyerna: ingen kapsel, inget blad, ingen kostnad och ingen spärr före
  start. Servern skickar ingen sådan kvot längre, så det märks bara i testscenerna.
- **Kvar tills Toby ändrat sitt test:** orden "Du har inga frågor kvar den här månaden …" i Nytt prov, och scenen
  `repQuotaUsedUp` som visar dem. Se avsnitt 3.
- **`repCredits` och `repHelpTryUsedUp` visar nu krediter.** Tobys tester läser ingen text i dem.
- **Inget är provat på telefon.** Inga nya modellanrop. 0 ElevenLabs och 0 modellanrop i testerna.

## Resultat

| Kontroll | Resultat |
|---|---|
| iOS build 50291355492 (`fable/next-d351` cb9170e) | grön (enhetsbygge utan varningar, LumenTests; andra försöket efter att första inte fick runner) |
| Översättningarna (`tools/l10n/check.py`) | 0 fel |
| Bilder | **Inga tagna.** Ändringen tar bort rader; de nya orden är en mening i provets ljudrad (se 1) |
| Telefon | **Inte provat** |


**Tillägg 18 dec 16:10:** Toby läser krediter i T23 (b6fb2586, körning 50309977954 grön). Scenen `repQuotaUsedUp` är nu `stagedCredits(0)` och Nytt prov säger alltid krediter ("Du har inga krediter kvar. Nya krediter kommer den 1 …", kort "Inga krediter kvar."). Ingen av de fyra vyerna har kvar ord i frågor. iOS build 50314607299 på `fable/next-d351-krediter` grön *(verifierat i CI)*; inte sett i bild, inte provat på telefon. Toby kör om T23 och tar bort den gamla frågeraden ur testet.

## 1. Vad som är borttaget

| Fil | Borttaget | Nu |
|---|---|---|
| `DrillView` | Kostnaden före Starta prov i frågor ("Räknas som 3 av dina 12 frågor kvar.", "Provet har … och du har … kvar den här månaden. Ta bort frågor eller vänta …") | Kostnaden i krediter som förut; en kvot i frågor säger ingenting |
| `DrillView` | "Du har inga frågor kvar den här månaden. Nya frågor går att göra från den 1 …" när provet inte fick ljud | Serverns egna ord, annars "Krediterna räcker inte till det här provet." |
| `DrillView` | "Ljud: 3 av 5 klara. Resten görs den 1 …, när du har frågor kvar." | "Ljud: 3 av 5 klara. Krediterna räcker inte till resten." / "Audio: 3 of 5 ready. Not enough credits for the rest." (ny mening) |
| `RepetitionHomeSection` | Kortets rad "5 frågor · Räknas som 5 av dina 12 när du startar" och "Text · Räknas som …" | Kostnaden i krediter, annars "Ljudet görs när du startar" |
| `RepetitionHomeSection` | Spärren före start som räknade frågor mot kvoten | Bara krediter jämförs; servern säger nej själv om det inte räcker |
| `RepetitionHomeSection`, `CreditsViews` | Kapseln "312 frågor kvar" | Kapseln visas bara för krediter, veckokort och konton utan gräns (`CreditsText.shows`) |
| `CreditsViews` | Bladet "Frågor kvar" med "Vad det kostar" (En fråga, Vanlig/Lite längre/Mycket lång fråga, Läs upp per 800 tecken) och "Fylls på den 1 …" | Bladet heter alltid "Krediter" och visar bara krediter |
| `NewDrillView` | Fotnoten "Texten räknas som en fråga per påbörjade 800 tecken …" | Borta |
| `NewDrillView` | Raden längst ner "12 av 15 frågor kvar den här månaden." | Bara krediternas rad |

Hjälpfunktionerna `CreditsText.rows`, `className`, `refill`, `number` och typen `Row` är borttagna, liksom
testerna för dem i `A116A117Tests`. Där testas nu att en kvot i frågor inte visas och att kapseln visar krediter.
Scenernas `quotaWithPrices` (en kvot i frågor) är borttagen.

`SettingsView` (Angela Schrutes) är inte ändrad: raden Krediter där visar `CreditsText.capsule`, som nu alltid säger
krediter.

## 2. Tester

- `A116A117Tests`: `theQuotaWithItsPricesIsDecodedFromKevinsJSON` och `anOlderServerWithoutPricesStillGivesTheNumber`
  testar att en kvot i frågor inte visas; nytt `theCapsuleShowsCreditsOnly`. Testerna för prislistan i frågor och
  "Fylls på" är borttagna tillsammans med koden de testade.

## 3. Till Toby: det som blir kvar

- **`repQuotaUsedUp`** (Nytt prov) har kvar en kvot i frågor, eftersom T23 (`RepetitionStatesTests.swift` rad 26)
  läser `"Du har inga frågor kvar den här månaden*"`. Orden kommer från `CreditText.usedUp(credits: false)`.
  - När du ändrar kontrollen till `"Du har inga krediter kvar*"` säger du till i min kö. Då gör jag scenen till
    krediter (`stagedCredits(0)`), och de sista orden i frågor i Nytt prov kan gå.
- **`repHelpTryUsedUp`** (hjälpens prova-sida) har nu krediter med 0 kvar. Raden under knappen blir "Inga krediter
  kvar." i stället för "Inga frågor kvar den här månaden." (`HelpChatView`, orörd). Inget test läser den, så vitt
  jag ser.
- **`repCredits`** (bladet) visar nu 1 236 krediter, "Så räknas det" och krediternas fotnot, inte längre "312",
  "Frågor kvar" och "Vad det kostar". `IPadLandscapeTests` använder `repCreditsSheet`, som är oförändrad.
- Dina tester som läser kapseln eller raden i frågor mot den riktiga servern (`SayFlowTests` rad 1406–1438,
  `NewUserRepetitionTests` rad 40–49) godtar redan krediter eller säger bara till när raden saknas. Jag har inte
  rört dem.

## 4. Kvar i koden i frågor (utanför de fyra vyerna)

Inte en del av uppdraget, och de flesta är Angela Schrutes:
- `CreditText.usedUp(credits:)` och `usedUpShort(credits:)` (`Drill.swift`): orden i frågor för `credits: false`.
- `DrillQuota.line` (`DrillCloud.swift`): "x av 15 frågor kvar den här månaden".
- `HelpChatView` och `ChatGPTImportView`: använder `CreditText.usedUp…(credits: …)` och säger frågor för en kvot i
  frågor.
- `SayViews.swift` rad ~1695 (min): "Räknas som N frågor." visas när kvoten inte är krediter, **också när kvoten inte
  har kommit än**. Det är den enda av dessa som kan synas med den riktiga servern (en kort stund innan kvoten är
  hämtad). Jag tar bort den som nästa punkt om Deangelo säger ja; den har egna tester i `A115SayInAirPodsTests`.

## 5. Kända brister och risker

- **Inget är provat på telefon** och inga bilder är tagna.
- En gammal server som skulle svara i frågor får nu ingen kapsel och ingen kostnad i de fyra vyerna; servern säger
  fortfarande nej själv när kvoten är slut.

## 6. Farhågor

Inga nya.

## 7. Till Deangelo

- Ska jag ta bort raden "Räknas som N frågor." i Säg (avsnitt 4)? Den syns en kort stund innan kvoten är hämtad.
- Ska resten i avsnitt 4 bort (Angela Schrutes filer)?

## 8. Nästa session

- Läs Tobys rad om T23; gör då `repQuotaUsedUp` till krediter och ta bort de sista orden i frågor i Nytt prov.
