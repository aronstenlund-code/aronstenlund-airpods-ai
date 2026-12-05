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

## Tester och bygge

(fylls i när iOS-bygget har gått.)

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
