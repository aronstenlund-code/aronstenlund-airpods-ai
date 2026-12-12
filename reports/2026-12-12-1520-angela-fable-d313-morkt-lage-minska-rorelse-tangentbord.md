# D313: mörkt läge, Minska rörelse, rullning, tangentbord och iPad i mina vyer

Angela Fable (moln), 2026-12-12. Uppdrag från Deangelo 13:34 (funktionsstoppet D313 gäller): gå igenom mina vyer i
mörkt läge och med Minska rörelse; kontrollera att det inte hackar när man rullar i Säg i AirPods, Nytt prov och
spelaren, att allt fungerar i liggande läge på iPad om appen visar sig där, och att inget hoppar när tangentbordet
öppnas. Rätta det som hittas, testerna först. Bilder till Kelly, en rad till Toby. Inga nya funktioner.

**Läget: på main (D324). iOS-bygget på min gren är grönt i sin helhet, tillsammans med A188. Inget är provat på
telefon. Allt nedan som är "sett" är sett i simulatorn i GitHub Actions (iPhone 17 Pro och iPad (A16), iOS 26).**

## 1. Vad jag hittade och rättade

| Vad | Hur det märktes | Rättat | Test |
|---|---|---|---|
| **När tangentbordet öppnas på Start blev nedre halvan av skärmen tom och mörk** i 0,1–0,3 s, innan tangenterna hade glidit upp | Inspelning bild för bild (48978240934), samma i alla tre scenerna | Marken under tangentbordets rad läggs inte ut förrän tangenterna är framme; listan ligger kvar under tangenterna på väg upp | `A153KeyboardTests` (två nya) |
| **Sidornas små bilder i Nytt prov lästes i full storlek varje gång formuläret ritades om** (varje bokstav i namnet, varje val) | Kodläsning | En sida läses en gång, direkt i liten storlek, och behålls tills den tas bort (`PageThumbnails`) | `D313PageThumbnailTests` (fyra) |
| **Tre rörelser följde inte Minska rörelse:** listan rullade till det nya svaret i hjälpchatten och till kostnadsstoppet i Nytt prov, och kapselknapparna (Nu, Om en timme, En gång …) krympte vid tryck | Kodläsning av alla rörelser i mina vyer | Listan hoppar till raden, och kapseln behåller sin storlek (`SayMotion.scroll`, `SayMotion.pressed`) | `A136StyleVoicePaceTests` (ett nytt) |
| **Bildscenen `repHelpTry` visade bara systemets gula varningstriangel** i ljust och mörkt | Bilderna (48973957625) | Scenen visar vyn i en egen stack, som `repHelpTryUsedUp`. Felet satt i bildscenen (en stack runt hjälpbladets egen stack), inte i appen | Ny bild (48982021549): vyn syns i båda lägena |

### Tangentbordet (det enda jag hittade som hoppar)

- **Före:** vid systemets "will show" byttes Starts nedre rad mot en remsa i kortets färg, och remsans mark når
  ned till skärmens kant. Skärmens höjd ovanför tangentbordet gällde direkt, så allt under den linjen blev mörkt
  och tomt, och sedan gled tangenterna upp över det tomma. Bild:
  `reports/2026-12-12-d313-bilder/d313-tangentbordet-oppnas-fore.jpg` (bildruta 2 av 6).
- **Första rättningen (48982021549):** marken väntade på systemets "did show". Listan låg då kvar medan
  tangenterna gled upp, men "did show" kom ungefär en halv sekund efter att tangenterna stod stilla, och marken
  tonades in först då.
- **Andra rättningen:** marken kommer efter tangentbordets egen tid ur systemets besked (`SayKeyboard.arrival`,
  mellan 0,1 och 0,35 s; "did show" är kvar som sista ord), och tonas in på 0,15 s. Ingenting flyttar sig.
- **Efter (48983926150, bild för bild, 10 bilder i sekunden):** tangenterna glider upp över listan och är framme
  efter ungefär 0,3 s; marken tonas in under de följande 0,2 s. Ingen tom halva. Bild:
  `reports/2026-12-12-d313-bilder/d313-tangentbordet-oppnas-efter.jpg`. Samma i scenerna med stilfältet och med
  för få krediter ("Fyll på" i raden). **Sett i simulatorn; inte provat på telefon**, där tangentbordets första
  öppning brukar gå fortare än i simulatorn.
- Slutläget (tangentbordet uppe) är som förut, i ljust och mörkt och på iPad.

### Sidbilderna i Nytt prov

En sida är en JPEG på upp till 1 600 px. Raden med små bilder (64 × 84 punkter) gjorde `UIImage(data:)` i vyns
kropp för varje sida, alltså en ny bild i full storlek per sida varje gång formuläret ritades om. Nu läser ImageIO
sidan direkt i liten storlek (högst 504 px på längsta sidan, ungefär en tiondel av bildpunkterna) en gång.
Första gången en sida visas läses den fortfarande på huvudtråden; med 40 sidor på en gång kan det märkas en
gång, inte vid varje bokstav som förut.
**Hur mycket det hackade på en telefon har jag inte mätt** (går inte härifrån); rättningen bygger på koden.

## 2. Mörkt läge

81 bilder i mörkt läge (och samma i ljust) av 79 scener på iPhone 17 Pro (48973957625), genomsedda en och en, och
kontrasten mätt i bilderna på ett femtiotal ställen där texten såg svag ut.

- **Inget fel i layout eller färg som bara finns i mörkt läge.** All text jag mätte har minst 4,5:1 i mörkt läge,
  utom de två raderna nedan. (De grå andratexterna som har 3,1–3,6:1 i *ljust* läge har 5,8–7,5:1 i mörkt; den
  raden är redan bestämd till efter släppet.)
- **Fråga till Kelly, inte ändrat:** butikens prisknappar och "Bjud in" (systemets tonade knapp) har **3,8–4,0:1 i
  mörkt läge** mot 5,9:1 i ljust. Det klarar gränsen för stor fet text (3:1) men inte 4,5:1. Bild:
  `d313-morkt-butikens-priser-ljust-morkt.jpg`. Färgen är Kellys beslut, och knappen är systemets egen stil.
- **Fråga till Kelly, inte ändrat (gäller båda lägena):** när Start rullas (till exempel när stilfältet får
  tangentbordet) går kortets text in under klockan i statusfältet och syns där ("eller fota en sida" bakom 9:41).
  I ljust läge är det tydligast, eftersom kortet är mörkt. Bild: `d313-kortet-under-klockan-ljust-morkt.jpg`.
- Avstängda fyllda knappar ("Skapa frågor", "Starta prov", "Öva") har 1,5–1,7:1 i båda lägena. Det är systemets
  avstängda utseende, och raden under knappen säger varför den är avstängd. Inte ändrat.

Översiktsbilder: `d313-morkt-1-start-sag-nytt-prov.jpg`, `d313-morkt-2-spelaren-egna-kolla-texten.jpg`,
`d313-morkt-3-butiken-styr-skolan.jpg` (alla i `reports/2026-12-12-d313-bilder/`).

## 3. Minska rörelse

Jag läste varje rörelse i mina vyer (alla `withAnimation`, `.animation`, `.transition`, `scrollTo`,
`scaleEffect`, `TimelineView`, symbol-effekter).

- De flesta gick redan genom `SayMotion` och följer inställningen. Tre gjorde det inte och är rättade (tabellen).
- Lämnat som det är, med skäl: nedräkningsringen och tiderna i spelaren (information, inte pynt), systemets egna
  rörelser (blad, navigering, listans redigeringsläge, symbolbyten – systemet dämpar dem självt).
- **Min bildkörning kan inte slå på Minska rörelse i simulatorn.** Toby kör nu T3 (nytt läge
  pro-dark-minska-rorelse) och T74 (Säg-kortets kapslar i mörkt läge) med inställningen påslagen på riktigt, och
  T74 går in i nattsviten (hans besked 14:55).

## 4. Rullning

Kodgenomgång av Säg i AirPods, Start, Nytt prov och spelaren: jag letade efter tillstånd som skrivs för varje
rullad punkt, bilder som läses om, och tunga effekter.

- **Nytt prov:** sidbilderna (rättat, ovan).
- **Säg-kortet och Start:** Spela-knappens läge mäts för varje rullad punkt, men hålls utanför vyns tillstånd
  (`SayKeyboard.Geometry`), så kortet ritas bara om när svaret ändras. Start med prov är en lat lista. Inget att
  rätta.
- **Spelaren:** nedräkningsringen ritas om 10 gånger i sekunden, men bara ringen. Inget att rätta.
- **Hack på en riktig telefon är inte mätt.** Det kräver en telefon (Instruments eller ögat); härifrån finns bara
  koden och stillbilder.

## 5. iPad

- `project.yml` säger bara iPhone och bara stående. **Ändå fyller appen hela skärmen på iPad-simulatorn (iPad
  (A16), iOS 26, 48979776499):** den körs i iPad-bredd (820 punkter) med fönsterhandtag i hörnet, inte i litet
  iPhone-läge. Jag räknar därför med att den följer med när iPaden vrids (**otestat antagande**).
- **Stående på iPad håller mina vyer** (Start, Säg-kortet med och utan tangentbord, Nytt prov, spelaren,
  uppläsningen, butiken, Prova på en kort text; ljust och mörkt). Bild: `d313-ipad-staende.jpg`.
- **Liggande kan min bildkörning inte vrida till.** Toby vrider i ett XCUITest på en iPad-simulator och fotar de
  åtta skärmar jag bett om, när del 2 ligger på main. Jag ändrar ingenting för iPad förrän bilderna finns.

## 6. Inte gjort, och varför

- Prisknapparnas kontrast i mörkt läge och kortet under klockan: frågor till Kelly (färg och utseende).
- Hjälpchatten: när tangentbordet öppnas i ett långt samtal följer listan troligen inte med ned till sista svaret
  (**otestat antagande** från koden; ingen scen visar det). Inte ändrat utan något att se det i; bett Toby titta.
- Den grå andratexten i ljust läge: efter släppet (Kellys ja 10 dec).
- Länken till /integritet: väntar på att Kelly säger att sidan är publicerad.

## 7. Farhågor

Inga nya.

## 8. Var det ligger

- **På main** sedan 14:10 (rörelserna och sidbilderna, c3c27de6; main-bygget 48978060867 grönt) och 16:30
  (tangentbordet, bildscenen, bilderna och den här rapporten).
- **iOS build 48987716348 på min gren är grön i sin helhet** (enhetsbygge utan varningar, alla enhetstester,
  App Store-arkivet) med mina rättningar och Angela Schrutes A188 tillsammans. De nya testerna gick igenom i
  48974437018 (rörelsen, sidbilderna) och 48983926123 (tangentbordet). **Verifierat i CI.**
- Bildkörningar: 48973957625 (ljust och mörkt, 79 scener), 48978240934, 48982021549 och 48983926150
  (tangentbordet bild för bild: före, första och andra rättningen), 48979776499 (iPad).
- **Inte verifierat på telefon:** allt. Särskilt tangentbordets öppning (simulatorns tangentbord är långsammare
  första gången) och om rullningen i Nytt prov kändes hackig före och efter.

## 9. Återstår, och vad nästa session gör

1. Läs Kellys svar på de två frågorna (prisknapparna i mörkt läge, kortet under klockan) i `prompts/queue/`.
2. Läs Tobys bilder av liggande iPad och hans svar om hjälpchatten med tangentbord; rätta det som syns, test först.
3. Länken till /integritet slås på först när Kelly säger att sidan är publicerad.
4. Efter släppet: den grå andratexten i ljust läge.
