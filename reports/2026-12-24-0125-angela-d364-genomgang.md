# D364 – Genomgång av main..next i kärnan (Angela Schrute, moln)

2026-12-24 01:25 (Stockholm). Opus 5.5, effort medium. Gren `angela/d364-genomgang`, landad i `next`.

## Fotnoten
Hastighets fotnot med Kellys ord ("Hur fort EarMind läser upp. Gäller nästa uppspelning.") fanns redan i `next` (c38e9ca2). Den gamla meningen finns inte kvar någonstans.

## Genomgången
Omfång: `git diff main..next` i `Lumen/Core`, `Lumen/App`, `Shared` och `LumenShare`, 31 filer och cirka 2 200 rader.

- **Krascher:** inga `try!`, `as!`, `fatalError`, `.first!` eller tvingade uppackningar har tillkommit (**read in code**).
- **Läckor:**
  - Nya `Task`- och stängningar som sparas håller `self` svagt (`[weak self]` eller `[weak model]`), eller är korta.
  - `startAudioOrGoOn` lämnar en sovande `Task` kvar upp till `startAnswerLimit` efter första svaret. Den håller ingenting och är ofarlig.
  - `ShareViewController.take()` håller kontrollern tills förfrågan är klar, och det är meningen (**read in code**).
- **Swift 6-varningar:** 0 kompilatorvarningar i byggloggen (51452443825). Bygget har varningar som fel.
- **Död kod:**
  - D358: `firstStartConsentGiven` är helt borta, också ur tester.
  - D354: `RepetitionModel.readText` används fortfarande av fältet på Start (`SayViews`), så den är inte död.
  - D351: `RepetitionModel.quotaUsedUpLine` och `SayStartText.openLink` hade inga anropare och är **borttagna**. Katalogen och `compiler.json` är städade, och "Öppna länk" finns kvar eftersom två vyer använder den.

## Rättat (inget nytt beteende)
1. De två oanvända texterna ovan.
2. Nytt test `deletingTheAccountForgetsTheFlashcards` (D353OscarFixesTests): `accountWiped()` tömmer vändkortens sparade läge. Det svarar också på Oscars N6-punkt (2).
3. Angela Fables fynd (rad 774) i `LumenShare/ShareViewController.swift`:
   - Kortet ligger i en `UIScrollView` som är centrerad när kortet får plats och rullar vid största text.
   - Arbetsraden "Lägger det i EarMind" postar `.layoutChanged`, så att VoiceOver hör den.

## Tester
- iOS build 51452443825 (06259ac1): grön, 0 issues, `D353OscarFixesTests` passerade (**verified in CI**).
- Första bygget (13:27) hittade ett fel i mitt nya test: `entry(for:)` ger ett värde för varje prov. Testet läser nu `progress(for:)`.
- l10n check 0 fel, privacy manifest check stämmer.
- Delningskortets rullning och VoiceOver är **inte provade på telefon**.
- Fyra byggen avbröts utan macOS-runner mellan 15:10 och 22:22.

## Kvar (inte rättat, ändrar beteende eller kan inte testas här)
- **D351:** texterna om frågekvoten lever kvar för konton som räknar frågor i stället för krediter:
  - `DrillQuota.line`, grenen som inte gäller krediter;
  - `Drill.swift`: "Du har inga frågor kvar …" (rad cirka 546, 568 och 572);
  - HelpService-texten för 402.
  
  Alla riktiga konton räknar i krediter (D213). Att ta bort grenen ändrar vad ett sådant konto ser, så Deangelo får avgöra.
- `LumenShare/ShareReader.swift` saknar test, eftersom LumenTests inte bygger förlängningsmålet. Ett eget testmål eller en flytt till `Shared/` vore ett beslut.
- `FlashcardStore.entry(for:)` ger ett värde för varje prov, med totalen. Den som vill veta om ett prov har vändkort på gång måste läsa `progress(for:)`. Det är ingen bugg, bara en fälla.
- Oscars N6-punkt (1): `flashcards.forget` saknas på tre `store.delete`-vägar (prov borttaget på annan telefon, vägrat av servern, över kvoten). Jag tar den härnäst.

## Till Deangelo
- Ska frågekvotens gren (D351) tas bort helt nu när alla konton räknar i krediter?
