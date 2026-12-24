# D365: "Spela in själv" bort från Start (Angela Fable, moln)

Gren `fable/next-d365` från `next` 72c444f. Deangelos D365 (ja till Kellys genomgång 3 punkt 1, `docs/design/genomgang-1-1.md` §24 på `main`). Flödet orört, ljudlogiken orörd.

## Vad som gjordes

- Raden **Spela in själv · Helt gratis** (`OwnDeckEntryRow`, id `home.ownDecks`) är borta från Start, både i listan (sektionen med Prov från din skola, I natt, Fler lägen) och på tomma Start (raderna under Nytt prov). `RepetitionHomeSection.swift`.
- Den ligger kvar i **Nytt prov** (id `newDrill.ownDecks`), oförändrad.
- Vägen dit från bladet när servern säger nej (A165, `OwnDecks.openRequested`) är kvar: Start öppnar fortfarande Spela in själv därifrån.
- "Spela in" heter redan så i Fler sätt (`SayStartText.title(.record)`) och på bandkortet (`SayStartText.short(.record)`); ingen ändring.

## Testresultat

- iOS build 51551440226 (4f91e9a): **grön** (enhetsbygge med varningar som fel + LumenTests; fem försök utan runner först) — **verified in CI**.
- Bilder iPhone 17 Pro, sv/en, ljust/mörkt, `repSayStart repHome repHomeEmpty repNewFits` (run 51556845911, 4f91e9a, gren `fable/screens-d365-3`): Start utan raden (tomma Start börjar med Prov från din skola), Nytt prov med Spela in själv · Helt gratis — **verified in picture, simulator**.
- Inte på telefon.

## Risker

- Tobys E2E-tester letar `home.ownDecks` på Start (`AppTests/E2E/Screens/OwnDeckFlowTests.swift:68`, `SayEasyFlowTests.swift` kring rad 779). De ska gå via Nytt prov (`newDrill.ownDecks`) → rad i Tobys kö. Hans kod, inte rörd.

## Farhågor

Inga.

## Nästa session

- Kelly: granska bilderna.
- Toby: flytta E2E-ingången till Nytt prov.
