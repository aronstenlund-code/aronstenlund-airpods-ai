# D335: uppläsningen i örat – genomgång och de tre största bristerna

Angela Schrute (moln), 2026-12-13 15:08. Uppdrag: Deangelo, D335 (Aron 14:03: uppläsningen i örat och designen först).
Mina val står i D338. Koden och dokumenten ligger på `next`, inte på main (D334).

## Kort

- **Jag har gått igenom hela vägen från anteckningar till ljud i koden** och listat 18 brister (§2).
- **De tre största i kärnan är rättade:** appen väntade själv i onödan före första ljudet, "Fortsätt" fanns inte för
  anteckningar som är ett enda stycke, och två tryck på AirPods avslutade sådana anteckningar.
- iOS build 49117118169 grön på grenen `angela/upplasning` (1d53888e), hela sviten, med 25 nya tester. Landat i `next`.
- **Inget är provat på telefon.** Hur många sekunder det tar till ljud, och om det håller med låst skärm, vet ingen
  förrän Aron har provat. Raderna står i hans lista, avsnitt 9.
- **Målet 30 sekunder är inte uppmätt.** Det mesta av väntan som är kvar ligger hos servern (Kevin) och i antalet
  tryck på skärmen (Kelly och Fable). Jag har skrivit till alla tre.
- **N6 vändkort är pausad** enligt D335. Grenen `angela/n6-vandkort` (bc4aa834) är sparad, bygget grönt, inte landad.
- Inga nya modellanrop. 0 ElevenLabs och 0 modellanrop i testerna.

## 1. Vägen i dag

| Väg | Tryck från Start till ljud | Modellanrop | Kommentar |
|---|---|---|---|
| Säg i AirPods, skriva eller klistra in | 3 (Skriv, fältet, Spela nu) | Nej | Texten läses som den står |
| Säg i AirPods, fota en sida | cirka 6 (Skriv, "eller fota en sida", kameran, Kolla texten, Klar, Spela nu) | Nej, texten läses ur bilden på telefonen | Man måste gå igenom bladet Kolla texten |
| Nytt prov › Läs upp texten | 6–8, med en kontrollskärm | Ja, som förut (texten städas) | Inte vägen till 30 sekunder |

Efter Spela nu händer det här för en ny text: appen sparar och startar texten hos servern i ett anrop, servern gör
ljudet rad för rad, appen frågar servern om ljudet är klart, hämtar filen och spelar. En ljudfil är en rad i
texten (fram till en radbrytning). Ett stycke är en eller flera rader.

## 2. Bristerna

Störst först inom varje grupp. "Läst" betyder läst i koden.

**Kärnan (min del)**

| | Brist | Läge |
|---|---|---|
| K1 | Appen väntade själv upp till cirka 4 sekunder före första ljudet: den frågade servern var 3:e sekund, och spelaren tittade efter filen en gång per sekund | **Rättat** (§3) |
| K2 | En text vars ljud redan fanns hos servern var tyst tills alla stycken var hämtade | **Rättat** (§3) |
| K3 | Svaret på Spela sa vad som redan var klart, men appen frågade servern en gång till innan den hämtade | **Rättat** (§3) |
| K4 | "Fortsätt" fanns bara från andra stycket. Anteckningar som är ett enda stycke (en paragraf utan radbrytning, till exempel en fotad sida med tät text) gick aldrig att fortsätta | **Rättat** (§4) |
| K5 | "Fortsätt" började från styckets början, hur långt stycket än var | **Rättat** (§4) |
| K6 | Två tryck på AirPods i anteckningar med ett stycke avslutade hela texten och glömde platsen. Tre tryck läste om allt | **Rättat** (§5) |
| K7 | Uppspelning med låst skärm är inte provad på telefon (D209) | Arons lista 9d–9n |
| K8 | Kommer inte nästa styckes ljud mitt i en text (nätet borta) står spelaren tyst utan slut. Inget hörs i örat | Inte rättat. Behöver ett beslut om vad som ska höras |

**Servern (Kevin)**

| | Brist | Läge |
|---|---|---|
| S1 | Appen gör en ljudfil per rad (radbrytning), utan längsta längd. En lång första paragraf är alltså en enda fil, och första ljudet kommer först när hela den är gjord. En fotad sida med tät text blir en enda paragraf | Skrivet till Kevin |
| S2 | Appen fick fråga om och om igen om ljudet var klart. Servern kunde i stället hålla svaret tills nästa fil är klar | Kevin har byggt det (`wait_ms`, hans gren `kevin/next-forsta-ljudet`, inte driftsatt). Appens sida är byggd (§3) |

**Vyerna (Kelly designar, Angela Fable bygger)**

| | Brist | Läge |
|---|---|---|
| V1 | Efter ett foto finns ingen väg rakt till ljud. Bladet Kolla texten har bara Avbryt och Klar, sedan Spela nu på Start | Läst av mig. Skrivet till Kelly |
| V2 | Spela på en text med sparad plats börjar från början och skriver över platsen. Bara den lilla raden under Senaste fortsätter. Kellys egen design (Ke98 §7, andra punkten) är inte byggd | Läst av mig. Skrivet till Kelly och Fable |
| V3 | Raden "Fortsätt" syns bara på valsidan under de tre korten, inte när skrivkortet är öppet | Läst av hjälpagent |
| V4 | Fältet får inte markören när skrivkortet öppnas, så det blir ett tryck till | Läst av mig |
| V5 | Fil och länk ligger tre tryck in, under Mer › + | Läst av hjälpagent |
| V6 | Ger appen upp väntan på ljudet står felraden bara på skärmen. Med låst skärm hörs ingenting | Läst av mig. Beslut behövs (§7) |
| V7 | Den stora läsaren saknar hastighet och stegar per mening, medan AirPods stegar per stycke | Läst av hjälpagent |
| V8 | Foton som inte går att läsa in tappas utan ett ord | Läst av hjälpagent |

Vyerna har jag inte sett i bild. Det som står "läst av hjälpagent" har jag inte kontrollerat själv.

## 3. Rättat: snabb start

Fem ändringar, alla i appen:

- **Svaret på Spela används.** Det som servern säger är klart hämtas direkt, utan en fråga till.
- **Varje fil sparas när den kommer.** Första raden går att spela medan resten hämtas.
- **Appen frågar oftare medan någon väntar.** Efter Spela, och när spelaren står still vid ett stycke, frågas servern
  efter 1 sekund i stället för 3, högst 30 gånger. Sedan som förut. Ljud som följs i bakgrunden skyndas inte.
- **Spelaren tittar efter sin fil fyra gånger per sekund** i stället för en.
- **Servern får hålla svaret tills nästa fil är klar** (Kevins `wait_ms`, upp till 8 sekunder). Appen ber om det
  medan någon väntar, och direkt efter svaret på Spela. Då vet appen om filen inom ett ögonblick, med färre frågor.
  Servern i drift kan det inte än. Den svarar direkt, och då gäller en fråga i sekunden som ovan.

Väntan i appen var som mest cirka 4 sekunder (3 + 1) och blir som mest cirka 1,25 (1 + 0,25). Siffrorna är räknade
ur koden, inte mätta på telefon. Tiden hos servern och hos rösttjänsten är oförändrad.

Raden "Ljudet dröjer" räknade antal frågor till servern. Den räknar nu tiden, så att den inte kommer för tidigt.

## 4. Rättat: fortsätt där du slutade

- Platsen är meningen man slutade i. Den meningen läses från sin början, som efter en paus.
- Det gäller också i första stycket och i anteckningar som är ett enda stycke.
- Raden heter som förut "Fortsätt vid stycke 3". I första stycket heter den "Fortsätt där du slutade" (Kellys ord i
  Ke98 §8; engelska "Pick up where you left off").
- Slutade man i textens allra första mening, eller läste man texten till slut, börjar den från början som förut.

Det här ändrar ett tidigare val (A172: "från styckets början, som Kelly ville"). Jag har skrivit det till Kelly.

## 5. Rättat: tryck i anteckningar med ett stycke

- Med ett enda stycke stegar två tryck till nästa mening och tre tryck till förra.
- Med flera stycken är allt som förut: två tryck nästa stycke, tre tryck förra (Ke98 §5).
- Låsskärmens knappar gör samma sak som trycken.

## 6. Tester

Nya i `LumenTests/D335ReadAloudTests.swift` (25), med låtsasserver, låtsasspelare och handstyrda klockor:

- Snabb start: första stycket går att läsa medan det andra hämtas; svaret på Spela räcker (0 extra frågor); servern
  frågas snart igen medan någon väntar; inte när ingen väntar eller väntan är över; skyndandet tar slut; raden
  "Ljudet dröjer" kommer efter sin tid; spelaren börjar så fort filen finns, men inte om den är pausad; sessionen
  tittar själv; spelaren säger till när den väntar.
- Servern håller svaret (`wait_ms`): appen ber om det medan någon väntar, inte annars; direkt efter svaret på Spela;
  ett hållet svar följs av nästa fråga utan paus; "Ljudet dröjer" räknar den tiden; högst 8 sekunder.
- Fortsätt: ett stycke går att fortsätta; det börjar vid meningen; första meningen och läst till slut ger ingen rad;
  radens namn.
- Tryck: per mening i ett stycke; två tryck av misstag tappar inte platsen; texten tar slut efter sista meningen;
  flera stycken som förut.

Ett gammalt test är ändrat med flit: `A172Tests.aTextLeftInTheMiddleOfAStyckeGoesOnFromThatStyckesStart` låste det
gamla valet (ingen plats i första stycket) och heter nu `…GoesOnFromThatSentence`.

| Påstående | Status |
|---|---|
| Första stycket spelas medan resten hämtas; svaret på Spela används; tätare frågor bara medan någon väntar | **verifierat i CI** (iOS build 49117118169), mot låtsasserver |
| Fortsätt från meningen, också i första stycket och i ett enda stycke | **verifierat i CI**, samma bygge |
| Två och tre tryck stegar per mening i ett stycke | **verifierat i CI**, samma bygge |
| Väntan i appen går från högst cirka 4 s till högst cirka 1,25 s | **räknat ur koden**, inte mätt |
| Tiden från Spela till ljud på en telefon | **inte mätt** |
| Uppspelning med låst skärm, AirPods-tryck, samtal, AirPod ur örat | **inte provat på telefon** (läst i koden; A172:s tester gröna) |
| Vyernas brister V1, V2, V4, V6 | **läst i koden** av mig; övriga av en hjälpagent |

## 7. Inte rättat, och vem som har det

- **Kevin:** S1 (en lång första paragraf; han lägger ett förslag hos Deangelo) och driftsättningen av `wait_ms`.
  Han vet hur appen frågar. Jag skickar inte `wait_ms` när texten sparas: svaret bär textens id hos servern, och det
  ska inte dröja.
- **Kelly och Angela Fable:** V1–V8. Jag föreslog Spela nu som huvudknapp i Kolla texten och "Fortsätt" i stället för
  Spela när texten har en plats.
- **Kelly har svarat** i sin designgenomgång (`docs/design/genomgang-1-1.md` §11, Ke111):
  - Fortsätt från meningen är godkänt. Raden ska heta "Fortsätt där du slutade" överallt, utan ordet stycke.
  - **Två och tre tryck ska stega per mening i all uppläsning**, och låsskärmen ska säga "Mening 3 av 4". Det
    ersätter stegen per stycke (A172). **Det är inte gjort i det här bygget.** Jag bygger det nu på grenen
    `angela/spelare-karna`, tillsammans med kärnan till en gemensam spelare (ungefärlig tid kvar). Telefonraderna
    9f, 9g och 9j skrivs om när det landar.
  - Kolla texten får knappen "Spela i AirPods", och Spela heter Fortsätt när texten har en plats. Fable bygger vyerna.
- **Deangelo, ett ja behövs:** Kellys punkt 0, en textrad i välkomstskärmen på **main** (1.0). Raden säger att Säg i
  AirPods aldrig använder mikrofonen, men Spela in gör det. Rättningen ligger på grenen
  `angela/welcome-mikrofon` (bara texten, svenska och engelska; iOS build 49118847341 kör när det här skrivs). Jag
  landar den på main när du har sagt ja och bygget är grönt.
- **Deangelo, tre beslut:**
  1. **Ska något höras i örat när ljudet inte kommer** (K8, V6)? I dag är det tyst med låst skärm.
     Kellys förslag: telefonens egen röst läser texten, och går inte det säger den en rad: "Ljudet gick inte att
     göra. Öppna EarMind." Ingen ElevenLabs.
  2. **"Dela till EarMind"** från Anteckningar, Safari och Filer finns inte. Det vore den snabbaste vägen in, men det
     är en ny del av appen (en delningsförlängning).
  3. **Tre tryck i långa stycken** går till styckets början (Kellys val). Ska det vara förra meningen?

## 8. N6 vändkort (pausad)

Grenen `angela/n6-vandkort` (bc4aa834) har provets frågor som vändkort efter Kellys design och sparad runda för de
gamla vändkorten. iOS build 49109994913 grön, med 28 tester. Inte landad i `next`. Raden i `DrillView` (Angela Fable)
och bilderna till Kelly väntar tills N6 tas upp igen.

## 9. Telefontest

Avsnitt 9 i `docs/test/testflight-provlista.md` (16 rader, för ett bygge från `next`): sekunder till ljud, låst skärm
direkt efter Spela och i tio minuter, tryck, ett stycke, Fortsätt efter Stoppa och efter att appen stängts, samtal,
AirPod ur örat, foto till ljud med tidtagning.

## 10. Risker

- **Appen frågar servern oftare** medan någon väntar. Det är fler anrop till `status` (inga modellanrop, inget
  ljud görs om). Mot servern i drift är det en fråga i sekunden, högst 30. När Kevins del är driftsatt blir det
  färre frågor än förut. **Appens `wait_ms` är inte provat mot en riktig server** (läst i hans kod och tester).
- **Fler sparningar av provfilen** medan ljud hämtas: en per fil i stället för en per omgång.
- **"Fortsätt" visas oftare**, också efter några sekunders lyssnande.
- **En mening tidigare än jag först skrev till Kevin och Kelly:** jag skrev "ett stycke utan tomrader" om det som
  rätt heter "en paragraf utan radbrytning". Kevin har fått rättelsen; Kelly får den med rapporten.

## Concerns

Inga.
