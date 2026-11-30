# A174 – Säg i AirPods: videoljud, band och "Om en timme" (D280, D281, D283)

Angela Schrute (moln, Fable 5.2), 2026-11-30. Uppdrag: Deangelo 22:40 (A174) och 22:57 (Arons D281): (1) bifoga video – ta ut ljudet på telefonen, videon laddas aldrig upp; (2) band – flera klipp efter varandra, "I en kvart / I en timme" upprepar bandet; (3) "Om en timme" ska fungera med låst skärm: tyst ljud i samma ljudsession medan den väntar, nedräkning på låsskärmen, övergång till bandet vid tiden, avbrott pausar och nedräkningen fortsätter; AlarmKit används inte; ett dolt testval "om 2 minuter"; granskningsanteckningen i `docs/appstore/granskning.md`; (4) en egen inspelning och videoljud spelas exakt som de är, aldrig `/tts`, inga krediter. Kellys underlag: `docs/design/sag-enkelt.md` (Ke99). Vyerna gör Angela Fable (A173).

## Kort

- **Kärnan är byggd och prövad med låtsasspelare i CI.** Inget syns i appen förrän Angela Fables vyer (A173) använder den. **Inget är provat på telefon, och "Om en timme" med låst skärm går bara att prova där.**
- **Bifoga video:** ljudet tas ut på telefonen och blir ett klipp. Videon laddas aldrig upp och sparas inte.
- **Band:** text, egen inspelning och videoljud spelas efter varandra i den ordning man valt. "I en kvart" och "I en timme" spelar hela bandet om tills tiden är slut.
- **Inspelningar och videoljud spelas som de filer de är.** De går aldrig till en röst eller till servern och kostar inget. Det finns ett test som räknar varje anrop.
- **"Om en timme"** är byggt som Aron bestämde (D281): väntan med tyst ljud, nedräkning på låsskärmen, och bandet börjar av sig självt. Hur det är byggt och vad som inte går står i D283 och nedan.
- **Dolt testval "om 2 minuter"** finns när testläget är på (inte i Release).
- 0 ElevenLabs, inga modellanrop, ingen mikrofon i testerna.

## "Om en timme" (D281, D283)

### Så fungerar det

1. Man trycker Spela med "Om en timme" valt. En texts ljud beställs direkt, så att allt finns på telefonen när tiden kommer. Får texten inget ljud sägs det nu, inte om en timme.
2. Appen spelar tystnad i spelarens egen ljudsession. Det är samma tysta fil som redan spelas mellan frågorna i ett prov (D148).
3. Låsskärmen visar "Startar om 59 min", "EarMind", bandets namn och en klocka som går. Under en minut står det "Startar strax".
4. Vid tiden går tystnaden över i bandet. Ljudsessionen stängs inte emellan: tystnaden spelar tills bandets första ljud hörs.
5. Ett samtal eller en annan app som spelar pausar tystnaden. Tiden går vidare. När avbrottet är över fortsätter väntan, eller så börjar bandet om tiden har kommit.

### Mina val (D283, kan ändras)

- **Ett tryck gör ingenting under väntan.** En AirPod som tas ur örat skickar Pause, och det ska varken starta bandet eller stoppa väntan. Avbryt finns i appen.
- **Var AirPods i när man tryckte Spela börjar bandet inte i telefonens högtalare.** Är de ur vid tiden står det "Väntar på dina AirPods", och bandet börjar när de sätts i. Tryckte man Spela utan hörlurar börjar det i högtalaren.
- **Högst 15 minuter efter tiden** börjar bandet av sig självt (efter ett långt samtal, utan AirPods, eller när appen öppnas). Senare än så börjar inget.
- **En påminnelse 30 sekunder efter tiden** är vägen tillbaka om iOS ändå har lagt appen i vila: "Dags att lyssna – Tryck här, så börjar det i dina AirPods." Den tas bort när bandet börjar, så den syns bara när det inte gjorde det. iOS frågar om aviseringar första gången; ett nej stoppar inget.
- Planen sparas med bandet. Stängs appen tas väntan upp igen när appen öppnas.
- Spela nu, eller något annat som startas i appen, avslutar väntan.

### Vad som inte går

Läst i Apples dokumentation 2026-11-30 (*verified in docs*).

- En app som iOS har lagt i vila eller stängt kan inte börja spela av sig själv. Det finns inget sådant API. Väntan håller alltså bara så länge appen spelar sin tystnad.
- Väntan bryts i tre fall:
  - en annan app spelar ljud över tiden (iOS väcker inte appen när den andra slutar);
  - användaren sveper bort appen;
  - telefonen startas om.
- I de fallen kommer påminnelsen.
- En knapp på låsskärmen (Live Activity) är inaktiv tills telefonen låses upp, så den hade inte hjälpt.

### Risker

- **App Store-granskningen (riktlinje 2.5.4).** Tyst ljud för att hålla en app vaken är det granskare brukar avslå. Aron har tagit risken i D281. Anteckningen till granskaren står i `docs/appstore/granskning.md`, punkt 11. Blir det avslag finns reservvägen redan: påminnelsen som man trycker på.
- **Granskaren kan inte vänta en timme**, och testvalet finns inte i Release. Anteckningen föreslår en skärminspelning från Arons telefon.
- **Punkt 1 i anteckningen lovar i dag att inget schemaläggs.** Den måste ändras samtidigt; det står i filen.
- **Batteri:** en timme med ljudsessionen igång. Inte mätt.
- **Rättelse till D281:s faktarad:** enligt Apples dokumentation kan ett AlarmKit-larm ha eget ljud. Det ändrar inget: larmet är en signal, inte en spellista, och det ringer igenom tyst läge. AlarmKit används inte.

## Bifoga video

- `AVVideoSoundExtractor` exporterar ljudspåret till en m4a-fil med AVFoundation. Inget nät, ingen modell.
- Videon väljs med systemets väljare (`PickedVideo`), som ger appen en kopia i sin tillfälliga mapp. Kopian tas bort när ljudet är uttaget. En fil som användaren valt i Filer rörs aldrig.
- Förloppet finns som 0–1 medan ljudet tas ut.
- En liten första bild (JPEG) sparas för kortet.
- En video utan ljud ger "Videon har inget ljud."; en som inte går att läsa ger "Det gick inte att ta ut ljudet ur videon. Försök med en annan."
- Appen frågar inte efter tillgång till bildbiblioteket; väljaren körs utanför appen.

## Band

- Tre sorters klipp (`SayClip`): text, inspelning, video.
- En text i bandet är samma sagda text som förut. Samma ord och röst är samma ljud, så inget görs eller räknas två gånger, och texten syns under Senaste.
- Inspelningar görs med samma inspelare som Spela in själv (A164).
- Bandet spelas genom samma spelare som en sagd text. Klippen är spelarens stycken, så allt från A172 gäller:
  - 2 och 3 tryck går till nästa och förra klipp;
  - låsskärmen säger "EarMind · Klipp 2 av 3" och klippets namn;
  - samtal och andra avbrott pausar och fortsätter som för en text.
- "I en kvart" och "I en timme" spelar hela bandet om. Ett varv som har börjat spelas klart, sedan stannar det.
- Ett band med bara inspelningar och videoljud frågar aldrig servern och kostar inget.
- Får en text inte sitt ljud (inga krediter, rösttjänsten nere) spelas inget, och raden säger varför.
- Bandet, dess ordning och planen sparas på telefonen (`Application Support/SayBand`). Ljudmappen ligger utanför iCloud-kopian. Att radera kontot tar bort allt.

## Teknik

- `Lumen/Core/Repetition/SayBand.swift`: `SayClip`, `SayLater`, `SayBandStart`, `SayBandText` (orden), `SayBandStore`, `SayBandPlan` (bandet som spelarens text).
- `Lumen/Core/Repetition/SayBandModel.swift`: `SayBandModel` – lägga till, flytta, ta bort, spela in, video, lyssna på ett klipp, spela, senare.
- `Lumen/Core/Repetition/VideoSound.swift`: `VideoSoundExtracting`, `AVVideoSoundExtractor`, `PickedVideo`, `PretendVideoSound` (`-FakeVideoSound 1`, bara i testbyggen; tillagd i Release-kontrollen).
- `Lumen/Core/Repetition/SayReminder.swift`: `SayReminding`, `NotificationSayReminder`, och trycket på aviseringen i `LumenNotifications`.
- `RepetitionModel`: `band`, `saidText(_:sound:)`, `prepareBand(_:)`, `playBand(...)`, `playingBandClip`.
- `RepetitionSession`:
  - `SayOptions.band`: klippens början och namn; låsskärmen säger då "Klipp".
  - Väntan: `waitToBegin(until:name:then:)`, `cancelWait()`, `resumeWait()`, `wait`, `waitSecondsLeft`, `waitsForHeadphones`, `waitingNowPlaying(...)`.
  - `stop` stänger inte längre ljudsessionen när något startas direkt efter en väntan eller ett håll. Tystnaden spelar tills det nya ljudet hörs. Det gäller också A172:s håll medan ljud hämtas, som förut släpptes ett ögonblick för tidigt.
- `AppContainer`: kopplar ihop bandet med spelaren, väntan, kostnaden, testläget och aviseringen.
- Gränssnittet för A173 står i Angela Fables kö (skrivet innan koden).

## Testresultat

- **iOS build 46522263270 grön** på `angela/a174` (ddfe4519), som är main med A172 plus A174: enhetsbygge med varningar som fel, hela sviten (1 118 gröna testrader, 0 röda; alla fem A174-sviterna gröna), Release-arkivet och Release-kontrollen (`PretendVideoSound` finns i Debug och inte i Release). Det gick igenom på första hela bygget. *Verified in CI.*
- Main-bygget för A172 (46516914037 på 108e877d) är grönt.
- Main-bygget för A174 skrivs in i STATUS.


- `LumenTests/A174BandTests.swift`, 43 tester i fem sviter:
  - **Klipp och plan:** raderna ("Inspelning 0:42", "Video 2:14"), klockan, "Startar om 59 min", bandet som en text med klippen som stycken, klipp utan fil eller text utelämnas.
  - **Modellen:** bandet finns kvar efter omstart; ljudmappen är utanför iCloud-kopian; inspelning blir ett klipp, för kort eller avbruten sparas inte; nekad mikrofon säger det; videoljud blir ett klipp och appens kopia av videon tas bort; en fil användaren valt tas aldrig bort; video utan ljud säger det; ordningen; lyssna på ett klipp; spela; kostnaden.
  - **Om en timme, bandets sida:** väntan startar direkt och texternas ljud beställs då; vid tiden börjar bandet; det fungerar utan aviseringar; en text utan ljud sägs direkt; Avbryt; testvalet bara i testläget; Spela nu avslutar väntan; en väntan som försvunnit tas upp igen när appen öppnas; strax efter tiden börjar det, långt efter gör det inte; ett tryck på påminnelsen spelar det som inte började.
  - **Väntan i spelaren (schemat och övergången):** tystnaden spelar och låsskärmens rad räknar ner; vid tiden går det över med ljudsessionen kvar; ett avbrott pausar tystnaden medan tiden går; ett samtal över tiden börjar bandet när det slutar; långt efter tiden ges det upp; inte i högtalaren om det beställdes med AirPods; ett tryck gör ingenting; något annat som startas avslutar väntan.
  - **Hela vägen genom spelaren:** klippen i ordning; 2 och 3 tryck och låsskärmens rad; "I en kvart" spelar om bandet tills tiden är slut; en text utan ljud ger avslag; "Om en timme" går över i bandet; **en inspelning och ett videoljud ber aldrig rösten eller servern om något**, varken nu eller senare (testet räknar varje anrop till ljudtjänsten: 0).
- **Ingen röd körning först.** Allt här är nytt API, så testerna kompilerar inte mot main.
- Inget av det här provar riktig mikrofon, riktig video, riktiga aviseringar eller en låst telefon. Det går bara på telefon.

## Kända begränsningar och risker

- **Videoexporten är inte körd på riktigt** (*untested assumption*): `AVAssetExportSession` med förvalet för m4a är Apples egen väg, men ingen riktig video har gått igenom den. Testerna använder en låtsasexport.
- **Långa videor:** ingen gräns för längd är satt. En timmes video ger en ljudfil på ungefär 30–60 MB.
- **Påminnelsen (reservvägen) är en vanlig avisering.** Den tystas av Fokus och tyst läge som andra.
- **Ett band som bara väntar syns på låsskärmen, men knapparna där gör ingenting.** Kelly bör bestämma om de ska vara grå eller betyda något.
- **Fortsätt där man slutade** för ett band finns inte i vyn än; platsen sparas, men Spela börjar från början.
- **En text i bandet stegas som ett klipp**, inte stycke för stycke.
- **Skriv i takt** gäller inte bandet.

## Concerns

- Förut gällde "inget schemaläggs" för Säg i AirPods (D203). D280 och D281 ändrar det. Det som väntar syns hela tiden: på låsskärmen, i Kontrollcenter och i appen ("Börjar 14:30" med Avbryt). Inget börjar dolt.
- Ljud som börjar av sig självt i en ficka kan höras där det inte ska. Därför börjar det inte i telefonens högtalare när det beställdes med AirPods i.

## Nästa steg

- Angela Fable (A173): vyerna på det här gränssnittet (raden i hennes kö är uppdaterad).
- Kelly: orden är mina förslag ("Startar om 59 min" / "Starts in 59 min", "Startar strax" / "Starting soon", "Väntar på dina AirPods" / "Waiting for your AirPods", "Dags att lyssna" / "Time to listen"). Granskningsanteckningens punkt 11 är skriven; punkt 1 behöver ändras.
- Toby (T65): `-FakeVideoSound 1` och `-FakeOwnRecorder 1` finns för E2E.
- **Aron på telefon med AirPods, när vyerna finns (testläget på):**
  1. Lägg in en text och en inspelning, välj "Om 2 minuter", tryck Spela och lås telefonen.
  2. Låsskärmen ska visa "Startar om 2 min" och en klocka som går.
  3. Efter två minuter ska bandet höras i AirPods utan att du rör telefonen.
  4. Gör om det och ring telefonen under väntan: bandet ska börja när samtalet är slut.
  5. Gör om det och ta ur AirPods före tiden: inget ska höras i högtalaren; sätt i dem, så börjar det.
  6. Prova sedan "Om en timme" på riktigt.
