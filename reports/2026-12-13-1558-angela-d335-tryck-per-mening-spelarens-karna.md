# D335: tryck per mening i all uppläsning, kärnan till en gemensam spelare och Oscars två fynd

Angela Schrute (moln), 2026-12-13 15:58. Underlag: Kellys designgenomgång Ke111 (`docs/design/genomgang-1-1.md` §5 och
§11, med hennes svar om band 15:10) och Oscars granskning (`reports/qa/2026-12-13-1513-oscar-d335-uppläsning-next.md`).
Mina val står i D339. Allt ligger på `next`, inte på main (D334).

## Kort

- **Två tryck går till nästa mening och tre tryck till förra, i all uppläsning.** Det gäller AirPods, låsskärmens
  knappar och spelarens knappar. Förut stegade en text i Säg i AirPods per stycke (A172).
- **Band:** textklipp stegas per mening, också över klippgränsen. En inspelning eller en video stegas som ett helt klipp.
- **Kommandot "igen"** läser om meningen som just lästes. I en inspelning eller video spelas klippet från början.
- **Siris genvägar "Nästa klipp" och "Spela klippet igen" går fortfarande per klipp**, också i textklipp. Det är mitt
  val, eftersom de heter så. Kelly har sagt ja (15:27, inskrivet i hennes §11).
- **Låsskärmen säger textens namn och "EarMind · Mening 3 av 4".** Ordet stycke står inte där längre. Tidslinjen
  gäller hela texten. Ett band säger "Klipp 2 av 3" som förut.
- **Raden heter "Fortsätt där du slutade" överallt.**
- **Oscars fynd 1 är rättat:** platsen sparas med meningens ord och letas upp igen, så Fortsätt hamnar rätt också
  efter att texten har ändrats ovanför. Finns meningen inte kvar börjar texten från början.
- **Oscars fynd 2 är rättat:** filer som kommer sparas högst två gånger i sekunden, inte en gång per fil.
- **Kärnan till en gemensam spelare finns:** ungefärlig tid kvar av texten, och ett sätt för vyn att veta att en
  text läses upp, vilken sort den än är. Angela Fable bygger vyn.
- iOS build 49121229755 grön på grenen `angela/fortsatt-ratt` (8e6e7da7), hela sviten. Landat i `next`.
- **Inget är provat på telefon.** Raderna 9f, 9g och 9j i Arons lista är omskrivna, och 9w till 9å är nya (9q till 9v är Tobys, på hans gren).
- Inga nya modellanrop. 0 ElevenLabs och 0 modellanrop i testerna.

## 1. Trycken

| Tryck | Text (Säg i AirPods, Läs upp texten, fotade anteckningar) | Band: textklipp | Band: inspelning eller video |
|---|---|---|---|
| 1 | Paus och fortsätt | Samma | Samma |
| 2 | Nästa mening | Nästa mening; efter klippets sista mening nästa klipps första | Nästa klipp |
| 3 | Förra meningen | Förra meningen; före klippets första mening förra klippets sista | Klippets början |

- Efter sista meningen tar texten slut, som förut. Tre tryck vid slutet läser sista meningen igen.
- Ett tryck på ett stycke i listan börjar fortfarande vid det stycket, och "Upprepa stycket" finns kvar. Ett tryck
  som går ut ur stycket stänger av upprepningen.
- Stegen per stycke är borta ur spelaren (`ReadingPlayer.moveSection`). `reader.stepsBySection` finns kvar som ett
  fast nej, bara för att Tobys E2E-test läser den.

### Röstkommandon och Siri

| Sätt | Förut | Nu |
|---|---|---|
| Eget kommando "nästa" (A179) | Som två tryck: nästa klipp | Som två tryck: nästa mening i ett textklipp, nästa klipp efter en inspelning |
| Eget kommando "igen" (A179) | Klippet eller stycket från början | Meningen som just lästes. Sägs det i meningens första 3 sekunder är det meningen före. Inspelning och video: klippet från början |
| Siri "Nästa klipp" (A181) | Nästa klipp | **Nästa klipp, som förut** |
| Siri "Spela klippet igen" (A181) | Klippet från början | **Klippet från början, som förut** |

**Varför Siri är kvar per klipp:** genvägarna heter "Nästa klipp" och "Spela klippet igen", och Siri säger de orden.
Det vore fel om "Nästa klipp" gick en mening fram. Kelly har sagt ja till det, och till att "igen" i meningens
första 3 sekunder tar meningen före.

## 2. Låsskärmen

| | Förut, Säg-text | Förut, Läs upp texten | Nu, alla texter |
|---|---|---|---|
| Titel | Styckets rubrik eller första ord | Rubriken man är under | Textens namn |
| Rad under | EarMind · Stycke 2 av 6 | EarMind · namnet · mening 5 av 9 | EarMind · Mening 5 av 9 |
| Tid | Styckets egen | Ingen | Hela textens |
| Bild | Appens märke | Ingen | Appens märke |

- Hela textens tid är **ungefärlig** tills alla filer har öppnats. Filer som har spelats räknas med sin längd, resten
  efter antalet bokstäver i röstens egen takt. Tidslinjen kan därför flytta sig lite när en ny fil börjar.
- Ett band säger "Klipp 2 av 3", klippets namn och klippets egen tid, som förut.

## 3. Orden

| Ställe | Förut | Nu (sv / en) |
|---|---|---|
| Raden under Senaste | Fortsätt vid stycke 3 | Fortsätt där du slutade / Pick up where you left off |
| Hjälpraden första gången | Tryck 2 gånger för nästa stycke, 3 för förra. | Tryck 2 gånger för nästa mening, 3 för förra. / Press twice for the next sentence, three times for the previous one. |
| Låsskärmen | EarMind · Stycke 2 av 6 | EarMind · Mening 3 av 4 / EarMind · Sentence 3 of 4 |

Det som fortfarande säger stycke ligger i vyerna (kortets rad "Stycke 2 av 3", listans rubrik "Stycken · 6"). Det är
Kellys och Angela Fables.

## 4. Fortsätt efter att texten har ändrats (Oscars fynd 1)

| Vad som hände med texten efter pausen | Förut | Nu |
|---|---|---|
| En mening lades till ovanför platsen | Fortsatte en mening för tidigt | Samma mening som man stoppade i |
| En mening togs bort ovanför platsen | Fortsatte en mening för sent, kanske i ett annat stycke | Samma mening |
| Meningen själv skrevs om eller togs bort | Fortsatte vid det som råkade stå på samma nummer | Ingen rad "Fortsätt"; texten börjar från början |
| Samma mening står på flera ställen | – | Den som ligger närmast det sparade numret |
| En plats sparad av en äldre version (bara nummer) | – | Gäller som förut, efter numret |

- Platsen sparas i telefonens inställningar med meningens ord (`ReadingProgress.text`), för de 50 senaste texterna.
  Texten själv ligger redan på telefonen, så inget nytt lämnar den.
- Widgeten "Fortsätt öva" visar samma plats som appen går till.

## 5. En sparning per fil (Oscars fynd 2)

- Första filen som kommer sparas direkt. Det är den som ger den snabba starten.
- Filer som kommer inom en halv sekund efter en sparning sparas tillsammans när halvsekunden är slut, också medan
  nästa fil fortfarande hämtas.
- När alla filer i en omgång är hämtade sparas allt, som förut.
- En text med 150 filer ger alltså högst två sparningar i sekunden i stället för 150 i rad.

## 6. Kärnan till en gemensam spelare (Ke111 §5)

| Vad vyn behöver | I kärnan |
|---|---|
| Meningen som läses, "Mening 3 av 4" | `reader.sentenceIndex`, `reader.sentenceCount` (fanns) |
| "Klipp 2 av 3", "Varv 3" | `model.playingBandClip`, `session.readingLap` (fanns) |
| "0:21 kvar" för en text som läses en gång | **Ny:** `session.readingSecondsLeft` (ungefärlig; ingen siffra i Skriv i takt) |
| Fortsätt-raden "Mening 7 av 12 · Börja om" | **Ny:** `ResumePoint.sentenceCount` |
| Göm spelaren medan ljudet fortsätter | **Ny:** `model.isReadingAloud` gäller alla texter. Kärnan stoppar inget när spelaren göms |
| Läs om meningen | **Ny:** `session.readAgain()` |
| Stoppa | `model.end()` (fanns) |

**En sak vyn måste hålla:** spelaren får bara gömmas om Start visar vad som spelas. Spelkortet på Start visas i dag
bara för texter från Säg i AirPods. Ett prov från Läs upp texten ska alltså inte kunna gömmas förrän kortet visas
för det också. Annars spelar något utan att det syns. Jag har skrivit det till Angela Fable.

## 7. Tester

- Nya i `LumenTests/D335PlayerCoreTests.swift` (9): tid kvar utan ljud, med filen som spelas, med högre tempo, ingen
  siffra i Skriv i takt, tom text, sessionens värde, "igen" läser om meningen, ett helt klipp spelas om från början,
  och att ett prov som läses upp syns som uppläsning och fortsätter när spelaren göms.
- Nya i `LumenTests/D335ReadAloudTests.swift` (6): mening tillagd ovanför, mening borttagen ovanför, meningen borta,
  samma mening två gånger, filer sparas inte en och en, och en fil som kom inom halvsekunden sparas när den är slut.
- Ny i `A181BandIntentTests`: Siri går per klipp i textklipp. Ny i `A174BandTests`: trycken går per mening över
  klippgränsen. Ny i `A172Tests`: ett tryck ut ur ett upprepat stycke stänger av upprepningen.
- Ändrade med flit, eftersom de låste det gamla valet (steg per stycke, "Stycke 2 av 6", "Fortsätt vid stycke 3"):
  `A172Tests`, `A172RedTests`, `A174BandTests`, `A176AnyTimeTests`, `A179BandCommandTests`, `A171NotesTests`,
  `A105ReadingTests`, `D335ReadAloudTests`.

| Påstående | Status |
|---|---|
| Två och tre tryck stegar per mening i texter och textklipp; inspelning och video per klipp | **verifierat i CI** (iOS build 49121229755), låtsasspelare |
| "igen" läser om meningen; Siri går per klipp | **verifierat i CI**, samma bygge |
| Låsskärmens text och tid för en text | **verifierat i CI** (vad appen lämnar till iOS, inte hur iOS visar det) |
| Fortsätt hittar meningen efter en ändring i texten | **verifierat i CI**, samma bygge |
| Högst en sparning per halv sekund | **verifierat i CI** att filerna inte sparas en och en; hur mycket det avlastar telefonen är **inte mätt** |
| Tid kvar | **verifierat i CI** som uträkning; hur nära den ligger verkligheten är **inte mätt** |
| Trycken på riktiga AirPods, låsskärmens knappar, tidslinjen, Siri | **inte provat på telefon** |

## 8. Vad andra behöver göra

- **Toby:** `AppTests/E2E/Notes/NotesE2ETests.swift` rad 109–118 förväntar steg per stycke och går sönder mot
  `next`. `reader.stepsBySection` finns kvar men är alltid nej. Han är förvarnad.
- **Angela Fable:** vyn till spelaren, Fortsätt-knappen och spelkortet för prov. Hon har namnen.
- **Deangelo:** ja eller nej till välkomstraden om mikrofonen på main (grenen `angela/welcome-mikrofon`), och de tre
  besluten i `reports/2026-12-13-1508-angela-d335-upplasningen-i-orat.md` §7.

## 9. Risker

- **Vanan.** Den som har lärt sig att två tryck byter stycke eller klipp får nu nästa mening. I långa anteckningar tar
  det fler tryck att hoppa långt. Listan med stycken finns kvar för det, och Siri byter klipp.
- **"igen" i meningens första 3 sekunder** läser meningen före. Efter en kort mening kan det bli en annan mening än
  den man tänkte på. Gränsen är samma som för tre tryck i en musikspelare.
- **Tidslinjen på låsskärmen är ungefärlig** i början av en text.
- **Fortsätt försvinner om meningen man stoppade i skrivs om.** Då börjar texten från början. Det är med flit, men
  kan förvåna den som bara rättade ett stavfel i just den meningen.
- **Tobys E2E-test** för anteckningar är rött mot `next` tills han har ändrat det.

## Concerns

Inga.
