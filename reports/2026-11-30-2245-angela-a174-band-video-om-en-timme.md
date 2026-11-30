# A174 – Säg i AirPods: videoljud, band och "Om en timme" (D280, D281)

Angela Schrute (moln, Fable 5.2), 2026-11-30. Uppdrag: Deangelo 22:40 och A174 i kön: (1) bifoga video – ta ut ljudet på telefonen, videon laddas aldrig upp; (2) band – flera klipp efter varandra, "I en kvart / I en timme" upprepar bandet; (3) "Om en timme" med låst skärm – utred med fakta vad iOS 26 tillåter, välj det som fungerar och klarar App Store-granskning, skriv valet och vad som inte går i DECISIONS. Kellys underlag: `docs/design/sag-enkelt.md` (Ke99). Vyerna gör Angela Fable (A173).

## Kort

- **Kärnan är byggd och prövad med låtsasspelare i CI.** Inget syns i appen förrän Angela Fables vyer (A173) använder den. Inget är provat på telefon.
- **Bifoga video:** ljudet tas ut på telefonen och blir ett klipp. Videon laddas aldrig upp och sparas inte.
- **Band:** text, egen inspelning och videoljud spelas efter varandra i den ordning man valt. "I en kvart" och "I en timme" spelar hela bandet om tills tiden är slut.
- **"Om en timme" är en påminnelse som man trycker på.** iOS låter inte en app börja spela av sig själv med låst skärm. Texten som gäller är Kellys andra: "Om en timme får du en påminnelse. Tryck på den, så börjar det." Skälen står i D281 och nedan.
- 0 ElevenLabs, inga modellanrop, ingen mikrofon i testerna.

## "Om en timme": vad iOS 26 tillåter

Läst i Apples dokumentation 2026-11-30 (*verified in docs* där inget annat sägs).

| Väg | Fungerar med låst skärm? | App Store | Valt |
|---|---|---|---|
| Appen väcks vid ett klockslag och börjar spela | Nej. Det finns inget sådant API; en app i bakgrunden vilar om den inte spelar ljud | – | – |
| Hålla ljudsessionen igång med tystnad i en timme | Ja, tekniskt, tills ett samtal eller en annan app tar ljudet | Risk för avslag (2.5.4: bakgrundstjänster bara för sitt syfte) | Nej |
| Lokal avisering som man trycker på | Aviseringen kommer; bandet börjar när man trycker och låser upp | Ja | **Ja** |
| AlarmKit (larm med knapp) | Ja, med ett tryck på larmet | Ja, för larm och timrar | Nej som förval |
| Knapp på låsskärmen (Live Activity) | Knappen är inaktiv tills man låser upp | Ja | Nej |

- **Tystnad i en timme.** Appen håller redan ljudsessionen igång med tystnad i högst 60 s medan ljudet hämtas (D279). En timme är en annan sak:
  - riktlinje 2.5.4 tillåter bakgrundstjänster bara för sitt syfte;
  - andra appar har fått avslag för tystnad som håller appen vaken (min kännedom, *untested assumption*, det står inte i riktlinjen);
  - det drar batteri;
  - ett samtal eller en annan app som tar ljudet avbryter väntan, och appen kan inte ta den tillbaka.
- **AlarmKit.** Ett larm går igenom tyst läge och Fokus och ringer högt i telefonens högtalare. Det är fel i ett klassrum. Det kan bli ett eget val ("Ring som ett larm") om Aron vill ha det, efter prov på telefon. Appen använder redan AlarmKit för timrar man ber om.
- **Aviseringens eget ljud** spelas av systemet och får vara högst 30 s, så bandet kan inte spelas som aviseringsljud.

### Så fungerar det valda

- Vid tiden kommer aviseringen "Dags att lyssna – Tryck här, så börjar det i dina AirPods."
- Ett tryck på den spelar bandet, hur sent det än är.
- Är appen öppen när tiden är inne börjar bandet av sig självt, utan avisering. Det gäller också om appen är vaken för att den redan spelar något.
- Öppnas appen inom 15 minuter efter tiden börjar bandet också. Senare än så börjar inget av sig självt.
- Planen sparas med bandet och finns kvar när appen stängts.
- Utan tillåtelse för aviseringar sätts ingen plan, och appen säger: "EarMind får inte skicka påminnelser. Slå på dem i Inställningar › EarMind › Aviseringar."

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
- `RepetitionModel`: `band`, `saidText(_:sound:)`, `playBand(...)`, `playingBandClip`.
- `RepetitionSession.SayOptions.band`: klippens början och namn; låsskärmen säger då "Klipp".
- `AppContainer`: kopplar ihop bandet med spelaren, kostnaden och aviseringen.
- Gränssnittet för A173 står i Angela Fables kö (skrivet innan koden).

## Testresultat

BYGGRAD

- `LumenTests/A174BandTests.swift`, 27 tester i fyra sviter:
  - **Klipp och plan:** raderna ("Inspelning 0:42", "Video 2:14"), klockan, bandet som en text med klippen som stycken, klipp utan fil eller text utelämnas.
  - **Modellen:** bandet finns kvar efter omstart; ljudmappen är utanför iCloud-kopian; inspelning blir ett klipp, för kort eller avbruten sparas inte; nekad mikrofon säger det; videoljud blir ett klipp och appens kopia av videon tas bort; en fil användaren valt tas aldrig bort; video utan ljud säger det; ordningen; lyssna på ett klipp; spela; kostnaden.
  - **Om en timme:** påminnelsen sätts och sparas; utan aviseringar sägs det; ett tryck spelar också sent; med appen öppen börjar det självt; väntan i appen; långt efter tiden börjar inget självt; Spela nu glömmer en tid som passerat; ett tryck innan appen hunnit starta sparas.
  - **Hela vägen genom spelaren:** klippen i ordning; 2 och 3 tryck och låsskärmens rad; "I en kvart" spelar om bandet tills tiden är slut; en text utan ljud ger avslag och inget spelas; ett band med bara filer sparar ingen text.
- **Ingen röd körning först.** Allt här är nytt API, så testerna kompilerar inte mot main.
- Inget av det här provar riktig mikrofon, riktig video eller riktiga aviseringar. Det går bara på telefon.

## Kända begränsningar och risker

- **Videoexporten är inte körd på riktigt** (*untested assumption*): `AVAssetExportSession` med förvalet för m4a är Apples egen väg, men ingen riktig video har gått igenom den. Testerna använder en låtsasexport.
- **Långa videor:** ingen gräns för längd är satt. En timmes video ger en ljudfil på ungefär 30–60 MB.
- **Aviseringen är en vanlig avisering.** Den tystas av Fokus och tyst läge som andra. Att göra den tidskänslig kräver en inställning i Arons Apple-konto.
- **Fortsätt där man slutade** för ett band finns inte i vyn än; platsen sparas, men Spela börjar från början.
- **En text i bandet stegas som ett klipp**, inte stycke för stycke.
- **Skriv i takt** gäller inte bandet.

## Concerns

- Förut gällde "inget schemaläggs" för Säg i AirPods (D203). D280 ändrar det. Det som schemaläggs är en synlig påminnelse, och uppspelningen börjar bara när användaren trycker eller har appen öppen. Inget börjar dolt.

## Nästa steg

- Angela Fable (A173): vyerna på det här gränssnittet.
- Kelly: orden i aviseringen är mina förslag ("Dags att lyssna" / "Time to listen"; "Tryck här, så börjar det i dina AirPods." / "Tap here to start it in your AirPods.").
- Toby (T65): `-FakeVideoSound 1` och `-FakeOwnRecorder 1` finns för E2E.
- Aron på telefon, när vyerna finns:
  1. Bifoga en riktig video och lyssna.
  2. Gör ett band med en text, en inspelning och en video; spela "I en kvart" med låst skärm.
  3. Välj "Om en timme", lås telefonen, vänta på påminnelsen och tryck på den.
