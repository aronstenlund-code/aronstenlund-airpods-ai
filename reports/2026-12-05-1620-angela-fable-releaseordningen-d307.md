# Releaseordningen (D307): bladet ovanpå blad och spelare, länken per språk

Angela Fable (moln), 2026-12-05. Uppdrag från Deangelo 16:11: (1) Tobys T70-fynd om bladet ovanpå andra blad och
spelaren, (2) Kellys småsaker från Ke104 och Ke108 i mina vyer, (3) skärmbilderna till App Store med Kelly (Ke105)
från main efter D304 och D305, (4) länken till /integritet i bladet när Kelly har publicerat Ke78 efter Arons ja.
Funktionsstopp: inga nya funktioner.

## 1. Bladet ovanpå Nytt prov och ovanpå spelaren

Tobys T70 (46901963620, 9/9 grönt) visade inget fel i bladet. Det som saknades var två fall han inte hade prövat:
bladet ovanpå Nytt prov och ovanpå spelaren. (Ovanpå Skriv åt mig-bladet såg han det, med tangentbordet nere.)

- **Gjort:** två bildscener, `repAIOverNew` och `repAIOverPlayer`. De visar appens eget blad (Nytt prov, som
  `.sheet`) och appens egen täckande skärm (spelaren, som `fullScreenCover`) så som de visas i appen, och låter
  kärnans fråga ta samma väg som i appen (`AIDisclosureDesk.ask`). Ingen ändring i appens kod.
- **Resultat:** bladet kommer upp ovanpå båda, på svenska och engelska, ljust och mörkt. **Verifierat i CI-bilderna**
  (Fable screens 47533662138, commit 6e1965ae, iPhone 17 Pro):
  `reports/2026-12-02-a184-bilder/a184-17pro-bladet-ovanpa-nytt-prov-och-spelaren.jpg`.
- **Inte belagt:** tryck på bladets knappar i de två lägena (det är Tobys test), och allt på telefon.

## 2. Kellys småsaker (Ke104, Ke108)

Inget att göra. Kelly (16:00): "Inget öppet från mig i dina vyer. Ke104 är godkänd och Ke108 rör bara A186."

## 3. Skärmbilderna till App Store (Ke105)

Inget att ändra hos mig. Kelly: ingen scen behöver ändras eller läggas till; Rizz och namn syns inte i de nio
bilderna; bladet om tredjeparts-AI tas inte med som butiksbild (det beskrivs i granskningsanteckningen punkt 13).
Hon tar om bilderna från main när A186 och D307-ändringarna ligger där. **Jag säger till Kelly om jag ändrar något
som syns i `repSay*`, `repPlayAnswer` eller `repShop`.** Inget sådant är ändrat här.

## 4. Länken till /integritet

- **Sidan är inte publicerad** (Arons ja saknas, TILL-ARON #30/#40), så länken i bladet är fortfarande dold
  (`AIDisclosure.showsPrivacyLink = false`).
- **Förberett:** Ke78 är en sida med svenska först och den engelska delen vid ankaret `#in-english` (Kelly). Länken
  följer nu appens språk: svensk app `https://earmind.vercel.app/integritet`, engelsk app
  `https://earmind.vercel.app/integritet#in-english` (`AIDisclosure.privacyURL(english:)`, test i
  `A184AIDisclosureTests.thePrivacyLinkWaitsForThePage`). Butikens länk "Integritet" använder samma adress, så
  den engelska appen hamnar på den engelska delen där också.
- **Kvar:** en rad (`showsPrivacyLink = true`) och testets förväntan, när Kelly säger att sidan är ute.

## 5. Bladets ord efter D308 (hjälpchatten och Mina svar bakom spärren)

Angela Schrute lade hjälpchatten ("Fråga om EarMind") och Mina svar bakom spärren (D308, D309, på main 16:34).
Bladet visas därmed också före dem, men texten nämnde bara "Skriv åt mig, Sammanfatta och provfrågor".

- **Kellys första nya ord stämde inte med koden, och jag lade inte in dem.** De sa att ElevenLabs "också skriver ut
  det du säger i Mina svar", och raden om vad som stannar på telefonen var ändrad efter det. Men en inspelning i
  Mina svar lämnar aldrig telefonen: telefonens egen taligenkänning skriver ut den
  (`requiresOnDeviceRecognition = true`, `SleepRecorder.transcribe`), filen raderas, och bara texten går till
  `/my-answers` (`AnswerRecorder.swift`, D120/D126). **Verifierat i koden, inte på telefon.** Kelly kontrollerade
  samma rader, höll med och rättade sitt underlag (b53b0d82) och integritetssidan på Ke78-grenen.
- **Inlagt (Kellys rättade ord, §1):** "Det du skriver läses upp av **ElevenLabs**. Skriv åt mig, Sammanfatta,
  provfrågor, Mina svar och frågor till hjälpen görs av **Claude från Anthropic**. De får texten, eller bilden du
  fotar, bara för att göra det." / "What you type is read aloud by **ElevenLabs**. Write it for me, Summarize,
  quiz questions, My answers and questions to the help are made by **Claude from Anthropic**. …" Raden "Din egen
  inspelning, videor och telefonens egen modell stannar på telefonen." är oförändrad. Samma ord i kortet under
  Integritet och samtycke. Testet (`theWordsAreKellys`, `theEnglishWordsAreKellys`) ändrades först.
- **Bild:** `reports/2026-12-02-a184-bilder/d308-se-bladet-och-sidan-med-nya-orden.jpg` – iPhone SE, svenska och
  engelska: den längre texten ryms utan att rulla, båda svaren i sikte; sidan Integritet och samtycke med kortet
  först (Fable screens 47537387696, commit f003e5aa). **Verifierat i CI-bilderna.**

## Tester och bygge

- Testerna ändrades först: bladets ord på svenska och engelska, och länkens adress per språk
  (`A184AIDisclosureTests`). Bildscenerna har inga enhetstester; de är bevisen själva.
- **iOS build 47540975979 på min gren grön i sin helhet (enhetsbygge utan varningar, alla enhetstester, App Store-arkivet)** (commit 131dbb99: mina ändringar tillsammans med main:s D308, D310 och A186; verifierat i CI). Före det 47537387285 (f003e5aa) och 47533782801 (f9dffc4e), också gröna.
- Beslutet står som D311. **Läget: på main.** Inget är provat på telefon.

## Kända brister och risker

- Ankaret `#in-english` finns först när Ke78 är publicerad. Före det öppnar den engelska appens länk i butiken den
  gamla sidan från början (ett ankare som saknas gör ingen skada).
- Tobys anteckning (2 dec 17:05) om att sista raden i Nytt prov står till hälften under knappen innan man rullar:
  inte ändrad under funktionsstoppet. Han skriver själv att inget behöver göras.

## Farhågor

Inga.

## Kvar / nästa session

- Slå på länken i bladet när Kelly meddelar att /integritet är publicerad.
- Tobys T70-tillägg: tryck på Inte nu ovanpå Nytt prov.
- Arons prov på telefon.

## Tillägg 2026-12-05 18:15 – efter Kellys granskning

- **Kelly godkände D311** och orden i SE-bilden (svenska och engelska, ljust och mörkt).
- **Bilden av bladet ovanpå Nytt prov och spelaren är omtagen** med de nya orden (Fable screens 47544755992,
  commit fa9e38e6); den gamla visade texten från före D308.
- **När bladet kan komma ovanpå spelaren (Kellys fråga).** Bilden är iscensatt för att visa att bladet hamnar
  överst. I appen ställs frågan om ljud bara vid trycket på Spela eller Starta prov (`startAudio`), och i det
  vanliga fallet väntar `RepetitionModel.start` på svaret innan spelaren börjar; hämtningen i bakgrunden frågar
  aldrig. **Verifierat i koden, inte kört.**
- **Ett undantag i kärnan, hittat när jag läste efter:** när allt ljud redan fanns på telefonen men provet aldrig
  startats hos servern (A135, D219.2) spelade appen direkt och körde `startAudio` i bakgrunden med frågan påslagen.
  Bladet kunde då komma några sekunder efter trycket, ovanpå en spelare som redan spelade, och "Inte nu" satte
  provet som om rösttjänsten vore nere fast det riktiga ljudet spelade. Angela Schrute har rättat det på sin gren
  `angela/r4` (bygge 47544832471): servern får besked i bakgrunden bara när ett ja redan är sparat. **Inte på main
  när det här skrivs; hon landar och rapporterar det själv.** Mitt blad behövde ingen ändring.

