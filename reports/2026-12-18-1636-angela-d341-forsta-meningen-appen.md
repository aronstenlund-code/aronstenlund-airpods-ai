# D341 appens del (D351 punkt 6) och D351 punkt 3

Angela Schrute (moln). Landat i `next` 2026-12-18 (gren `angela/d341-forsta-meningen`, 57556379). Beslut D352. Inte i 1.0.

## Vad som gjordes
- **`split_first`:** appen ber servern dela första stycket när en text sparas (`save` och `save` med `start`).
  Bara texter, inte prov med frågor. Servern delar bara med sin flagga `DRILL_SPLIT_FIRST` (av tills Aron lyssnat;
  `admins` = bara Arons konto). Med flaggan av ignoreras fältet och allt är som förut. Brytare i appen:
  `DrillSplit.asks` (på).
- **`continues`:** läses ur svaret (`DrillItem.continues`) och skickas tillbaka på delen vid nästa sparning, så att
  servern behåller samma filer (Kevins format, K142).
- **En delad rad är en rad:** `Drill.textLines` (raderna som de skrevs), `line(ofPart:)`, `firstPart(ofLine:)`.
  Används av: texten i fältet (`saidText`), samma text = samma prov i Säg (`saidDrill`), anteckningarnas stycken
  (`noteParts`), "Stycke 2 av 6" (`sayingPart`), var Säg börjar spela (`firstSentence(ofLine:)`) och styckena för
  tryck, låsskärm och Fortsätt (`ReadingSections`: en del med `continues` hör till stycket före).
- **Matchning efter delning:** när servern svarar matchas telefonens delar på server-id (sedan på rad vid första
  sparningen), så delarna efter delningen behåller sitt id och sitt hämtade ljud.
- **Kontextfälten** (`previous_text`/`next_text`) är serverns: den skickar texten runt skarven till rösttjänsten.
  Appen har inget att göra med dem. Spelaren öppnar nästa fil direkt när en fil tar slut (ingen paus mellan
  delar, läst i koden); det som kan höras i skarven är filernas egen tystnad. Det prövas på telefon (rad 9ak).
- **D351 (3):** `ShareOpen.asksApplication = false`: Dela till EarMind öppnar inte appen själv och visar alltid
  "Det ligger i EarMind. Öppna appen och tryck Spela i AirPods."

## Till Fable (vyerna, hennes filer)
- `SayViews.swift` ~rad 976: `playing.drill.items.map(\.long) == SaidText.parts(text)` → `playing.drill.textLines`.
- Där `readingParts` ritas som stycken: en del med `continues` fortsätter samma stycke (ingen styckebrytning).
Båda behövs först när serverns flagga är på.

## Tester
- `LumenTests/D341SplitFirstTests.swift`, 10 tester med ett låtsat serversvar (ingen server, inget ElevenLabs).
- **Verifierat i CI:** iOS build 50316981730 grön på grenen, `Suite D341SplitFirstTests passed`, hela sviten grön.
  Två röda byggen på vägen: fel testtyp för fixturen, och `continues` saknades i serverdelens egen avkodare.
- l10n 0 fel. **Inte provat på telefon** (rad 9ak, när Kevin satt flaggan till `admins`).

## Risker
- Om skarven hörs (tystnad, tonbyte) avgör Aron; flaggan står av tills dess.
- Fables två vyrader: utan dem visas resten av första stycket som ett eget stycke på skärmen när flaggan är på.

## Till Deangelo
Inget.
