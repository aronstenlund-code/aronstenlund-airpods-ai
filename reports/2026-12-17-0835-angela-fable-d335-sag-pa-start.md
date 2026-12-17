# D335: Säg på Start ombyggd, Fortsätt, och Kolla texten rakt till ljud

Angela Fable (moln). Byggt 2026-12-13, landat i `next` 2026-12-17 08:35. Uppdrag: Deangelo D335 (Aron 14:03: uppläsningen i örat och designen först) och Kellys
designgenomgång Ke111 (`docs/design/genomgang-1-1.md`), punkt 2–4, 6, 8 och orden i punkt 11.
Allt ligger på `next` (D334), inte på main. Mina val står i D344.

**Varför fyra dagar mellan bygge och landning:** sessionen stod still från 13 dec 16:45 och fick en ny maskin den
17 dec. Det som inte var pushat då (den här rapporten, raderna till Kelly och Toby och tre incheckningar för
spelaren) har jag återskapat ur sessionens logg. Ingen kod gick förlorad.

## Kort

- **Fältet för anteckningar ligger öppet på Start.** Man behöver inte välja "Skriv" först.
- **Med en text finns en knapp och en rad:** "Spela i AirPods", och under den "Nu, en gång · Astrid · 120 krediter · Ändra".
- **Allt annat ligger i bladet Uppspelning** (När?, Hur länge?, Röst, Hastighet och Mer). Förut stod åtta knappar före Spela.
- **Har texten en sparad plats heter knappen Fortsätt**, med raden "Mening 7 av 12 · Börja om · Ändra".
- **Efter ett foto går det rakt till ljud:** bladet Kolla texten har "Spela i AirPods" längst ner.
- **Det som spelas har ett kort överst på Start** med paus, var man är och Stoppa.
- **Inget är provat på telefon.** Allt är verifierat i bygget och i simulatorns bilder.
- Inga nya modellanrop. 0 ElevenLabs och 0 modellanrop i testerna.

| Påstående | Status |
|---|---|
| Bygget för telefon (varningar räknas som fel), alla enhetstester och Release-arkivet | **verifierat i CI:** iOS build 49126360378 på `fable/next-sag-start` (6a7a7a3b), grön |
| Samma kod sammanslagen med `next` och `main` som de ser ut 17 dec (Angela Schrutes D343 m.m.) | **inte byggt som helhet än.** Sammanslagningen rörde inga av mina filer; bygget på `next` startar med den här pushen och resultatet skrivs på tavlan |
| Start, bladet Uppspelning, spelkortet och Kolla texten ser ut som i avsnitt 1 | **verifierat i simulatorns bilder** (iPhone 17 Pro och SE i ljust och mörkt, 17 Pro med största text, iPad), se avsnitt 4 |
| Systemets klistra in-knapp går att trycka på när det finns text i urklipp | **sett i simulatorns bild** (iPad, scenen med text i urklipp: knappen är blå). **Inte provat på telefon** |
| Fortsätt börjar vid meningen man slutade i | **verifierat i CI** som regel (`SayStart.continues` och kärnans tester); **inte provat på telefon** |
| Ljudet, AirPods och låsskärmen | **inte provat på telefon** |

## 1. Vad som är byggt

### Start (Kellys punkt 2–3)

| Del | Förut | Nu |
|---|---|---|
| Vägen till fältet | Tre kort; man valde "Skriv eller klistra in" först | Fältet ligger öppet under frågan |
| Kortet | Svart i båda lägena, skrivmaskinsstil | Systemets kortfärg (vitt i ljust läge, mörkgrått i mörkt), appens vanliga typsnitt |
| Under texten | "Skriv åt mig" och "eller fota en sida" | Tre knappar: Klistra in, Fota, och Skriv åt mig (Sammanfatta när texten är lång, Ångra efter den) |
| Rensa | Fanns inte | ✕ uppe till höger; Ångra ger tillbaka texten |
| Spela in, Bifoga en video | Två av tre kort | Två rader under det tomma fältet |
| Val före Spela | När? (3 val) och Hur länge? (5 val) på kortet | En rad under knappen; valen ligger i bladet |
| Knappen | "Spela nu", "Spela i en kvart" … | "Spela i AirPods"; med senare start "Spela om en timme", "Spela 19:00" |
| Krediterna | Kapsel uppe till vänster hela tiden | Bara när de inte räcker till texten: "Krediterna räcker inte · Fyll på" i orange |
| Öppna länk | I nedre raden | I menyn ⋯ uppe till vänster, tillsammans med krediterna |
| Nedre raden (Nytt prov) | Låg över kortets nedre del | Göms medan fältet har text eller tangentbordet är uppe |

"Klistra in" är systemets egen klistra in-knapp. Då frågar iOS inte "Tillåt inklistring?", och ett tryck räcker.

### Bladet Uppspelning (punkt 4)

- **När?** tre segment: Nu, Om en timme, Välj tid… (hjulet som förut).
- **Hur länge?** en rad med meny: En gång, I en kvart, I en timme, Tills jag stoppar, Välj längd…
- **Röst** en rad som öppnar röstlistan. **Hastighet** en rad med meny.
- **Fotnot:** "Upprepningar kostar inget. En ny röst blir nytt ljud."
- **Mer:** Hur ska det låta?, Delar (textens delar), Välj bilder, Lägg till fil, Klistra in länk.

### Fortsätt (punkt 3, med Angela Schrutes kärna D338)

- Texten i fältet har en sparad plats → knappen heter **Fortsätt** och börjar vid meningen man slutade i.
- Raden under säger "Mening 7 av 12 · Börja om · Ändra". Börja om spelar från början.
- Spela skriver aldrig över platsen om man inte har valt Börja om. Det gäller också knappen ovanför tangentbordet.
- Raden under Senaste heter alltid "Fortsätt där du slutade". Den visas inte för texten som redan står i fältet.

### Spelkortet (punkt 6)

- Ett kort i systemets kortfärg överst på Start: rund paus/spela-knapp, titeln med en liten pil, raden
  "Mening 4 av 12" (med upprepning också tiden kvar), en tunn linje och Stoppa.
- Ett tryck på kortet öppnar spelaren. Texten visas inte i kortet. Ordet "Stycke" står inte där.
- Medan ljudet görs: "Gör ljudet …" och en snurra där pausknappen ska stå.

### Kolla texten (punkt 8)

- Längst ner: den fyllda knappen **Spela i AirPods**. Den lägger texten i fältet och spelar när bladet har gått ned,
  med valen från Start.
- Under den: **Ändra texten först**. Den gör det Klar gjorde: texten hamnar i fältet och inget spelas.
- Med tangentbordet uppe står de två på en rad, så att texten man rättar behåller sin plats.
- Raden över texten: "Bilden sparas inte." och, när det finns prickar, "Prickade rader var svåra att läsa."
- Räcker krediterna inte (och det är känt) spelas inget; texten står då i fältet med vägen till fler krediter.

### Orden (punkt 11)

- "Stycken · 6" heter "Delar · 6", "Upprepa stycket" heter "Upprepa varje del", och raden om varvet säger
  "3 delar · ett varv ca 2 min".
- "Komprimera stycket", "Ta bort stycket" och "Spelar från det här stycket" säger "delen" av samma skäl.
- Raden under Senaste: "Fortsätt där du slutade".
- Slutskärmens rad "Du har lyssnat igenom hela …" har appens läsbara grå (den var 3,3:1 på vitt).

## 2. Mina val (D344), att säga ja eller nej till

| | Val | Varför |
|---|---|---|
| 1 | Raden med sparad plats har också **Ändra** sist | Annars når man inte hastighet och längd utan att börja om |
| 2 | Raden över Kolla texten säger "Prickade **rader**", inte "ord" | Prickarna markerar hela rader (Kellys egen rättning i A171) |
| 3 | Välj bilder, Lägg till fil och Klistra in länk ligger under **Mer** i bladet | De låg under Mer › + förut; Fota är den synliga vägen |
| 4 | Menyn ⋯ har också **krediterna** ("1,2k krediter kvar") | Butiken ska gå att nå från Start också när krediterna räcker |
| 5 | ✕ följs av **Ångra** på hjälpknappens plats | Ett felaktigt tryck ska inte kosta texten |
| 6 | Rösten i raden visar också **stil och hastighet** när de är ändrade ("Astrid · Lugnt · 1,5×") | Inget ändrar ljudet utan att det syns (A173) |
| 7 | Hastigheterna är de som finns i dag (0,5 · 0,75 · 1,0 · 1,5 och Skriv i takt), inte **1,25×** | Spelaren har inte 1,25 (D151); det är kärnans |
| 8 | Med tangentbordet uppe i Kolla texten står knapparna på **en rad** | Två rader över tangentbordet tog textens plats på en liten skärm |
| 9 | Bandets kort har kvar sina egna val (När?, Hur länge?) | Bandet är nästa steg; Kellys punkt gällde fältet |

## 3. Teknik

- `Lumen/Core/Repetition/SayStart.swift`: vad skärmen visar avgörs här och är testat utan vyer (`stand`, `rows`,
  `helper`, `bigQuestion`, `fieldRows`, `line`, `hidesBottomRow`, `continues`, `whenSegment`), och orden
  (`playNow`, `mainTitle`, `summary`, `leftAt`). `SayStage` bär två saker från fältet till Start: att fältet har text
  och att krediterna inte räcker.
- `Lumen/Features/Repetition/SayFieldViews.swift` (ny): de tonade knapparna, systemets klistra in-knapp
  (`UIPasteControl`), raderna Spela in och Bifoga en video, och bladet `SayPlaybackSheet`.
- `Lumen/Features/Repetition/SayViews.swift`: kortet ombyggt; färgerna är systemets (`SayText.field`, `ink`), det
  svarta kortet och skrivmaskinsstilen är borta. Bladen ligger på vyns yttersta nivå.
- `Lumen/Features/Repetition/RepetitionHomeSection.swift`: menyn ⋯, den orange raden, nedre raden göms.
- `Lumen/Features/Repetition/NoteViews.swift`: Kolla textens fot.
- Ljudlogiken är orörd (Angela Schrutes). Jag använder `model.resumePoint`, `model.sayOn` och `model.say` som de är.

## 4. Tester

**Enhetstester (låtsasröster, inget nät):**
- Nya: `LumenTests/Ke111SayStartTests.swift`, 21 tester. De låser vad Start visar i varje läge, knappens och radens
  ord, när nedre raden göms, Fortsätt, och Kolla textens fot.
- Ändrade för de nya orden: `A173SayStartTests`, `A171NotesTests`, `A148AccessibilityTests` (platshållaren läses i
  ljust och mörkt läge), `A177AnyTimeViewsTests`.
- `python3 tools/l10n/check.py`: 0 fel. Alla nya ord finns på engelska.

**Byggen:**
- iOS build 49126360378 på `fable/next-sag-start` (6a7a7a3b): grön. Bygget för telefon med varningar som fel,
  enhetstesterna, starttiden och Release-arkivet gick igenom.
- Före sammanslagningen med Angela Schrutes kärna (D339): iOS build 49122935128 (bccc67c7) kom förbi bygget för
  telefon och enhetstesterna och avbröts sedan av nästa push.

**Bilder (simulatorn, ljust och mörkt):**

| Enhet | Körning | Gren med bilderna | Tagna på |
|---|---|---|---|
| iPhone 17 Pro, 28 scener | 49123001378 | `fable/screens-13-start-17pro` | bccc67c7 |
| iPhone SE, 12 scener | 49125673463 | `fable/screens-13-start-se` | bccc67c7 |
| iPhone 17 Pro, största text, 7 scener | 49127762248 | `fable/screens-13-start-stor` | 6a7a7a3b |
| iPad, 7 scener | 49129722333 | `fable/screens-13-start-ipad` | 6a7a7a3b |

De två första är tagna före de två rättningarna nedan, de två sista efter.

**Vad bilderna visade, och vad jag gjorde:**

| Sett i bilderna | Åtgärd |
|---|---|
| Den lilla rubriken ("Vad vill du höra i örat?" över bandet, inspelningen och videon) var avskuren i vänsterkanten: "V" syntes inte helt. Felet finns i äldre bilder också | Rättat: rubriken är en egen vy för varje storlek. **Sett hel i iPad-bilden av bandet**; inte sett på telefon i bild än |
| Bilden med tangentbordet visade bladet Uppspelning över fältet | Bildscenens fel, rättat. Appen berörs inte |
| De tre knapparna under fältet får inte plats på en rad på iPhone 17 Pro. Den tredje hamnar på en egen rad (det fattas 10–22 punkter). På iPad står de på en rad | Inte rättat. Frågan går till Kelly |
| Bladet Uppspelning är genomskinligt upptill (systemets glas), så den blå knappen skymtar bakom rubriken | Inte rättat (systemets utseende). Frågan går till Kelly |
| Klistra in är grå när urklipp är tomt | Systemets beteende. Med text i urklipp är den blå (iPad-bilden) |
| Största text: de tre segmenten under När? (Nu, Om en timme, Välj tid…) växer inte med texten; allt annat i bladet gör det | Inte rättat. Systemets segmentkontroll har fast textstorlek. Frågan går till Kelly: rader i stället för segment vid största text? |
| Största text: spelkortets rad kortas ("Mening 2 av 2 ·…"), tiden kvar syns inte | Inte rättat här. Tas med spelaren (nästa landning): raden får två rader vid största text |

**Sammanslagningar.** Grenen innehåller `main` och `next` som de ser ut 17 dec 08:30. Köfiler som inte är mina hade
konflikter, och jag behöll båda sidor i dem: `prompts/queue/kevin.md` (Kevins, Oscars och Angela Schrutes rader) och
`prompts/queue/angela.md` (Angela Schrutes klarmarkering och Oscars omtest på samma rad, och hennes D340-rad).
I `docs/DECISIONS.md` står två rader som båda heter D343 (Angela Schrutes och Deangelos, skrivna samma morgon på
var sin gren). Jag har behållit båda och inte numrerat om någon. Inget är borttaget.

## 5. Kända brister och risker

- **Inget är provat på telefon.** Särskilt att prova: systemets klistra in-knapp (den ska gå att trycka på när det
  finns text i urklipp, och inte fråga om lov), och Spela direkt från Kolla texten.
- Spelkortets tid kvar visas i den här landningen bara när texten upprepas en viss tid. Tid kvar för en text som
  läses en gång kommer med spelaren (nästa landning); kärnan för den ligger i `next` (D339).
- Hjälpraden säger "Tryck 2 gånger för nästa mening, 3 för förra." (Angela Schrutes D339). Den visas än så länge
  bara för texter med flera delar; i nästa landning visas den för alla texter med mer än en mening.
- Tobys test för anteckningar letar efter "3 stycken", "Stycken · 3" och raden "Läst på telefonen." och behöver
  ändras; jag har skrivit vilka id och ord som är nya i hans kö.

## 6. Kvar

- Kellys punkt 5 (en spelare för all uppläsning), spelkortets tid kvar, 10b, 10c och 10e är byggda på
  `fable/next-sag-start` (112e765a) och väntar på sitt första bygge (iOS build 50000112111) och sina bilder.
- Punkt 7 (en valuta) och 10d ("3 dagar i rad").
- Vyn för Dela till EarMind (D340), när Angela Schrutes kärna har landat i `next`.
- Kellys granskning av bilderna, och hennes svar på de tre frågorna i avsnitt 4.

## 7. Nästa steg

Få spelaren genom bygget, ta bilder av den och landa den i `next`.

## Till Deangelo

- **Två rader heter D343** i `docs/DECISIONS.md` (Angela Schrutes om telefonens röst och din om Chrome). Jag har
  inte ändrat någon av dem. Mitt beslut heter D344.
- **Startprompten i `docs/SESSIONSTART.md` säger Opus 5.5 Medium för mig.** Sessionen är inställd på en annan modell
  i dag (står i mitt svar i chatten, inte här). Byter Aron modell fortsätter jag från kön som vanligt.

