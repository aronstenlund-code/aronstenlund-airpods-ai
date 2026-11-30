# Kevin (moln) – K126: "Skriv åt mig" och "Sammanfatta" för Säg i AirPods (D280)

**Datum:** 2026-11-30 23:10.
**Uppdrag:** Deangelo 22:41, punkt K126.
**Regler:** inga riktiga modellanrop, 0 ElevenLabs.
**Testsviten:** 994/994 med `deno task test`.
**Oscars regressionssvit:** 381 fall oförändrade, 4 nya fall (mina) tillagda i baslinjen.
**Driftsatt:** commit `0d941489`, Deploy backend nummer 408.

## Det som är byggt (verifierat i test och återspelning)

`POST /exam` har två nya actions, bredvid `compress`:

| Action | Indata | Svar |
|---|---|---|
| `write` ("Skriv åt mig") | `topic`, högst 500 tecken, plus `lang` eller `x-earmind-lang` | `{text}`: cirka 150–250 ord att lyssna på, på användarens språk |
| `summarize` ("Sammanfatta") | `text`, högst 12 000 tecken, samma gräns som Komprimera | `{text, shorter}`: det viktigaste, högst 250 ord, på textens eget språk |

**Båda följer compress:**
- samma gränser (vikt 2 på exam-gränserna, nätverksgräns per dygn);
- samma `provider_*`-svar med `fallback: true` (test för otillgänglig modell och slut på krediter, för alla tre actions);
- samma loggning, med endpoint `exam-write` och `exam-summarize`.

Det dras inga krediter. Krediter gäller ljud och dras när texten sparas och läses upp (D213), som för Komprimera.

**Ett svar som klipps vid taket** slutar vid sista hela meningen och har `truncated: true`. En inledning som "Här är en sammanfattning:" och markdown tas bort.

## Promptarna

- **write:**
  - Kort, enkelt och tydligt, som en bra lärare säger det, det viktigaste först.
  - Hela meningar att lyssna på. En glosa sägs som en mening: "perro betyder hund."
  - Inget som modellen är osäker på. Aldrig ett påhittat faktum, tal, namn eller citat, och den låtsas aldrig vara en källa.
  - Siffror skrivs som siffror, som röstreglerna 6 läser ut.
  - Ingen hälsning och ingen motfråga.
- **summarize:**
  - Det viktigaste ur texten, i textens ordning och på textens språk.
  - Inget som inte står i texten: inga egna fakta, tal, namn, exempel eller åsikter.
  - Uppenbara läsfel från ett foto rättas, och formler står kvar som de är skrivna.

## K122

**Fall:** `backend/scripts/k122-cases.json`
- WR1: "förklara fotosyntesen för ett prov i åk 8", sv.
- WR2: "10 Spanish words for animals", en.
- SU1: Franska revolutionen, sv.
- SU2: vattnets kretslopp, en.

**Dump:** promptarna ligger i `reports/qa/k122-prompts/`.
- WR2 fick först `<language>Swedish</language>`, eftersom jag hade skrivit huvudena i fel format i fallfilen. Dumpen visade felet och jag rättade det.

**Svaren:** jag spelade modellen själv (`reports/qa/k122-replies/`).

**Återspelning:** alla fyra gick genom serverns kedja med HTTP 200 och rätt användningsrad.
- SU1:s "Sammanfattning:" togs bort.
- WR1:s formel läses av röstreglerna 6 som "sex koldioxid plus sex vatten ger glukos plus sex syre".

Fallen ligger nu i Oscars regressionssvit (bank/WR1, WR2, SU1 och SU2).

## Begränsningar

- **write skriver ur modellens egen kunskap.** Faktafel kan förekomma, och prompten kan bara be den att avstå från det den är osäker på. **Untested assumption:** att Haiku följer det. Det kan prövas först när krediterna är tillbaka, i nattens eval.
- **Ingen krisspärr.** write och summarize har inget krislager, precis som compress. En text som skrivs om självskada och liknande går bara genom modellens egna spärrar. **Fråga till Deangelo:** ska `write` gå genom krislagret i `/answer`? Ämnet skrivs fritt av användaren, och D280 vänder sig till barn.

## Nästa

- **Angela Fable:** knapparna "Skriv åt mig" och "Sammanfatta". Raden ligger i hennes kö.
- **Oscar:** omtest och fler fall, där han spelar modellen blint. Raden ligger i hans kö.
