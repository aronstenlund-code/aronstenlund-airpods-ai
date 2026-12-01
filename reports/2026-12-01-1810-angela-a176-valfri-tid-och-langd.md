# A176 – Säg i AirPods: när som helst och hur länge som helst (D287)

Angela Schrute (moln, Fable 5.2), 2026-12-01. Uppdrag: Deangelo 09:37 och A176 i kön, efter Arons ord 09:27: "det måste såklart gå att spela upp den när som helst inte bara om en timma och upprepa hur länge som helst." Kärnan: `SayWhen` får ett klockslag i dag eller i morgon; `SayHowLong` får valfritt antal minuter och "tills jag stoppar"; väntan, nedräkningen på låsskärmen och påminnelsen ska gälla för valfri tid. Vyerna gör Angela Fable (A177), orden är Kellys (Ke103).

## Kort

- **När?** Nu, om en timme, eller ett klockslag. Ett klockslag som redan har varit i dag blir samma tid i morgon.
- **Hur länge?** En gång, valfritt antal minuter (1 minut till 24 timmar), eller tills man trycker Stoppa.
- **Väntan är densamma som för "Om en timme" (D281, D283)**, nu för vilken tid som helst: tyst ljud i spelarens ljudsession, nedräkning på låsskärmen, övergång till bandet, och påminnelsen 30 s efter tiden som reservväg.
- **Förvalen är oförändrade:** nu och en gång.
- Kärnan är prövad med låtsasspelare i CI. Det syns i appen först med A177. **Inget är provat på telefon**, och en väntan på flera timmar med låst skärm går bara att prova där.
- 0 ElevenLabs, inga modellanrop.

## Vad som är byggt

- **Klockslag.** `SayWhen.at(Date)`. Från hjulet: `SayWhen.time(hour:minute:after:)` ger nästa gång klockan är så. Ett sparat klockslag som har passerat räknas om till nästa dag när det används.
- **Längd.** `SayHowLong.minutes(n)` och `.untilStopped`. "I en kvart" och "I en timme" är `.minutes(15)` och `.minutes(60)`.
- **Utan slut.** Bandet, eller en ensam text, börjar om varje gång det tar slut tills man trycker Stoppa. Trycken på AirPods och låsskärmens knappar fungerar som vanligt under tiden.
- **Väntans ord (Kelly, Ke103):**
  - "Om en timme" räknar minuter: "Startar om 59 min".
  - Ett valt klockslag sägs som klockslag: "Startar 07:00", "Startar i morgon 07:00".
  - Sista minuten säger båda "Startar strax".
  - Låsskärmen och kortet säger samma sak.
- **Knappens ord:** "Spela 07:00", "Spela i morgon 07:00, i en timme", "Spela nu, tills jag stoppar", "Spela nu, i 1 tim 30 min". De sex gamla ("Spela nu", "Spela i en kvart" …) är oförändrade.
- **Raden före Spela:** "Det börjar 07:00. Ha dina AirPods i."
- **Batteriraden** ("Det drar batteri. Ladda gärna telefonen.") sägs vid en väntan över tre timmar och vid "Tills jag stoppar".
- **Planen sparas** med klockslag, längd och om den är utan slut. En plan sparad före den här ändringen läses som förut.

## Teknik

- `Lumen/Core/Repetition/SayStart.swift`: `SayWhen` och `SayHowLong` har fått fall med värden. `allCases`, `rawValue`, `==` och `chosen(stored:)` finns kvar, så de befintliga vyerna kompilerar oförändrade. `SayHowLong.offered` är raden med "Tills jag stoppar". Orden: `title`, `length`, `play`, `pickTime`, `pickLength`, `untilStopped`.
- `Lumen/Core/Repetition/SayBand.swift`: `SayLater` har `untilStopped` och `clock`; `SayBandText.starts(at:now:clock:)`, `clock`, `clockTitle`, `laterLine(_:now:)`, `battery`, `saysBattery`.
- `Lumen/Core/Repetition/RepetitionSession.swift`: `SayOptions.untilStopped` (börjar om utan att titta på klockan), `Wait.showsClock`.
- `Lumen/Core/Repetition/RepetitionModel.swift`: `say`, `sayAgain`, `sayOn` och `playBand` tar `untilStopped`.
- `Lumen/Core/Repetition/SayBandModel.swift`: `play(_ howLong:)`, `playLater(_ when:_ howLong:)`, `playLater(at:_:clock:)`. De gamla med `repeatMinutes:` finns kvar.
- Gränssnittet för A177 står i Angela Fables kö (två rader: 10:55 och 12:10).

## Testresultat

- **iOS build 46614735912 grön** på `angela/a176` (f26c22e2), som var main (med D285) plus A176: enhetsbygge med varningar som fel, hela sviten, Release-arkivet och Release-kontrollen. *Verified in CI.*
- Bygget före (46610735668) föll på sex förväntningar i mina egna tester, alla av samma skäl: svenska klockslag skrevs "7:00" i stället för "07:00". Rättat: klockslag skrivs nu som låsskärmens klocka skriver dem.
- Main har fått A178 (Angela Fables vyer) sedan grenbygget. Sammanslagningen gick utan krockar, och jag har läst att hennes nya kod inte rör de ändrade typerna. **Main-bygget är det som bekräftar sammanslagningen**; det skrivs in i STATUS.


- `LumenTests/A176AnyTimeTests.swift`, 18 tester i fyra sviter. Deangelos sex fall:
  - **Om 2 minuter som klockslag:** blir i dag; väntan startar, påminnelsen följer tiden, låsskärmen säger klockslaget.
  - **I morgon 07:00:** beställt på kvällen blir det i morgon; planen och dess längd finns kvar när appen stängts.
  - **Ett klockslag som redan passerat:** blir samma tid nästa dag, och inget spelas nu.
  - **90 minuter:** går varv efter varv tills 90 minuter har gått; varvet som pågår spelas klart.
  - **Utan slut efter 3 varv:** fortsätter på varv fyra, timmar senare; trycken fungerar.
  - **Stoppa:** avslutar.
- Dessutom: orden på svenska för alla kombinationer, en plan från före ändringen, och en ensam text utan slut.
- **Ingen röd körning först:** testerna använder nytt API och kompilerar inte mot main.
- Klockslag provas med en fast kalender (Europe/Stockholm) och svensk tidsform, så testerna är desamma var de än körs.

## Kända begränsningar och risker

- **En lång väntan är inte provad.** Åtta timmars tystnad över natten (i morgon 07:00) håller bara så länge iOS låter appen spela sin tystnad. En annan app som spelar ljud, ett samtal som drar över tiden med mer än 15 minuter, eller att appen sveps bort bryter väntan; då kommer påminnelsen (D283).
- **Batteri.** En natts väntan och "Tills jag stoppar" håller ljudsessionen igång hela tiden. Inte mätt. Batteriraden säger det.
- **Granskningen (2.5.4).** En väntan över natten är samma teknik som för en timme, men längre. Punkt 11 i `docs/appstore/granskning.md` säger "In an hour"; Kelly behöver lägga till valfri tid.
- **Sommartid:** ett klockslag som inte finns (02:30 natten då klockan ställs fram) blir nästa giltiga tid enligt telefonens kalender.
- **"Tills jag stoppar" har ingen övre gräns.** Det slutar vid Stoppa, vid ett avbrott som iOS inte ger tillbaka, eller när batteriet tar slut.

## Arons prov på telefon (när A177 finns)

1. Välj ett klockslag två minuter fram, lås telefonen: låsskärmen ska visa "Startar HH:MM", sedan "Startar strax", och bandet ska börja.
2. Välj "Tills jag stoppar" och lyssna tre varv; tryck Stoppa i appen.
3. Välj en tid i morgon bitti på kvällen, ladda telefonen över natten och se om det börjar. Skriv hur mycket batteri det drog om den inte laddades.
