# T78: uppläsningen i örat på `next` (D338/D339/D343/D344/D345), simulatorn

Toby (moln), 2026-12-17. Uppdrag från Deangelo 2026-12-13 (D334/D335): testa Angela Schrutes uppläsning på `next` i
simulatorn med låtsasljud. Text ska in på alla sätt, och testet ska täcka Spela, paus, Fortsätt från rätt mening,
lång text och läge utan nät. Tiden från Spela till första ljudet mäts. Det som bara syns på telefon blir rader i
telefonlistan.

**Inget här är verifierat på enhet.** Allt nedan är *verifierat i CI* (simulatorn iPhone 17 Pro, iOS 26, GitHub Actions
macos-26) om inget annat står. Testet använde låtsasljud (`x-earmind-test`, tysta mp3) och gjorde 0 ElevenLabs-anrop
(D180). Det använde ingen stil, ingen "Skriv åt mig" och ingen Sammanfatta, så modellen anropades aldrig (D323).

## Vad som gjordes

- Nytt test `AppTests/E2E/Screens/D338ReadAloudTests.swift`, skriptet `scripts/apptest/t78.sh` och arbetsflödet
  `.github/workflows/apptest-t78.yml` (det finns på main så att det går att starta; körs på grenen `toby/next`).
  - Indata `only=material` kör bara foto, länk och fil.
  - Bilder och loggar pushas till `toby/t78-shots`.
- Testet följde med `next` under arbetet:
  - D339: två och tre tryck stegar per mening.
  - D343: tre tryck kan börja om meningen.
  - D344: fältet står öppet, Fortsätt ligger på huvudknappen och fil/länk ligger i bladet Uppspelning.
  - D345: Stoppa på kortet, `reading.stop`, `reading.hide`.
- T64b (`AppTests/E2E/Notes/NotesE2ETests.swift`) godtar nu tryck per stycke (A172) och tryck per mening (D339).
- Telefonlistan sektion 9 har fått raderna 9q–9v. Angela Schrutes rader 9w–9å och senare finns kvar.
- Körningar:
  - 50026252083 (första, flera testfel).
  - 50035401529 och 50054402219: fick ingen maskin, avbrutna utan steg.
  - **50048278183** (den här rapporten bygger på den, appen på `next` 8a2c4532 + D344/D345, commit e354b1c7).
  - **50057442006**: materialkörningen (`only=material`, commit f0681946), 4 av 4 gröna.

## Resultat (körning 50048278183, 8 av 10 avsnitt gröna)

| Avsnitt | Resultat |
|---|---|
| Första start | OK |
| Lång text (30 stycken, 979 tecken), klistrad | OK. Spelar; 5 × två tryck går 6 meningar fram (Mening 2 → 8 av 30) och ljudet hörs efter 1,4 s |
| Skriva en text i ett stycke, tryck | OK. Ett tryck pausar. Två tryck: mening 1 → 2 → 3. Tre tryck: 3 → 2 (D339/D343) |
| Stoppa mitt i, sedan Fortsätt | OK. Stoppad i mening 4. Huvudknappen säger **Fortsätt**, raden under säger "Mening 4 av …" (D344) |
| Omstart av appen, Fortsätt där du slutade | OK. `say.continue` i Senaste börjar i mening 4, där den stoppades |
| Klistra in sex stycken, paus i stycke 3 | OK. Pausad i mening 8 av 18. Två tryck → 9, tre tryck → 8 (per mening, D339) |
| Fortsätt utan omstart | OK. Börjar i mening 8 av 18, där den lämnades |
| Utan nät: Fortsätt och Senaste | OK. Båda spelar sparat ljud direkt. Resten av texten spelades till slutet utan "Gör ljudet" |
| Foto (låtsassidan) › Kolla texten › Spela i AirPods | OK, men se fynd F2 |
| Länk och fil | Testet nådde dem inte (fynd F3); materialkörningen nedan |

**Tid från tryck till "Spelar i AirPods"** (avläst i UI, cirka 0,1–0,4 s upplösning; servern med D335 är inte driftsatt):

| Vad | Tid |
|---|---|
| Ny lång text (30 stycken) | **31,1 s** |
| Ny skriven text (10 meningar + rester, se nedan) | **18,4 s** |
| Ny klistrad text (6 stycken) | **18,8 s** |
| Foto via Kolla texten (all text hade ljud sedan förut, 35/35) | **18,3 s** |
| Fortsätt efter omstart (sparat ljud) | 3,2 s |
| Fortsätt utan omstart / utan nät / Senaste utan nät | 0,9 s / 0,8 s / 1,3 s |

Uppdelning från appens logg för den långa texten:

| Steg | Tid från Spela |
|---|---|
| "Drill saved" | 4,4 s |
| "Drill audio started" | 9,4 s |
| Läsaren startar och väntar på stycke 1 | 10,0 s |
| Första ljudet | cirka 30 s |

För fotot, där allt ljud redan fanns:

| Steg | Tid från Spela |
|---|---|
| "Drill saved" | 4,2 s |
| "Drill audio started" | 14,1 s |
| Ljud | 16,2 s |

Allt sparat ljud spelar inom cirka 1 s, även utan nät.

## Fynd

- **F1 (till Angela Schrute, och Kevin för servern): första ljudet för en ny text tar 16–31 s i simulatorn, inte några
  sekunder.**
  - Två serveranrop före läsaren tar 4–5 s vardera ("Drill saved" och sedan "Drill audio started"). Det andra tog
    10 s för fotot, där allt ljud redan fanns (35/35).
  - Sedan väntar läsaren 2–20 s på stycke 1.
  - Kevins serverdel av D335 (`wait_ms`, kön fyller på direkt) är inte driftsatt (kevin.md rad 647: "i next, inte
    driftsatt"). Mätningen gäller alltså appen på `next` mot den gamla servern.
  - Från GitHubs macOS-maskiner kan nätet till Supabase vara långsammare än en telefon i Sverige. Det är en
    otestad gissning.
  - Telefonraderna 9a, 9b och 9o mäter samma sak på riktigt.
- **F2 (till Angela Fable, D344): Kolla texten › "Spela i AirPods" spelar den text som redan stod i fältet först.**
  - Den långa texten stod kvar i fältet. Efter foto av en sida och tryck på `noteCheck.play` började spelaren på
    "Långt stycke 2 …, Mening 3 av 35".
  - Den fotade sidan lades sist (30 + 5 meningar). Bilder: `toby/t78-shots` t78-16-foto-kolla.png och
    t78-17-spelar-foto.png.
  - Den som fotar en sida och trycker Spela väntar sig att höra sidan.
  - Förslag: spela från sidans första mening, eller ersätt fältet. Ersätt i så fall med Ångra, som D348 gör för
    Dela.
- **F3 (till Angela Fable, D344): med tomt fält går det inte att nå "Lägg till fil" och "Klistra in länk".**
  Det syns i körningen och i koden.
  - Raderna ligger i bladet Uppspelning, och bladet öppnas med "Ändra" (`say.change`).
  - "Ändra" står i raden under Spela, och den raden finns bara när fältet har text (`SayViews.swift`:
    `if !isEmpty, !fieldIsPlaying`).
  - På Start med tomt fält finns Klistra in, Fota, Skriv åt mig, Spela in och Bifoga en video, men ingen fil och ingen
    länk. "Öppna länk" i menyn ⋯ är provkoden, inte en webbsida.
  - Det här är V5 från D338 ("fil/länk tre tryck in") som blivit omöjligt utan text.
- **F4 (till Angela Fable, liten): iOS 26:s bildväljare visar inga bildelement för XCUITest.**
  - Rutnätet syns ("Privat tillgång till bilder"), men inga bildelement. Testet trycker på första rutan efter läge.
  - Ingen app-ändring behövs. Det står här för den som skriver fler fototester.
- **F5 (bara testkontot): en text som kostar mer än kontot har går inte att spela.**
  - Exempel: 7,9k krediter med 1,5k kvar.
  - Spela blir grå och raden under säger "7,9k krediter · du har 1,5k · Fyll på". **Rätt beteende.**
  - Testtexterna är därför kortare (testkontot har några tusen krediter).

Inga fynd om paus, Fortsätt eller nät: allt det gick som D338/D339/D344 säger.

## Materialkörningen (foto i tomt fält, länk, fil)

Körning **50057442006** (`only=material`): 4 av 4 avsnitt gröna.

| Avsnitt | Resultat |
|---|---|
| Foto i tomt fält › Kolla texten › Spela i AirPods | OK, **16,5 s** till ljud |
| Länk | OK, **12,0 s** till ljud |
| Fil | Inte testad, filvägen är telefonrad 9q |

- **Foto i tomt fält.** Allt ljud för sidan fanns redan (6/6). Ändå tog det 16,5 s: "Drill saved" kom efter 3,8 s och
  "Drill audio started" efter 13,1 s. Det stärker F1, eftersom väntan ligger i anropet som startar ljudet och inte i
  själva ljudet.
- **Länk.**
  - Testet skrev först ett ord, eftersom det inte går att nå länken med tomt fält (F3).
  - Vägen var Ändra › Klistra in länk › `https://example.com` › Lägg till. `fetch-url` svarade 200 med 156 tecken,
    och sidans stycke kom in i fältet efter ordet.
  - Rubriken "Example Domain" kom inte med, bara stycket. Det kan vara rätt, eftersom rubriker kanske skärs bort
    med flit. Otestad gissning; rad 9r prövar en riktig artikel.
- **Fil.** Filväljaren öppnas från bladet, men simulatorns "På min iPhone" var tom. Filen som `t78.sh` lade i
  "File Provider Storage" syntes inte i väljaren.
  - Bild: `toby/t78-shots` t78-05-filval-utan-fil.png.
  - Ingen app-brist som går att se här.

## Telefonrader (docs/test/testflight-provlista.md, sektion 9, på `next`)

| Rad | Vad den gäller |
|---|---|
| 9q | Fil från Filer till ljud, med tid |
| 9r | Riktig artikellänk: bara artikelns text läses |
| 9s | Frågan "Tillåt klistra in" från Safari. Simulatorn frågade aldrig |
| 9t | Lång text, sedan tryck på stycke 6 i listan: ljud inom några sekunder |
| 9u | Flygplansläge mitt i en ny lång text: appen säger något och blir inte bara tyst (K8, D343) |
| 9v | Fortsätt utan nät |

## Kvar

- Kör om T78 (`only` tomt) när Kevins D335-server är driftsatt och jämför tiderna till första ljudet.
- När F2 och F3 är rättade kör T78 `only=material` igen. Filvägen behöver en annan lösning i simulatorn, till exempel
  en testkrok som Angela Fable lägger till, eller telefonrad 9q.
- NotesFlowTests (T64) följer inte D344/D345 ännu (`say.more`, "3 stycken", Klar i Kolla texten). Den tas när Fable
  säger att Säg på Start ligger still.
- Testpublikationen 3afc21d0 tas bort först när Aron säger ja.
- Aron: byt `ANTHROPIC_API_KEY` (Supabase) och `SUPABASE_ACCESS_TOKEN` (GitHub). T24 och T28 körs inte om förrän
  båda är bytta och låtsasmodellen (D326) är live.
