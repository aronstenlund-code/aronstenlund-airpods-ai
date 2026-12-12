# Main som släppkandidat mot Apples granskningsregler (D313)

Oscar Martinez (QA, moln). Uppdrag från Deangelo. Bara kod, dokument och CI, inga riktiga anrop. Tidigare omgångar: O112 (1 dec) och omkörningen (5 dec). **Inget är provat på telefon.**
Märkning: **[V]** verifierat i koden eller dokumenten, **[L]** verifierat live tidigare, **[O]** overifierat.

## Sammanfattning
| # | Fynd | Regel | Nivå | Ägare |
|---|---|---|---|---|
| S1 | Integritetspolicy och villkor är inte publicerade (finns bara på grenen `kelly/ke78-integritet`), men köpbladet länkar dit och App Store Connect kräver dem | 5.1.1(i), 3.1.2 | **hög** | Aron (ja), Kelly (publicering, engelsk version) |
| S2 | Modellen svarar inte (nyckeln nekas sedan 9 dec). Prov, Skriv åt mig och svar fungerar inte för granskaren | 2.1 | **hög** | Aron och Kevin (D327-ordningen) |
| S3 | Beskrivningen säger "Start quiz and Say in AirPods never use the microphone", men Säg i AirPods har Spela in | 2.3.1 | medel | Kelly |
| S4 | Supportsidan har ingen kontaktväg på main: formuläret väntar på att `/contact` (K136) driftsätts | 1.2, 1.5 | medel | Kevin (driftsättning), Kelly (formuläret på main) |
| S5 | Granskarens krediter hänger på App Attest och `APPLE_TEAM_ID` (D322), och det är inte prövat | 2.1 | låg–medel | Kevin (pröva på TestFlight), Kelly (punkt 4) |

**Håller:** 5.1.1 (samtycke, bladet, mikrofonen, radering), integritetsetiketterna, 3.1.1 (köp, återställ, krediter), 3.1.2-texten, inget dolt, id:na (D312), Info.plist.

## 5.1.1: samtycke och vad som sparas *(verifierat i koden)*
- **Bladet om tredjeparts-AI (D299, D303, D311)** visas före första anropet till Anthropic eller ElevenLabs. Det gäller Säg med AI-röst, Skriv åt mig, Sammanfatta, Komprimera, Nytt prov, hjälpchatten och Mina svar. "Inte nu" ger noll anrop med innehåll, och ja och nej går att ändra i Inställningar (granskat 2, 5 och 12 dec).
- **Mikrofontexten** nämner både Spela in och lyssnarlägena. Lyssnarlägena har sitt eget samtycke och visar hela tiden att de lyssnar.
- **Vad som sparas:**
  - inspelningar och videoljud stannar på telefonen;
  - texter och ljud sparas på kontot;
  - foton raderas efter tolkningen.

  Det stämmer med bladets ord och med §2 i `granskning.md`.
- **Radera konto i appen:** [L] (O101).

## Integritetsetiketterna mot vad appen skickar *(verifierat i koden)*
- `PrivacyInfo.xcprivacy` och `granskning.md` §2b har **samma åtta datatyper och syften**: User ID, Other User Content (funktion och analys), Customer Support, Photos, Audio Data, Contacts, Purchase History och Product Interaction. Tracking är nej.
- De nya flödena sedan november ger ingen ny datatyp:
  - Skriv åt mig, Sammanfatta och hjälpen räknas som Other User Content;
  - ljudcachen för anteckningar (K125) räknas som Other User Content;
  - videoljud och egna inspelningar stannar på telefonen;
  - Mina svar skrivs ut på telefonen (D311);
  - App Attest är ingen datatyp;
  - kontaktformuläret finns bara på webben, inte i appen.

## 3.1.1 och 3.1.2: köp *(verifierat i koden)*
- **Köpbladet:** "Villkor · Integritet · Återställ köp" (`ShopViews.swift:196–211`). `restore()` frågar App Store igen (`Transaction.currentEntitlements`, `unfinished`). `Transaction.updates` lyssnar, och "Hantera veckokortet" öppnar systemets prenumerationsblad.
- **Krediterna:** köpta krediter förfaller inte (`credit_ledger`).
- **Veckokortet:** pris, förnyelse och uppsägning (senast 24 h före) och veckogränsen står i köpraden. Beskrivningen säger "renews every week until you cancel".
- **Produkt-id:** samma i appen, StoreKit-filen och servern (D312, granskat 9 dec).
- **Länkarna Villkor och Integritet leder inte till någon sida än.** Se S1.

## 2.1: granskaren utan inloggning (D322)
- Ingen inloggning behövs; ett anonymt konto skapas vid start.
- **Krediter (S5):** välkomstkrediterna via App Attest ger 5 000 + 1 500, men bara när `APPLE_TEAM_ID` är satt och App Attest fungerar på granskarens enhet. Det är inte prövat [O].
  - Reserven är 1 500 gratis plus 2 000-paketet i sandlådan (taket är 2 000 per 30 dagar), alltså 3 500. Det räcker till det minsta provet (cirka 1 926) men inte till ett helt prov (cirka 6 000).
  - Punkt 4 i anteckningarna bör säga "the smallest quiz" om välkomsten inte kommer.
  - Kevin bör pröva välkomsten på TestFlight-bygget.
- **Modellen (S2):** nattens eval den 9 dec gav `provider_misconfigured` på 307 av 388 turer [L]. Innan nyckeln är bytt får granskaren felraden i Nytt prov, och Skriv åt mig går bara med telefonens modell. Ordningen D327 gäller.

## 4.2 och 2.3: beskrivning och bilder mot bygget *(verifierat i dokumenten)*
- **4.2:** inget problem. Appen har uppläsning, prov från foton, inspelning, band och lyssnarlägen.
- **S3, 2.3.1:**
  - Beskrivningen säger på engelska "Start quiz and Say in AirPods never use the microphone" (`docs/appstore/README.md`) och på svenska "Starta prov och Säg i AirPods använder aldrig mikrofonen".
  - Men Säg i AirPods har **Spela in**, som använder mikrofonen (D280, D281). Det säger beskrivningen själv några rader ovanför ("Record it yourself"), och granskningsanteckningen punkt 1 också.
  - §5 i `README.md` markerar raden som [V]. **Förslag:** "Start quiz never uses the microphone; Say in AirPods uses it only when you tap Record."
- **Övrigt i beskrivningen stämmer med bygget:**
  - Skriv åt mig och Sammanfatta;
  - videon stannar på telefonen;
  - Om en timme, I en kvart och I en timme;
  - 1 500 krediter och inbjudan med 2 000;
  - telefonens modell, med raden "tells you when it does".
- **Bilderna:** alla nio togs om från main `e510fdf7` den 10 dec (Ke105 efter D313). Bild 7 ("In an hour. It starts by itself.") stämmer med D298, eftersom tyst väntan gäller högst en timme. Det förutsätter fortfarande Arons prov med låst skärm.

## Inget dolt eller hemligt (CLAUDE.md) *(verifierat i koden)*
- **Testvalen** finns bara i Debug- och Beta-byggena (`#if LUMEN_TESTMODE`, 28 ställen). Det gäller valet "om 2 minuter", Diagnostik och testläget D140, och `ios-build.yml` kontrollerar Release-arkivet (A142, A188).
- Inga dolda menyer eller gester hittades.
- **Det som syns:** uppspelningen syns alltid i Now Playing, lyssnandet syns alltid med Stoppa, och tyst väntan syns i Now Playing.
- Ägarens obegränsade konto visas öppet ("Obegränsat"), och granskarmarkeringen på servern (K140) används inte (D322).

## S4: kontaktvägen
- `site/support.html` på main hänvisar till "Ask about EarMind" och Feedback i appen, men har **inget formulär** och ingen kontaktuppgift.
- Formuläret (Ke109) väntar på att `/contact` (K136) driftsätts. Det kräver token.
- Publicerade prov för en skola är användarinnehåll (1.2), och då ska kontaktuppgift finnas. Apple vill också att support-URL:en har en kontaktväg.
- **Förslag:** driftsätt K136, lägg formuläret på main och testa det live; jag kan testa det utan modellanrop.

## Före inskickning (ordning)
1. S2: ny token, grönt i Deploy backend, `d326-live.py` PASS, ny Anthropic-nyckel med månadsgräns (D327).
2. S1: Arons ja till Ke78, publicering och en engelsk version.
3. S4: K136 live och formuläret på `/support`.
4. S3: beskrivningens rad om mikrofonen.
5. S5: välkomstkrediterna prövade på TestFlight och punkt 4 rättad.
6. Arons telefonprov: tyst väntan och låst skärm, bladet, lyssnarlägena.
