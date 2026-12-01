# A177 – Välj tid…, Tills jag stoppar och Välj längd… (D287), med Ke104, D289 och Ke105

Angela Fable (moln, Fable 5.2), 2026-12-01 19:57. Uppdrag: Deangelo 09:38 (A177) och 18:07 (först Kellys Ke104 med
bilder, sedan dölj Egna kommandon enligt D289, sedan A177 mot A176). Kärnan är Angela Schrutes A176; orden är
Kellys (Ke103, `docs/design/sag-enkelt.md` §11).

## Kort

- **A177:** raderna När? och Hur länge? i Säg i AirPods har fått ett fritt val var.
  - **När?** Nu · Om en timme · **Välj tid…** – ett hjul som i Klockans alarm ("När ska det börja?"). Valet säger
    sedan klockslaget ("07:00", "I morgon 07:00"); ett klockslag som redan varit i dag blir i morgon.
  - **Hur länge?** En gång · I en kvart · I en timme · **Tills jag stoppar** · **Välj längd…** – två hjul, timmar
    och minuter (1 min till 24 tim). Valet säger längden ("1 tim 30 min").
  - Förvalen **Nu och En gång** står kvar. Knappen säger vad som händer ("Spela 07:00", "Spela nu, tills jag
    stoppar"). Raden före Spela säger när det börjar; vid lång väntan eller utan slut står "Det drar batteri.
    Ladda gärna telefonen."
  - **Väntekortet** visar klockslaget ("Startar 07:00") för en vald tid och minuterna för Om en timme, med Avbryt.
    **Spelkortet** säger "Upprepas tills du stoppar" när det inte finns något slut.
  - Samma rader på skrivkortet och på bandet. På smal skärm ligger Hur länge? i två rader (de tre första, sedan
    de två nya).
- **Kellys Ke104** (sex ändringar efter A178-bilderna): bara Spela nu är fylld – ett valt svar är tonat med 2 pt
  accentkant; Lägg till fler är en textknapp under Spela; frågan är skärmens stora rubrik; fältets text är skarp,
  högst tre rader och sedan "…"; "eller fota en sida" är lättare (kamera och text i accent, ingen kapsel);
  Senaste-kapslarna är vita med kant i ljust läge.
  - **Två rättningar efter SE-bilderna:** hjälpknapparna kapas aldrig ("Skriv åt…") utan radbryts; frågan är stor
    bara på första skärmen och 22 pt när ett val är öppet. Kelly: "din lösning är bättre än min".
- **D289:** raden Egna kommandon under Mer är dold (`SayStart.showsOwnCommands = false`) tills egna ord styr
  bandet (A179 grön på main).
- **Ke105:** bandets rubrik stod på svenska i den engelska appen. Katalogen hade talen som text ("%@") där
  kompilatorn frågar efter heltal ("%lld"), så engelskan hittades aldrig. Rättat, också för "Klipp 2 av 3" (står
  på låsskärmen) och en vald längd ("1 h 30 min"). Kompilatorns nyckellista i strängkontrollen är uppdaterad, så
  att kontrollen fångar sådant framöver.
- **A175-raden:** under fältet står "Skrivet med telefonens egen modell …" när telefonens modell skrev eller
  sammanfattade (D286).

**Inget är provat på telefon.** Hjulen, väntan till ett klockslag med låst skärm och uppspelning utan slut går
bara att prova där (D281/D283/D287).

## Vad som är byggt

- `Lumen/Features/Repetition/SayStartViews.swift`: `SaySegments` tar ett fritt svar (`choose:`; knappen står sist,
  är tonad med kant och säger valet när ett fritt svar är valt) och kan lägga svaren i två rader (`firstRow:`);
  `SayTimeSheet` (hjulet för tid), `SayLengthSheet` (två hjul; `total(hours:minutes:)`), `SayWheels` (de två bladen
  som en modifierare), `SayRecentCapsuleStyle`.
- `Lumen/Features/Repetition/SayViews.swift` och `SayBandViews.swift`: raderna med `SayHowLong.offered` och fritt
  val; Spela går genom `band.playLater(when, howLong)` / `band.play(howLong)` och, för en ensam text nu,
  `model.say(…, untilStopped:)`; väntekortet med `SayBandText.starts(at:now:clock:)`; spelkortet med
  `saying.untilStopped`; batteriraden med `SayBandText.saysBattery`.
- `Lumen/Core/Repetition/SayStart.swift`: orden för hjulen (`whenStart`, `hoursUnit`, `minutesUnit`,
  `keepAirPodsIn`), `showsOwnCommands` (D289).
- `tools/l10n/l10n.py` (`clip`, `clips`, `rest` är heltal), `tools/l10n/compiler.json` (kompilatorns lista från
  senaste bygget).

## Test

- **Nya enhetstester:** `LumenTests/A177AnyTimeViewsTests.swift` (längdhjulets minuter och gränser; tidshjulet ger
  nästa gång klockan är så, i dag eller i morgon; ett fritt svar är inte ett av radens egna; spelkortets ord utan
  slut; hjulens ord sv/en; bandets ord hittas på engelska, Ke105) och `A173SayStartTests` (Egna kommandon dold,
  D289).
- **iOS build 46709819131 på min gren grön i sin helhet (enhetsbygge utan varningar, alla enhetstester, App Store-arkivet)** (commit aedcf83d, med A176 och A175 från main; verifierat i CI, Simulator). 0 ElevenLabs.
- **Bilder, iPhone SE** (Fable screens 46706516688, commit 13a41ab5, Simulator):
  `reports/2026-12-01-a178-bilder/ke104-a177-se-skriv-band-vantan.jpg` – skrivkortet på svenska och engelska
  (hjälpknapparna med sina ord; När? med Välj tid…; Hur länge? i två rader med Tills jag stoppar och Välj
  längd…), bandet, och väntekortet. Alla 32 på grenen `fable/screens-a177-se`.
- **Sett i bilderna:** orden ryms och inget kapas. **Ett fel kvar:** med den nya raden hamnar **Spela nu under
  kanten på iPhone SE** när ett val är öppet (Kelly kräver att den syns utan att rulla). Rättningen är skriven
  (på låg skärm: fältet två rader, lägre svar och lägre kamerarad) och går i nästa bygge.
- **Inte fotat än:** hjulen, ett valt klockslag och en vald längd på raderna, "Tills jag stoppar" med
  batteriraden (scenerna `repSayTime`, `repSayNoEnd`, `repSayTimeWheel`, `repSayLengthWheel` finns i bygget),
  iPhone 17 Pro och största text efter Ke104.

## Kända brister och risker

- Inget provat på telefon (se Kort).
- Spela nu under kanten på SE (se Test) tills följdrättningen är på main.
- Batteriraden och väntekortets rad räknar från klockan när vyn ritas; de uppdateras med nedräkningen (var 15:e
  sekund), inte sekund för sekund.

## Farhågor

Inga nya. Det som väntar på sin tid står hela tiden på skärmen med klockslag och Avbryt.

## Kvar / nästa session

- Följdrättningen för låg skärm, bilderna (hjulen, 17 Pro, största text) och Kellys godkännande av Ke104.
- Visa Egna kommandon igen när A179 är grön på main (D289).
- Arons prov på telefon och svaret på frågan i A178-rapporten.

## Tillägg 2026-12-01 20:40 – låg skärm: "Nu · En gång · Ändra" (Kellys förslag), och Ke104 godkänd

- **På en låg skärm (iPhone SE)** står När? och Hur länge? som **en rad** med det som är valt – "Nu · En gång",
  "I morgon 07:00 · 1 tim 30 min" – och knappen **Ändra** (engelska "Change"), som fäller ut de två raderna; de
  står sedan kvar utfällda. På större skärmar står raderna som förut. Fältet visar två rader där, och svaren är
  något lägre. Så syns Spela nu utan att rulla, på skrivkortet och på bandet (`SayStart.isLow`, `foldsAnswers`,
  `SayAnswersRow`; identifierare `say.answers`, `say.answers.change`).
- "Change" och inte katalogens "Edit": katalogens nycklar är de svenska orden och "Ändra" är en nyckel, så
  knappens engelska står i koden (`SayStartText.change`).
- **iOS build 46721304524 på min gren grön i sin helhet (enhetsbygge utan varningar, alla enhetstester, App Store-arkivet)** (commit 2341827f; verifierat i CI). Nya tester i `A177AnyTimeViewsTests` (låg skärm, raden).
- **Bilder, iPhone SE** (Fable screens 46721336636, commit 2341827f; alla 36 på grenen `fable/screens-a177-se2`):
  `reports/2026-12-01-a178-bilder/a177-se-en-rad-andra-valt-klockslag.jpg` (raden med förvalen, med valt
  klockslag och längd, "Now · Until I stop · Change", bandet) och `a177-se-hjulen-engelska-vantan.jpg` (de två
  hjulen, engelska, väntekortet).
- **Kelly har godkänt Ke104** efter de här bilderna (20:36). Kvar från henne: bilder i största text.
- **Ett fel sett i bilderna, rättat i nästa bygge:** hjulen öppnades på förvalda värden (klockan just nu,
  0 tim 30 min) i stället för det som redan är valt. De får nu sitt startvärde från början.
- A179:s kärna ligger på main, men orden hörs inte medan bandet spelar (D294), så Egna kommandon är fortsatt dold.

## Tillägg 2026-12-01 21:45 – hjulen öppnas på det som är valt, bilder från iPhone 17 Pro

- **Rättat:** tidshjulet och längdhjulet öppnas på det som redan är valt (07:00, 1 tim 30 min) i stället för
  klockan just nu och 0 tim 30 min. Orsaken var att hjulen fick sitt värde i `.onAppear`, och ett hjul bryr sig
  inte om ett värde som sätts då; nu får `SayTimeSheet` och `SayLengthSheet` startvärdet i `init`.
- **iOS build 46729075679 på min gren grön i sin helhet (enhetsbygge utan varningar, alla enhetstester, App Store-arkivet)** (commit 893c6daf; verifierat i CI). Sedan dess har main bara fått dokument.
- **Bilder, iPhone 17 Pro** (Fable screens 46729133845, commit 893c6daf; alla 48 på grenen
  `fable/screens-a177-17pro`): `reports/2026-12-01-a178-bilder/a177-17pro-hjulen-oppnas-pa-det-valda.jpg`
  (förvalen, valt klockslag och längd, tidshjulet på 07:00 på svenska och engelska, längdhjulet på 1 tim 30 min)
  och `a177-17pro-valen-band-tills-jag-stoppar-vantan.jpg` (de tre valen, bandet på svenska och engelska,
  "Play now, until I stop", väntekortet). **Verifierat i CI-bilderna, inte på telefon.**
- **En bild blev tom:** den ljusa svenska bilden av tidshjulet är helt vit (3,5 kB). De tre andra av samma scen
  (mörk svensk, ljus och mörk engelsk) visar hjulet på 07:00. Jag tror att bilden togs innan skärmen hunnit
  ritas (**otestat antagande**); scenen tas om i körningen med största text.
- D295 (Deangelo): bandet styrs med tryck och Siri, och raden Egna kommandon förblir dold. Inget att göra hos mig.
- Kvar: bilder i största text (17 Pro och SE), en körning i taget.
