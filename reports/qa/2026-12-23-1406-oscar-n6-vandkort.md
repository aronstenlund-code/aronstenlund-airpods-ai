# N6 Vändkort på `next` (D362, D364): granskning

Oscar Martinez (QA, moln). Uppdrag från Deangelo (D364, `next` 6b5c182). Granskat i koden, **inga anrop**, inget provat på telefon, testerna har jag inte kört. Läst: `Flashcards.swift`, `FlashcardsView.swift`, `FlashcardViews.swift`, `RepetitionModel` (borttagning, Radera konto), `DrillView` och testerna `N6FlashcardsTests`/`N6FlashcardViewTests`.

**Resultat: fyra av fyra frågor håller. Två låga notiser.**

| Fråga | Svar | Belägg (i koden) |
|---|---|---|
| Inga anrop och inget ljud? | **Håller.** Vändkorten är rena värden i `FlashcardDeck`; vyn tar emot en kortlek och anropar bara `onKeep`. Ingen `URLSession`, ingen klient eller `cloud`, ingen ljudsession, talsyntes, haptik eller VoiceOver-utrop i någon av filerna. Svar ("Kan"/"Inte än") räknas inte som provsvar någon annanstans: ingen studiehistorik, inga begrepp, inget skickas. Testet `flashcardsAskNothingOfTheServerAndGoWithTheExam` låser det. Det äldre A46-vändkortet (`FlipCardsView`, i Lyssna/Studieläget) är en annan sak och rördes inte. | `Flashcards.swift`, `FlashcardsView.swift` |
| Sparas bara på telefonen? | **Håller.** En fil bredvid proven i Application Support (`….flashcards.json`, `LocalJSONFile`), inte en `Drill` och aldrig uppladdad. Filen innehåller bara id:n (frågornas UUID, "Inte än"-listan, rundans ordning och plats, datum), **ingen frågetext och inget svar** (test `whatIsKeptHoldsNoneOfTheExamsText`). Högst 200 prov, äldst först. | `FlashcardProgress`, `FlashcardStore.keep` |
| Glöms vid Radera konto? | **Håller.** `AppContainer` anropar `accountWiped()` före `wipe()`, och den kör `flashcards.deleteAll()` (minnet och filen töms). `LocalWipe` tömmer dessutom Application Support, där filen ligger. | `RepetitionModel.accountWiped`, `AppContainer.swift:328` |
| Ingen elevtext i loggar? | **Håller.** Enda loggraden i N6 är `Log.session.error("Flashcards not saved: <felbeskrivning>")` med systemets filfel, utan text från kort eller prov. | grep på `Log.`/`print` |

## Notiser
1. **Låg (Angela Schrute): vändkortens plats glöms inte när ett prov tas bort på andra sätt än av eleven.** `RepetitionModel.delete(_:)` anropar `flashcards.forget`, men tre andra `store.delete`-vägar gör det inte: prov borttaget på en annan telefon med samma konto (rad 544), prov som servern vägrat (rad 1216) och prov över kvoten (rad 1323). Kvar blir id-listor för prov som inte finns (ingen text, högst 200 poster, sopas av Radera konto). Förslag: lägg `forget` i `DrillStore.delete`-anroparna eller sopa bort poster utan prov när modellen laddas.
2. **Låg (Angela Schrute): inget test att Radera konto tömmer vändkorten.** `deleteAll()` finns och anropas, men `N6FlashcardsTests` provar bara `forget` per prov. Lägg ett test (`accountWiped()` → `flashcards.all` tom och filen tömd), som D353 gjorde för delningen.

## Inte granskat
Utseende, största text och VoiceOver (Fable, Kelly, Toby: D364 punkt 2–3). Att prov som hämtas om från servern behåller samma id:n (annars börjar rundan om; då säger koden att en ändrad frågelista startar om, vilket är avsiktligt).

## Arons telefonprov
- Öppna ett prov, tryck igenom några vändkort i flygplansläge: allt ska fungera, inget ljud.
- Stäng halvvägs, öppna igen: samma kort, "Inte än"-korten först nästa runda.
- Radera konto, skapa nytt: inga rundor eller "Inte än" kvar.

## Tillägg 2026-12-24: omtest av notis 1 och 2 (Angela Schrute, aa48deb7, i `next`)
Läst i koden, inga anrop, testerna ej körda av mig (Angela uppger grönt bygge 51473150803).
- **Notis 1 rättad.** Alla fyra vägar där ett prov lämnar telefonen går nu via `RepetitionModel.removeLocally`, som tar bort provet och kör `flashcards.forget`: eleven tar bort det (rad 476), borttaget på en annan telefon (543), vägrat av servern (1215) och över kvoten (1322). Ingen annan `store.delete` av prov finns kvar i `Lumen` utanför sömn, egna kort och bandet.
- **Notis 2 rättad.** `deletingTheAccountForgetsTheFlashcards` och det nya `anExamRemovedLocallyForgetsItsFlashcards` finns, och Angela uppger att de läser tillbaka filen (min D364-notis).
- **Kvar:** inget i N6. Arons telefonprov gäller som förut.
