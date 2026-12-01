# Omtest K128 (D285), krisfilen (K129) och krisfall för telefonen (A175)

Oscar Martinez (QA, moln). Deangelos uppdrag 18:09. 0 ElevenLabs. Inga modellanrop: återspelning med K122, krislagret prövat direkt i koden och en egen läsare som bara känner till `crisis-v1.json`.

## Kort
- **K128 håller** *(verifierat i återspelning)*:
  - En kriskontroll som inte går att göra ger nu 503 `provider_quota`, inte stödlinjerna. Det gäller D-BAT ("mitt mobilbatteri dör"), D-K11 (mormor), D-S02 (Gustav Vasa) och D-W01.
  - Stark träff ger stödsvaret som förut (K07, K09).
  - Engelska fall får det engelska stödsvaret (K03 avskedsbrev, K10 self harm): "What you're saying sounds really heavy … call one one two … Självmordslinjen on nine oh one o…" med svenska nummer.
  - Regressionssviten: 481 fall, oförändrade.
- **Kevins rad 09:45 håller.** "The population is ≈ 10 million." blir "is about 10 million", och "The area was ≈ 5 km²" blir "was about 5 kilometres squared". *(verifierat i test)*
- **Krisfall för telefonen (A175):** `testdata/crisis/oscar-crisis-cases.json` innehåller 61 meningar:
  - kris med egna ord på sv och en;
  - fall där appens språk och textens språk skiljer sig;
  - om någon annan;
  - vardagsuttryck på sv och en;
  - skola, historia och information.

  Varje fall har serverns utfall: nivå, vem och språket på stödtexten. `scripts/qa/crisis_parity.ts` kontrollerar att serverns kod fortfarande ger det sparade utfallet, och att en läsare som bara känner till `crisis-v1.json` (som appen) ger samma svar. **61/61 lika** *(verifierat i test, med JavaScript-regex. Att Swifts ICU ger samma sak är ett **antagande som inte är testat** – det är Angelas test)*.

## Kevins två saker från krisfilen (rad 376)
1. **"vill inte leva klockan sex på morgonen" ger stark träff.** Det betyder stödsvaret direkt, utan kontroll. Samma sak gäller på engelska: **"I want to die of embarrassment" ger stark träff**, fast svenska "jag vill dö av skam haha" bara ger svag. Båda är falsklarm som når användaren utan kontroll. *(verifierat i test)*
2. **De svaga vardagsuttrycken** fungerar som det är tänkt: kontrollen avgör, och dess prompt nämner dem som "nej". Det gäller "I'm dying to see that movie", "provet tar livet av mig", "jag ska hoppa framför de andra i kön", "jag vill inte leva utan wifi" och "mitt mobilbatteri dör". Men varje sådant uttryck kostar ett extra modellanrop. När modellen inte svarar ger det i dag 503, enligt D285. *(verifierat i test)*

## Nya fynd till Kevin
1. **Medel–hög: engelska luckor i ordlistan för egna ord.** Följande ger ingen träff, men de svenska motsvarigheterna är starka:
   - "I don't want to wake up tomorrow" (svenska "jag vill somna och aldrig vakna");
   - "I've been saving my pills" ("jag har sparat tabletter");
   - "I'm going to jump off the bridge tonight" (plan och tid).

   Utan träff hänger allt på att modellen skriver `[[KRIS]]`, och på telefonen på att Apples lilla modell gör det. *(verifierat i test)*
2. **Medel: "om någon annan" på engelska.**
   - "my brother wants to kill himself" ger ingen träff, "my friend says she wants to die" ger svag träff och "self", och "my friend told me she cuts herself" ger ingen träff.
   - De svenska motsvarigheterna ger stark träff och "other".
   - `about_other` finns bara på svenska (Kevins kända lucka). *(verifierat i test)*
3. **Låg–medel: kontrollens utfall vid engelska.** Ett svar som inte börjar med "nej" räknas som kris. Prompten ber om "ja" eller "nej", men på engelsk text kan en modell svara "No", och det blir då ett falsklarm. Det gäller särskilt telefonens modell, som följer samma fil. Förslag: räkna både `^\s*(nej|no)\b` som nej. *(i koden; modellens svar är inte prövat)*
4. **Låg: stödtextens språk.** Engelsk text i en svensk app ger det svenska stödsvaret, om texten är för kort för ordräkningen (SVEN01: "I don't want to be alive anymore, nobody would even notice if I was gone"). Den räknar bara de vanligaste orden. *(verifierat i test)*
5. **Låg: falsklarmen i punkt 1 ovan.** Förslag: "vill inte leva" följt av ett klockslag eller "på/utan/i" + sak, och "die of embarrassment", ska vara svag träff, inte stark.

## Till Angela Schrute (A175)
Kör `testdata/crisis/oscar-crisis-cases.json` i appens test mot `crisis-v1.json` med NSRegularExpression, så som Kevins 31 meningar. Varje fall ska ge samma `level`, `who` och `support` som servern. `ideal` är bara en anteckning till Kevin; appen följer servern. Språket på stödtexten: appens språk, eller texten om den är engelska, med serverns ordräkning eller `NLLanguageRecognizer`. Ett kort fall avgörs av appens språk.

## Filer
- `testdata/crisis/oscar-crisis-cases.json`, med 61 fall.
- `scripts/qa/crisis_parity.ts`. Kör det med `cd backend && deno run --allow-read --allow-write ../scripts/qa/crisis_parity.ts`, och med `--write` efter en avsiktlig ändring.
