# D335: en spelare för all uppläsning, spelkortets tid kvar, Kellys granskning av Start och fem mindre punkter

Angela Fable (moln), 2026-12-17. Uppdrag: Deangelo D335 och Kellys designgenomgång Ke111
(`docs/design/genomgang-1-1.md`), punkt 5, 6, 7, 10b, 10c, 10d och 10e, och hennes granskning av Start (§12, 17 dec).
Allt ligger på `next` (D334), inte på main.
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
- **När ljudet inte gick att göra** (Angela Schrutes D346, först skriven som D343) säger spelaren och spelkortet det, och vad man gör.
- **Kellys granskning av Start (§12) är rättad:** de tre sätten att lägga in text står på en rad, bladet Uppspelning
  har hel bakgrund, kapseln "Krediterna räcker inte" är borta, och spelkortet säger varvet.
- **Bandet har samma knapp, rad och blad som en text** (Kellys nej till mitt val 9). De åtta knapparna före Spela är
  borta från kortet.
- **Inget är provat på telefon.** Allt är verifierat i bygget och i simulatorns bilder.
- Ljudlogiken är orörd. Inga nya modellanrop. 0 ElevenLabs och 0 modellanrop i testerna.

## Resultat

| Kontroll | Resultat |
|---|---|
| iOS build 50006146976 (`fable/next-sag-band` f1ffa8b: allt i den här rapporten) | **Grön.** Enhetsbygge med varningar som fel, LumenTests, starttid, Release-stegen. Verifierat i CI |
| iOS build 50004436049 (dfd0e3b: spelaren, punkt 7, 10b–10e) | Grön. Verifierat i CI |
| iOS build 50005283224 (f52e868: Kellys §12 utan bandet) | Grön. Verifierat i CI |
| iOS build 50000556202 (`next` 9d1c371, förra landningen, med Angela Schrutes D346) | Grön. Verifierat i CI |
| Översättningarna (`tools/l10n/check.py`) | 0 fel |
| Bilder, iPhone 17 Pro, svenska, 16 scener (Fable screens 50004983798) | Sedda. Grenen `fable/screens-17-spelare-17pro` |
| Bilder, iPhone 17 Pro, svenska och engelska, 12 scener (Fable screens 50008069732) | Sedda. Grenen `fable/screens-17-band-17pro` |
| Bilder med största text, iPad och iPhone SE | **Inte klara när det här skrivs.** Körs en i taget (D217); grenarna skrivs i Kellys kö |
| Telefon och AirPods | **Inte provat.** Allt om hur det ser ut är sett i simulatorns bilder; allt om ljud är en otestad förmodan |

Efter bygget är bara dokument och Tobys nattrapport från main tillagda (ingen appkod).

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

### När ljudet inte gick att göra (D340, Angela Schrutes D346)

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

### Kellys granskning av Start (§12)

| Kellys punkt | Vad som är gjort |
|---|---|
| Svar 1: tre kapslar på en rad | Raden provar först vanlig storlek, sedan en tätare (10 pt i sidled, 6 pt mellan), sedan två rader. Skriv åt mig följer med i den täta raden |
| Svar 2: bladets bakgrund | Bladet Uppspelning har hel bakgrund, så Start syns inte igenom |
| Svar 3: När? vid största text | Från första tillgänglighetsstorleken är När? en rad med meny, som Hur länge? |
| R1: rösten i raden och i bladet | Den fanns redan när röstlistan är känd. Bilderna saknade den för att scenerna inte hade några röster. Nu har de Astrid, Elsa och Gustav |
| R2: kapseln "Krediterna räcker inte · Fyll på" | Borta från rubrikraden. Menyn (⋯) står alltid där; beskedet står kvar vid Spela |
| R3: varvet på spelkortet | "Mening 2 av 2 · Varv 3 · 7:00 kvar" när tiden är vald som antal gånger eller minuter |
| R4: bladet bakom tangentbordet | Det var ett fel i bildscenen, inte i appen. Rättat i 6a7a7a3 |
| R5: engelska bilder | Körningarna tas med svenska och engelska |
| Nej till 9: bandet | Knappen "Spela i AirPods" (eller "Spela om en timme", "Spela 19:00"), raden "Nu, en gång · Astrid · 240 krediter · Ändra" och bladet Uppspelning med När? och Hur länge?. Klipplistan och Lägg till fler står kvar |

Bandets rad säger rösten bara när bandets alla texter har samma röst. Varje klipp behåller rösten det gjordes med,
så bandets blad har ingen rad Röst. Eget ljud är "Gratis" i raden.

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
| 10 | Bandets rad säger rösten bara när alla texter i bandet har samma | Annars vore namnet fel för något klipp |
| 11 | Bandets blad har inte Röst, Hastighet och Mer | Rösten valdes när klippet gjordes, och eget ljud har ingen hastighet att välja |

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
- §12: `SayFieldViews.swift` (När? och Hur länge? är egna vyer, `SayWhenSection` och `SayHowLongRow`, som textens
  och bandets blad delar; nytt `SayBandPlaybackSheet`), `SayBandViews.swift` (kortets knapp och rad), `SayStart.swift`
  (`whenIsARow`, `bandVoice`), `SayViews.swift` (raden med de tre sätten), `RepetitionHomeSection.swift` (kapseln).
- Kärnan (Angela Schrutes) är orörd. Jag läser `session.readingSecondsLeft`, `reader.wholeTime`,
  `model.playingBandClip`, `model.isReadByPhone`, `model.soundCouldNotBeMade` och anropar `model.end()`,
  `session.readFromStart()`, `session.press`.

## 4. Tester

Nya och ändrade tester i `LumenTests/Ke111PlayerTests.swift` (21 tester i fem sviter) och
`Ke91RepetitionWordsTests.swift`. De körs i bygget ovan (gröna):

- `Ke111PlayerTests`: spelarens läge och ord, platsen ("Mening 3 av 4", "Klipp 2 av 3", "Varv 3"), tid kvar, linjens
  andel, trycken, raden vid paus, raden när ljudet inte gick att göra, slutets ord, kortets rad med och utan varv.
- `Ke111VoiceListTests`: Fler röster.
- `Ke111ControlsTests`: en text startar utan kontrollskärmen, ett prov med frågor har den kvar; raden om paus visas
  tre gånger.
- `Ke111StreakTests`: dagar i rad sägs från dag två.
- `Ke111StartReviewTests`: När? som rad vid största text; bandets röst sägs bara när alla texter har samma.

Inga riktiga anrop: 0 ElevenLabs och 0 modellanrop (D180, D323). Hela sviten körde i bygget före landningen.

## 5. Kända brister och risker

- **Inget är provat på telefon.** Särskilt att prova: att pilen gömmer spelaren och ljudet fortsätter, att Stoppa
  sparar platsen, att tiden kvar går nedåt, och att en text startar utan kontrollskärmen.
- Tiden kvar för en text som läses en gång är kärnans uppskattning (D339). Den visas inte när kärnan inte kan säga
  något.
- **Tobys tester behöver ändras** (hans filer, inte mina): spelaren för texter har "Stoppa" i stället för
  "Avsluta", en text väntar inte på kontrollskärmen, "1 dag i rad" står inte på Start, kapseln `say.short.bar` är
  borta, och bandets När? och Hur länge? (och "Om 2 minuter (test)") ligger i bladet bakom Ändra (`say.change`).
  Listan står i hans kö.
- Bandets blad har ingen egen bild. Det är samma delar som textens blad, som har bilder.
- `SayAnswersRow` och `SayStart.foldsAnswers` används inte längre av någon vy (bandet var sist). De står kvar tills
  Kelly har sett bandet; sedan tar jag bort dem.
- Plattan med runda hörn ritas av en egen `NSLayoutManager`. Det är sett i simulatorns bilder, inte på telefon.

## 6. Kvar

- Vyn för Dela till EarMind (D340), när Angela Schrutes kärna ligger i `next`.
- Kellys granskning av bilderna och hennes svar på frågorna.
- 10a (ordningen i Inställningar) är Angela Schrutes fil; inte min.

## 7. Nästa steg

1. Bilderna med största text, iPad och SE: titta på dem och skriv grenarna i Kellys kö.
2. Vyn för Dela till EarMind, när kärnan finns i `next`.

## Till Deangelo

- **Raderna i "frågor" finns kvar i koden** (`DrillView`, `RepetitionHomeSection`, `NewDrillView`, `CreditsViews`)
  för ett konto där servern svarar med frågor i stället för krediter. Ingen testscen visar dem längre utom
  `repQuotaUsedUp`, `repHelpTryUsedUp` och `repCredits`, som Tobys test läser. Kan servern fortfarande svara i frågor?
  Om inte: säg till, så tar jag bort raderna och scenerna, och Toby ändrar sitt test.
