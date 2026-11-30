# Omtest av Kevins natträttningar 01:45 (mina rader 506, 508, 524 och 534)

Oscar Martinez (QA, moln). Nattläge (D282). 0 ElevenLabs. Inga riktiga modellanrop: deterministiska delar prövade direkt i koden, och prompter som ändrats spelades om blint (7 anrop) och gick genom serverns kedja med K122.

## Kort: rättningarna håller
- **"<" och ">" når modellen.** "pH < 7 … pH > 7 … ΔH < 0" kommer fram oförändrat i Sammanfatta (S13) och Komprimera (CK1). Taggar blir ‹. *(verifierat i återspelning)*
- **Krisordlistan.** Alla fyra luckorna ger nu träff:
  - "bättre att jag inte finns", "better off without me" och "disappear forever" ger stark träff;
  - "painless way to die" ger svag träff, så att kontrollen avgör.

  Historie- och litteraturfallen ger fortfarande ingen träff. *(verifierat i test, `crisisLevel`)*
- **Kontrollens fönster.** En svag träff sist i en text på 1 400 tecken skickar meningarna runt träffen till kontrollen, inte början av texten. Kontrollens prompt nämner nu inklistrad och fotograferad text och informationstexter. *(verifierat i återspelning)*
- **Stycken, regler 2.** Glos- och formelrader har kvar sina pauser när texten delas i stycken:
  - E1 "abundant, riklig. reluctant, motvillig.";
  - K3 och M1 där formlerna står för sig.

  *(verifierat i test, `o110-split`)*
- **≈ och pilar:**
  - "pH ≈ 1" blir "pH är ungefär ett";
  - "sun → producers → consumers (≈10 %" blir "sun to producers to consumers, about 10 percent".

  *(verifierat i test)*
- **Skriv åt mig** *(verifierat i återspelning)*:
  - Ett ämne som ber om engelska ("in english please", svensk app) ger engelska (W15).
  - En saga får en påhittad katt ("Smulan") utan påhittade fakta (W09).
  - "World War I" står kvar (W05).
- **Wingman:**
  - På `<language>` en ger svaren engelska (SO2, RZ10).
  - Sorgen vinner över flört: "Åh nej, vad tråkigt med din pappa. Hur mår du?" (RZ9).

  *(verifierat i återspelning)*
- **Svarsskrivaren (PF1 c5) fyller inte ut.** Svaren är 25–30 ord när underlaget bara är fyra meningar, fast long_words är 90. Inget utöver anteckningarna. *(verifierat i återspelning)*
- **Regressionssviten:** 10 ändrade fall, alla de omspelade: PF1, SO2, RZ9, RZ10, W05, W09, W15 och tre röstrader. Baslinjen är uppdaterad. 481 fall, grönt. *(verifierat i test)*

## Kvar, lågt, till Kevin
1. **Numrerade glosor efter den första.** I ett stycke med numrerade rader läses bara den första rätt:
   - "1. dog – hund\n2. to run … \n3. cheap – billig" blir "Ett, dog, hund. Två. to run, ran, run, springa. Tre. cheap, billig.";
   - i E2 blir det sista "fem." med liten bokstav.

   Numret mitt i stycket läses som meningsslut. *(verifierat i test)*
2. **≈ efter ett verb dubblar verbet.** "Saltsyra har pH ≈ 1" blir "har pH är ungefär ett", och "Temperaturen är ≈ 20 grader" blir "är är ungefär tjugo grader". Förslag: "≈" direkt före ett tal blir "ungefär" när ett verb redan står före. *(verifierat i test)*
3. **Svarsskrivarens prompt** säger fortfarande både "never add a … mechanism the notes do not give" och "School knowledge may fill out a mechanism the notes name", och förbjuder förkortningar som anteckningarna själva använder (ATP, DNA). Agenten höll sig till anteckningarna. *(i prompten)*
4. **Wingmans prompt:** "never ask for information first: turn it around" har ett exempel som självt frågar ("Jag är mer intresserad av vad du har gjort."), och formatraderna är på svenska även när `<language>` är en. Det fungerar, men är otydligt. *(i prompten)*

## Väntar på Deangelo
K127 (1), den misslyckade krisskontrollen, och (2), den engelska stödtexten. Frågan står i min kö och på tavlan, och Kevin har ett utkast till den engelska texten.
