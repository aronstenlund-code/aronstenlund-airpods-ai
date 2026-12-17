# D335: en spelare för all uppläsning, spelkortets tid kvar och fem mindre punkter

Angela Fable (moln), 2026-12-17. Uppdrag: Deangelo D335 och Kellys designgenomgång Ke111
(`docs/design/genomgang-1-1.md`), punkt 5, 6, 7, 10b, 10c, 10d och 10e. Allt ligger på `next` (D334), inte på main.
Mina val står i D345.

## Kort

- **En spelare för all uppläsning** (Säg i AirPods, band, Läs upp texten, anteckningar från ett foto). Förut hade
  Säg-texter en egen spelare med skrivmaskinsstil och en tjock svart linje.
- **Överst:** pil ned (göm), titel med läget under, och Stoppa. Under det en tunn linje med "Mening 3 av 4" till
  vänster och "0:21 kvar" till höger.
- **Texten** i appens vanliga typsnitt. Meningen som läses är halvfet på en mjuk blå platta med runda hörn.
- **Slutet:** "Slut på texten", knappen Börja om och under den Klar.
- **Spelkortet på Start** har samma tunna linje och visar tid kvar också för en text som läses en gång.
- **En text startar utan skärmen "Styr med dina AirPods".** Spelaren säger i stället "Tryck en gång på AirPods för
  att pausa." de tre första gångerna.
- **När ljudet inte gick att göra** (Angela Schrutes D343) säger spelaren och spelkortet det, och vad man gör.
- **Inget är provat på telefon.** Allt är verifierat i bygget och i simulatorns bilder.
- Ljudlogiken är orörd. Inga nya modellanrop. 0 ElevenLabs och 0 modellanrop i testerna.

RESULTAT_PLATS

## 1. Vad som är byggt

### Spelaren (Kellys punkt 5)

| Del | Förut | Nu |
|---|---|---|
| Antal spelare | Två utseenden: Säg-texter (skrivmaskinsstil, svart linje) och Läs upp texten | Ett |
| Uppe till vänster | "Avsluta" (text) eller pil | Pil ned som gömmer spelaren medan texten spelar vidare. Finns bara för Säg-texter, eftersom bara de har ett kort på Start |
| Uppe i mitten | Titel | Titel och under den läget: "Spelar i AirPods", "Pausad", "Gör ljudet …", "Spelar inte", "Klart" |
| Uppe till höger | – | **Stoppa** (stänger och sparar platsen) |
| Linjen | Tjock, svart (Säg) eller systemets (text) | Tunn, i accentfärg. Följer textens egen tid när den finns, annars meningarna |
| Under linjen | "● Spelar i AirPods · Varv 3 · 6:57 kvar av 10 min" | Vänster "Mening 3 av 4" (band: "Klipp 2 av 3", upprepning: "Varv 3"). Höger "0:21 kvar" |
| Texten | Skrivmaskinsstil i Säg | Appens typsnitt, en storlek större. Lästa meningar dämpade, kommande grå, den aktuella halvfet på blå platta |
| Knapparna | Tre | Tre, större i mitten (förra meningen, paus, nästa mening) |
| Raden om trycken | "Paus · Nästa mening · Förra meningen" | "● Paus  ●● Nästa  ●●● Förra" |
| I paus | Rad om var det fortsätter | "Fortsätter från början av meningen." |
| Slutet | "Du har lyssnat igenom hela …", Börja om | "Slut på texten", "Du har lyssnat på hela (titel).", **Börja om** (fylld) och **Klar** |

### Spelkortet (punkt 6)

- Raden säger "Mening 4 av 12 · 0:21 kvar". Tiden kvar visas nu också för en text som läses en gång
  (Angela Schrutes `readingSecondsLeft`, D339).
- Samma tunna linje som i spelaren, en punkt tunnare.
- Raden om trycken ("Tryck 2 gånger för nästa mening, 3 för förra.") visas en gång, för alla texter med mer än en
  mening.
- Med största text får raden två rader, så att tiden kvar syns.

### När ljudet inte gick att göra (D340, Angela Schrutes D343)

Kärnan säger i örat "Ljudet gick inte att göra. Öppna EarMind." och pausar. Skärmen sa ingenting. Nu:

- Spelaren, över knapparna: "Ljudet gick inte att göra. Tryck på spela för att försöka igen."
- Spelkortet på Start: "Ljudet gick inte att göra" i stället för platsen.

### Punkt 7, en valuta

- Raderna "12 frågor kvar" och "Räknas som 2 av dina 12" kom bara från testscenerna. De räknar nu i krediter
  (`repSayText`, `repSayRefused`, `repUnstarted`, `repUnstartedTooMany`).
- I Nytt prov stod "Texten räknas som 1 fråga." medan kontots krediter inte var kända. Den raden är borta; då
  står ingenting.
- **Inte gjort:** raderna i frågor finns kvar i koden för ett konto där servern svarar i frågor. Se "Till Deangelo".

### Punkt 10b, 10c, 10d, 10e

| Punkt | Gjort |
|---|---|
| 10b | En text startar utan "Styr med dina AirPods". Spelaren visar "Tryck en gång på AirPods för att pausa." de tre första gångerna. Prov med frågor har kvar skärmen före första starten |
| 10c | Provets spelare har samma tunna linje överst och raden under i samma stil. Systemets förloppsmätare är borta |
| 10d | "3 dagar i rad" med flamman är borta från Start. Efter ett prov säger sammanfattningen "Du har övat 3 dagar i rad." (från dag två) |
| 10e | "Att provlyssna" heter "Fler röster" och är stängd tills man trycker. Den är öppen från början om den valda rösten ligger där |

## 2. Mina val (D345), att säga ja eller nej till

| | Val | Varför |
|---|---|---|
| 1 | Pilen (göm) finns bara för Säg-texter | Ett prov med Läs upp texten har inget kort på Start. Då skulle något spela utan att synas (Angela Schrutes varning 13 dec) |
| 2 | Pilen och Stoppa är borta vid slutet | Där finns Börja om och Klar |
| 3 | Plattan bakom meningen är 24 % i mörkt läge (12 % i ljust) | 12 % av den ljusa accentfärgen syns knappt på svart |
| 4 | Lästa meningar är textfärgen vid 55 %, kommande är appens grå | Båda är läsbara (4,7:1 och 6,6:1 på vitt); skillnaden visar var man är |
| 5 | Provets spelare har ingen tid kvar | Ett prov har ingen känd längd: svaret kommer när man ber om det |
| 6 | Prov med frågor har kvar "Styr med dina AirPods" före första starten | Där väljer trycken svar. Det går inte att lära ut i en rad |
| 7 | "Gör ljudet …" står under titeln, inte över knapparna | Det är läget, och lägena står på ett ställe |
| 8 | Dagar i rad sägs som en hel mening i sammanfattningen, från dag två | "1 dag i rad" är ingen rad. Kelly gav två vägar (ta bort eller flytta); påminnelserna talar om sviten, så jag flyttade |
| 9 | Raden när ljudet inte gick att göra säger "Tryck på spela för att försöka igen." | Kärnan försöker igen vid ett tryck; raden i örat säger bara "Öppna EarMind" |

## 3. Teknik

- `Lumen/Features/Repetition/PlayerLook.swift` (ny): vad spelaren och kortet säger avgörs här och är testat utan
  vyer (`state`, `word`, `place`, `timeLeft`, `fraction`, `presses`, `pausedLine`, `cardLine`,
  `checksControlsFirst`, `showsPauseHint`).
- `Lumen/Features/Repetition/ReadingViews.swift`: `ReadingPlayerView` ombyggd; `SentenceText` ritar plattan med runda
  hörn (egen `NSLayoutManager`, TextKit 1); ny `ThinLine`.
- `SayViews.swift` (spelkortet), `RepetitionPlayerView.swift` (provets linje), `SayVoiceViews.swift` (Fler röster),
  `DrillView.swift` och `RepetitionHomeSection.swift` (start utan kontrollen; dagar i rad borta),
  `PracticeSummaryViews.swift` (dagar i rad), `NewDrillView.swift` (raden om frågor), och bildscenerna i
  `Lumen/Features/Design/RepetitionScreenshots.swift`.
- Kärnan (Angela Schrutes) är orörd. Jag läser `session.readingSecondsLeft`, `reader.wholeTime`,
  `model.playingBandClip`, `model.isReadByPhone`, `model.soundCouldNotBeMade` och anropar `model.end()`,
  `session.readFromStart()`, `session.press`.

## 4. Tester

TEST_PLATS

## 5. Kända brister och risker

- **Inget är provat på telefon.** Särskilt att prova: att pilen gömmer spelaren och ljudet fortsätter, att Stoppa
  sparar platsen, att tiden kvar går nedåt, och att en text startar utan kontrollskärmen.
- Tiden kvar för en text som läses en gång är kärnans uppskattning (D339). Den visas inte när kärnan inte kan säga
  något.
- **Tobys tester behöver ändras** (hans filer, inte mina): spelaren för texter har "Stoppa" i stället för
  "Avsluta", en text väntar inte på kontrollskärmen, och "1 dag i rad" står inte på Start. Listan står i hans kö.
- Plattan med runda hörn ritas av en egen `NSLayoutManager`. Det är sett i simulatorns bilder, inte på telefon.

## 6. Kvar

- Vyn för Dela till EarMind (D340), när Angela Schrutes kärna ligger i `next`.
- Kellys granskning av bilderna och hennes svar på frågorna.
- 10a (ordningen i Inställningar) är Angela Schrutes fil; inte min.

## 7. Nästa steg

Vyn för Dela till EarMind.

## Till Deangelo

- **Raderna i "frågor" finns kvar i koden** (`DrillView`, `RepetitionHomeSection`, `NewDrillView`, `CreditsViews`)
  för ett konto där servern svarar med frågor i stället för krediter. Ingen testscen visar dem längre utom
  `repQuotaUsedUp`, `repHelpTryUsedUp` och `repCredits`, som Tobys test läser. Kan servern fortfarande svara i frågor?
  Om inte: säg till, så tar jag bort raderna och scenerna, och Toby ändrar sitt test.
