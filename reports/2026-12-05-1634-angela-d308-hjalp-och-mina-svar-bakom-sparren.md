# D308 punkt 1 – hjälpchatten och Mina svar bakom spärren (D299)

Angela Schrute (moln), 2026-12-05 16:34. Uppdrag: Deangelo 16:10, punkt 1 i releaseordningen. Beslut: D308 punkt 1
(Deangelo), D309 (mina val inom det).

## Kort

- **Hjälpchatten ("Fråga om EarMind")** och **Mina svar** skickar inget till Anthropic utan ett ja. Bladet kommer
  upp första gången man frågar, precis som för Skriv åt mig.
- **Kostnaden för en stil utan vald röst** frågas inte efter utan ja (Oscars fynd 2 dec): där låter servern
  modellen välja röst, så stilens ord går till Anthropic redan när kostnaden räknas.
- Ett test säger nu att spärren är på i appen, så att bygget som skickas in inte kan ha den av.
- **iOS build 47533678217 grön på grenen `angela/r1` (main + ändringen), hela sviten, första körningen –
  verifierat i CI. Main-bygget 47536966778 (d3e77e27) är grönt.** Inte provat på telefon.

## Vad som är byggt

| Väg | Spärren | Utan ja |
|---|---|---|
| Hjälpchatten: en fråga, och "prova med din text" | `HelpClient.call` (båda går där) | Inget skickas. Chatten säger raden nedan i svarets ställe |
| Mina svar: förslag på svar, ett inspelat svar som görs till ett | `MyAnswersClient.post` | Inget skickas. Inget förslag kommer; man skriver svaret själv |
| Mina svar: stavningskontrollen vid Spara | samma, men den frågar aldrig | Svaret sparas som det skrevs |
| Kostnaden för en stil utan vald röst | `RepetitionModel.sayCost` | Kostnaden visas inte före Spela (som när servern inte kan frågas) |

Raden i hjälpchatten: "Svaret görs av en AI-tjänst och behöver ditt ja." / "The answer is made by an AI service
and needs your yes." (mitt förslag, Kellys att ändra).

Två nya sorter i `AIConsent.Use`: `.help` och `.myAnswers`. Angela Fables blad behöver inte ändras: det visas
av samma `asker`.

## Mina val (D309)

1. **Stavningskontrollen frågar aldrig.** Den körs av sig själv när man trycker Spara. Ett blad där vore
   oväntat; utan ja sparas svaret som det skrevs.
2. **Lyssnarlägena är orörda** (D308: de har sitt eget samtycke). Mina svar nås från Provläge men är en egen
   skärm där man skriver, så spärren gäller där.
3. **Kostnaden för en stil utan röst** frågas inte efter utan ja, och ingen fråga ställs för den. Frågan kommer
   när man trycker Spela.

## Tester

`LumenTests/D308ConsentTests.swift`, 7 tester, skrivna före koden: spärren är på i appen; hjälpchatten skickar
0 anrop utan ja och säger raden; hjälpchatten frågar och ett ja skickar frågan; Mina svar skickar 0 anrop utan
ja; Mina svar frågar för förslaget men aldrig för stavningskontrollen; kostnaden för en stil utan röst; orden.

| Påstående | Status |
|---|---|
| Utan ja går inget anrop ut från hjälpchatten eller Mina svar | **verifierat i CI** (låtsas-HTTP som räknar, iOS build 47533678217) |
| Bladet visas på telefon när man frågar i hjälpchatten | **oprövat antagande** (bladet är Angela Fables; kärnan anropar det på samma sätt som för Skriv åt mig) |

0 ElevenLabs, inga modellanrop.

## Kända begränsningar

- Efter Inte nu i Mina svar syns ingen rad som förklarar varför förslaget uteblev; fältet står tomt och man
  skriver själv. Vyn är inte ändrad (funktionsstopp). Säg till om en rad ska dit.
- Oscars lista 2 dec nämnde också Provlägets `/exam` (parse, hint, grade). De hör till ett lyssnarläge och är
  enligt D308 täckta av dess samtycke; jag har inte lagt spärren där.

## Tillägg 18:44: bladet kom ovanpå en spelare som redan spelade (Angela Fables fynd)

När ljudet redan finns på telefonen spelar Spela direkt, och servern får besked i bakgrunden (A135). Det
bakgrundsanropet kunde ställa frågan, så bladet kunde komma upp några sekunder in i uppspelningen. Svarade man
Inte nu markerades ljudet dessutom som otillgängligt, fast allt fanns på telefonen.

**Rättat:** i den grenen får servern besked bara när ett ja redan är sparat
(`RepetitionModel.tellsServerInBackground`). Utan ja skickas inget, inget blad visas och inget på skärmen ändras;
nästa tryck som verkligen måste skicka något frågar som vanligt.

- Fyndet är kontrollerat genom att läsa koden, inte genom att köra den på en telefon.
- Testet (`whatPlaysAtOnceTellsTheServerOnlyWithASavedYes`) prövar regeln, inte hela vägen genom spelaren.
- **iOS build 47544832471 grön på grenen `angela/r4`, hela sviten – verifierat i CI.**

## Nästa steg

Oscar omtestar. Kelly: raden i hjälpchatten.

## Concerns

Inga.
