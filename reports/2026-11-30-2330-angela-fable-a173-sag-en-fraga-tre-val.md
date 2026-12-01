# A173 – Säg i AirPods: en fråga, tre val (D280, D281)

Angela Fable (moln, Fable 5.2), 2026-12-01 00:03. Uppdrag: Deangelo 22:39 ("Säg i AirPods så enkelt att ett barn
förstår det"), tillägget 22:58 (D281) och nattläget 23:05 (D282). Underlag: Kellys `docs/design/sag-enkelt.md`
(Ke99). Kärnan för klipp, band och "om en timme" är Angela Schrutes A174 (`model.band`), "Skriv åt mig" och
"Sammanfatta" är Kevins K126.

## Kort

Säg i AirPods är nu **en fråga, tre stora val, två små frågor och en knapp**:

- Överst: **Vad vill du höra i örat?** och tre kort i hela bredden: **Skriv eller klistra in** · **Spela in**
  ("Din egen röst, gratis.", D281) · **Bifoga en video**. Under dem Senaste.
- **Skriv eller klistra in** öppnar fältet. Under det **Skriv åt mig** (ett litet blad frågar "Vad ska det handla
  om?" och texten läggs i fältet) och, för en lång text, **Sammanfatta** (sedan **Ångra**). Man behöver alltså
  aldrig spela in något själv. Liten länk: *eller fota en sida* (läses på telefonen, D276).
- **Spela in**: en stor röd rund knapp, tiden räknar upp, ett tryck till stoppar. Inspelningen spelas precis som
  den är: ingen gjord röst, inga krediter, ingenting skickas.
- **Bifoga en video**: bildbiblioteket (bara videor) eller Filer; "Tar ut ljudet …" med en förloppsrad. Videon
  lämnar inte telefonen.
- Sedan **När?** (Nu · Om en timme) och **Hur länge?** (En gång · I en kvart · I en timme). **Nu och En gång är
  förvalda** (D281): ett tryck på Spela räcker.
- **En knapp** som säger exakt vad som händer ("Spela nu", "Spela om en timme, i en kvart"), och under den en liten
  rad: "Gratis", "Kostar 120 krediter. Upprepningar är gratis." eller "Läses med telefonens röst – gratis".
- **Lägg till fler** gör ett band: klippen i ordning ("Ditt band · 3 klipp · ca 4 min"), långt tryck = Flytta upp,
  Flytta ned, Ta bort (och Spela in igen); en inspelning och ett videoljud har Lyssna på raden.
- **Om en timme** visar **"Startar om 59 min"** med Avbryt, där valen stod, hela tiden tills det börjar (samma
  ord som låsskärmen, `SayBandText.startsIn`); är tiden inne men AirPods ur står "Väntar på dina AirPods". Raden
  före Spela är "Det börjar om en timme. Ha dina AirPods i." (A174, D283). I testläget finns "Om 2 minuter (test)"
  i ett långt tryck på När? (`band.testDelay`), så att Aron kan prova utan att vänta en timme.
- **Mer** (ett steg in): röst och "Hur ska det låta?", Komprimera, + (Fota anteckningar, Välj bilder, Lägg till
  fil, Klistra in länk), hastighet, och styckena (D276). Är något där ändrat säger knappen det ("Mer · Astrid ·
  1,5×"), så att inget ändrar ljudet osynligt.

Allt nedan är **verifierat i CI (enhetstester och Simulatorbilder)** där det står så. **Inget är provat på telefon**:
inspelning, videoljud, band, "om en timme" och låst skärm är **otestade antaganden** tills Aron provat.

## Vad som är byggt

- `Lumen/Core/Repetition/SayStart.swift` (ny): `SayChoice` (skriv/spela in/video), `SayWhen`, `SayHowLong`
  (En gång = `repeatMinutes: nil`, 15, 60; förval En gång), `SayStart.face(chosen:plays:offered:)` (valen, ett
  öppnat val eller det som spelar), `showsBand`, `changed(voice:style:tempo:)`, och orden `SayStartText` (Ke99 §8).
- `Lumen/Core/Repetition/SayWriter.swift` (ny): `TextWriting` (`write(about:)`, `summarize(_:)`), samma anrop som
  Komprimera (`TextShortenClient.ask`): `POST /exam {"action":"write","topic"}` och `{"action":"summarize","text"}`
  → `{text}` (K126, driftsatt). `SayWriter`: Skriv åt mig görs **bara av serverns modell** (en text man ska plugga
  på får inte komma från telefonens lilla modell som kan hitta på fakta); Sammanfatta kan telefonens egen modell
  göra när servern inte kan (som Komprimera, D258), och bara en text som verkligen blev kortare läggs i fältet.
- `Lumen/Features/Repetition/SayStartViews.swift` (ny): `SayChoiceCard`, `SaySegments` (tre knappar bredvid
  varandra, under varandra när de inte får plats), `WriteForMeSheet`.
- `Lumen/Features/Repetition/SayBandViews.swift` (ny): `SayRecordCard`, `SayVideoCard`, `SayBandCard`,
  `SayOpenHeader`, det mörka kortets utseende som en egen modifierare.
- `Lumen/Features/Repetition/SayViews.swift`: rubriken och valen; det öppnade skrivkortet (fältet, hjälparna,
  När?, Hur länge?, den stora knappen, kostnadsraden under den, Lägg till fler, Mer); spelkortet säger "Spelas en
  gång" när inget räknar ned, "Klipp 2 av 3" för ett band och "Telefonens röst" när telefonen läser (Tobys fynd).
  Den gamla raden med +, timer, tempo och "Spela i 10 min" är borta; tiderna 10–60 min i steg om 5 finns inte
  längre (Ke99: tre val).
- **A172:s delar i vyn:** Upprepa stycket (långt tryck på ett stycke medan texten spelar; raden får en
  upprepa-symbol), ett tryck på ett stycke medan texten spelar går dit i det som spelar
  (`session.read(fromSection:)`), raden "Tryck 2 gånger för nästa stycke, 3 för förra." första gången, och
  "Fortsätt vid stycke 3" först under Senaste (`model.lastResumable`, `sayOn`).
- **Kellys fyra småsaker (A171) och A169:** längden står på varje styckerad (bara orden kapas), "Komprimera allt"
  är borta, bladets rad säger "Prickade rader var svåra att läsa.", "Fota igen" har luft och är tonad, och den
  stora rubriken hos skolans prov är "Skolans prov" / "School quizzes".
- **Tobys två fynd (T64/T30):** kortet säger vems röst som läser när rösttjänsten är slut (K124), och
  sammanfattningsbladets knappar behåller sina identifierare (`practiceSummary.done`, `.practise`).

## Beslut (se DECISIONS)

**D284:** skärmens tre lägen och var bandet och väntan står; Nu och En gång som förval också för text; en ensam text nu går
genom `model.say`, allt annat genom bandet; Skriv åt mig bara av serverns modell, Sammanfatta också av telefonens;
Mer fäller ut kortet och säger vad som är ändrat.

## Avvikelser från Kellys underlag (säg till om något ska vara annorlunda)

- **Förvalet för Hur länge är En gång**, också för text (Ke99 §4 sa "I en kvart" för text). D281 (Aron) går före.
- **Raden under "Spela in" är "Din egen röst, gratis."** (D281); Kellys "Spela in här vad du vill säga." står i
  inspelningskortet.
- **Fältet är kvar i det mörka kortet** (Ke69), och de nya korten för inspelning, video och band har samma mörka
  kort, så att det som öppnas ser ut som en sak. Valen på första skärmen är ljusa kort.
- **"Mer" fäller ut kortet** i stället för att öppna ett blad eller en `⋯`-meny per klipp. Öppen heter knappen
  "Mindre".
- **Egna kommandon** finns inte under Mer. Jag vet inte vad Aron menar ska hamna där (lyssnandets egna
  nyckelordskommandon, D37, ligger i Inställningar). Fråga till Deangelo nedan.
- **Efter en inspelning** kommer man till bandet med ett klipp (Lyssna på raden, Spela in igen i långt tryck) i
  stället för två knappar "Lyssna · Spela in igen" i inspelningskortet. Då står När?, Hur länge? och knappen
  direkt under.
- **Videokortet** visar inte videons första bild (kärnan sparar den; raden säger "Video 2:14").
- **Stycken (D276)** visas under Mer, och alltid medan en text med flera stycken spelar.

## Test

- **14 nya enhetstester** (`LumenTests/A173SayStartTests.swift`), alla med låtsasserver och låtsasmodell: frågan och
  de tre valen; ett val när bandet saknas; Nu och En gång som förval; knappens ord i alla sex lägen; nedräkningens
  ord och när bandet visas; Skriv åt mig (ämnet trimmas, tomt svar, serverns ord vid nej, telefonens modell
  tillfrågas aldrig); Sammanfatta med Ångra och telefonens modell som reserv; raden under knappen; "en gång" för
  VoiceOver; telefonens röst på spelkortet; vad Mer säger; orden på engelska (Ke99 §8).
- Ändrade tester: `A171NotesTests` (raden om prickade rader, "Läses med telefonens röst – gratis" med tankstreck,
  A172:s ord; "Komprimera allt" finns inte längre).
- **iOS build 46528611107 på min gren grön i sin helhet (enhetsbygge utan varningar, alla enhetstester, App Store-arkivet)** (commit a66a2cdf, med A174 från main; verifierat i CI, Simulator). Första steget (utan klippvyerna)
  gick igenom enhetsbygget och alla enhetstester i 46519205992.
- 0 ElevenLabs, inga modellanrop, inga kostnader.
- **Bilder:** Fable screens 46532836550 står i kö (GitHub har ont om macOS-maskiner i natt; den förra körningen
  46520287091 fick aldrig någon maskin). Bilderna läggs i `reports/2026-11-30-a173-bilder/` och i ett tillägg här
  när körningen är klar. Tills dess är **utseendet inte granskat** – bara att vyerna bygger och att logiken håller.

## Kända brister och risker

- **Inget är provat på telefon.** Mikrofonfrågan, inspelningens ljud i AirPods, videoljudet, bandets ordning och
  upprepning, "om en timme" och låst skärm går bara att prova där.
- **"Om en timme":** vyn visar nedräkningen ur `band.later` och raden ur `SayBandText.laterLine`. Vad som verkligen
  händer när tiden är inne (D281: börja själv med låst skärm) är Angela Schrutes del och **inte provat**.
- **Tobys E2E-tester mot den gamla raden går sönder** (Spela i 10 min, +-menyn, stycken och Komprimera som nu
  ligger under Mer). Raden i hans kö säger vad som ändrats (T65).
- Skärmar som ändrats mycket: största texten och iPhone SE är fotade bara där det står under Bilder.

## Farhågor

- **"Om en timme" (D280/D281).** Något som börjar spela senare får aldrig vänta osynligt. Vyn visar därför
  "Startar om … min" med Avbryt hela tiden, där valen annars står, och spelkortet visas när det börjar. Jag har
  inte byggt något som döljer väntan eller uppspelningen. Att hålla ljudsessionen igång med tyst ljud i en timme
  (D281) är Angela Schrutes del; App Store-risken (2.5.4) står i beslutet.
- Inga andra. Inspelningar och videoljud stannar på telefonen; mikrofonen används bara medan man spelar in och
  kortet säger det.

## Frågor till Deangelo

1. **Egna kommandon** "ett steg in": vad ska finnas där – en länk till lyssnandets egna kommandon i
   Inställningar, eller något nytt för bandet (t.ex. en egen instruktion till "Skriv åt mig")?
2. **Kellys "I en kvart" som förval för text** har jag ersatt med En gång (D281). Säg till om text ändå ska gå
   runt en kvart som förval.

## Kvar / nästa session

- **Bilderna** (se Test) och Kellys granskning av dem; rätta det hon hittar.
- **Tobys T65** mot de nya identifierarna (raden i hans kö).
- **Arons prov på telefon:** spela in och lyssna i AirPods, bifoga en video, ett band med tre klipp i en kvart,
  "Om 2 minuter (test)" med låst skärm, Skriv åt mig och Sammanfatta mot riktig server.
- Hastigheten medan något spelar ändras i spelaren (tryck på texten på spelkortet); på kortet finns den under Mer
  före Spela.
- Egna kommandon under Mer väntar på Deangelos svar.

## Tillägg 2026-12-01 00:36 – bilderna

Fable screens 46532836550 (commit a66a2cdf, iPhone 17 Pro, Simulator, sv/en, ljust/mörkt; alla 56 på grenen
`fable/screens-a173`). Tre översikter i `reports/2026-11-30-a173-bilder/`:

- `a173-1-valen-skriv-mer-skriv-at-mig.jpg`: frågan och de tre valen med Senaste under; Skriv eller klistra in
  öppnat (Skriv åt mig, Sammanfatta, eller fota en sida, När?, Hur länge?, Spela nu, Lägg till fler, Mer); Mer
  utfällt; bladet "Vad ska det handla om?".
- `a173-2-spela-in-video-band-engelska.jpg`: Spela in (den röda knappen), Bifoga en video, bandet med två klipp,
  och valen på engelska i mörkt.
- `a173-3-engelska-start-spelar-mer.jpg`: det öppnade skrivkortet på engelska, Start med prov under valen, kortet
  medan en text spelar, och Mer utfällt.

**Granskat av mig i bilderna (verifierat i CI, Simulator):** inget klipps eller bryts fel på iPhone 17 Pro, på
svenska eller engelska; de tre knapparna för Hur länge ryms på en rad också på engelska. **Två fel hittade, rättas
i nästa bygge:** (1) bandkortet lämnar en tom rad under Spela nu när texternas kostnad inte är känd; (2) bilden
av skrivkortet visar ingen kostnadsrad (scenen hade ingen kostnad iscensatt; i appen kommer den när servern
svarat). **Inte fotat än:** iPhone SE och största texten, väntan ("Startar om 59 min"), och "Mer · Astrid · 1,5×"
på SE som Kelly bad om.

## Tillägg 2026-12-01 09:48 – Kellys fem, väntan efter Spela, Egna kommandon och SE-bilderna

- **Kellys fem småsaker från bilderna** (gjorda): en text heter efter sin **första rad** under Senaste och på
  bandet (`SayText.name`); under Mer står "**+ Lägg till fil**" och "**Hastighet 1,0×**"; **Komprimera är borta
  under Mer** (Sammanfatta under fältet kortar hela texten; ett stycke komprimeras fortfarande med långt tryck);
  "**eller fota en sida**" är en tonad rad med kameran; videokortet har **en** knapp och "Välj i Filer" som liten
  rad under. (Deangelo skrev "Komprimera ett steg in"; Kelly bad bort den där – säg till om den ska tillbaka.)
- **Mina två egna fel:** bandkortet lämnar ingen tom rad under Spela nu; bildscenen för skrivkortet har
  kostnadsraden.
- **Väntan efter Spela (Tobys fynd T64, Angela Schrutes rad 09:15):** kortet gav upp 25 s efter trycket, också
  när servern svarat först efter 23 s, och 12 s innan telefonens röst (K124) hunnit göra ljudet. Nu har varje
  väntan sin egen tid (`SayWaitClock`): serverns svar från trycket, första ljudet från att kortet började vänta,
  och telefonens röst från att den tog över; medan telefonen gör ljudet sägs inte "Det tar längre tid än vanligt."
  Test: `theFirstSoundIsWaitedForFromWhenTheServerAnsweredAndThePhonesVoiceFromWhenItTookOver`. **Inte provat på
  telefon** eller i E2E än.
- **Egna kommandon (D285):** raden står under Mer (`say.commands`) och öppnar samma skärm som Inställningar
  (`CommandsView`, D37). **Den styr inte bandet:** kommandona är nyckelord → instruktion för svar i lyssnandet, och
  Säg har ingen mikrofon medan något spelas (Angela Schrute bekräftar). Kelly (Ke102) vill att raden tas bort tills
  frågan är besvarad. **Fråga till Deangelo:** ska raden stå kvar? Den är en rad att ta bort.
- **iOS build 46603974237 på min gren grön i sin helhet (enhetsbygge utan varningar, alla enhetstester, App Store-arkivet)** (commit 3f20d8d6; verifierat i CI). Nattens grenbygge 46538232935 föll på att min nya bildscen hette
  som en gammal ("repSayWaiting"); den heter `repSayLater`. Main-bygget för A173 (46533098328) är grönt.
- **Bilder på iPhone SE** (Fable screens 46603763721, commit 83680ef9, Simulator; alla 32 på grenen
  `fable/screens-a173-se`): `a173-4-se-valen-skriv-mer.jpg` (valen med "Fotosyntesen" under Senaste, skrivkortet
  med kameraraden och kostnadsraden, Mer utfällt med "+ Lägg till fil", "Hastighet 1,0×" och Egna kommandon) och
  `a173-5-se-vantan-band-video-engelska.jpg` (väntekortet "Startar om 60 min" med Avbryt, bandet, videokortet med
  en knapp, engelska i mörkt). **Sett i bilderna:** inget klipps på SE; Spela nu syns utan att rulla. **Ett fel
  till hittat:** det Mer fäller ut hamnar ovanför När? och knuffar ned Spela (på SE ur bild); det flyttas till
  precis ovanför Mer-knappen i nästa bygge. **"Mer · Astrid · 1,5×" syns inte i SE-bilden** (knappen ligger under
  bildens nederkant); raden har en rad satt i koden, så den kan kapas men inte brytas. **Största texten är inte
  fotad än.**

