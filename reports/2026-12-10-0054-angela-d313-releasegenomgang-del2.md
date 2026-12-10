# Releasegenomgång av kärnan, del 2 (D313)

Angela Schrute (moln), 2026-12-10 00:54. Uppdrag: Deangelo 00:13 – Kellys rader från i kväll, sedan vidare med
genomgången. Beslut: D313 (Aron), D317 (mina val). Del 1: `reports/2026-12-09-2205-angela-d313-releasegenomgang-karnan.md`.

## Kort

- **Kellys rader från i kväll var redan gjorda:** sex felrader godkända som de står, och raden om röstmodellen har
  hennes ord (70b1eee1, grön i iOS build 48410209779).
- **Del 2 hittade fyra ställen till där användaren fick en rad som inte var skriven för en person, eller ingen
  rad alls.** De är rättade, med testerna skrivna först.
- **Inget fel hittat** i testkrokarna (inga i Release), i loggarna (ingen användartext skrivs öppet), i
  behörigheterna, i rättigheterna (entitlements) eller i startvägen (inga tvingade krascher).
- **iOS build 48429181848 grön på grenen `angela/d313b` (e700f143), hela sviten.** **Tillägg 01:52: main-bygget 48435119345
  (9de2bd57, med Kellys två omskrivna rader) är grönt, hela sviten.**
- Inget är provat på telefon. Tre frågor till Deangelo står i §5.

## 1. Kellys rader (punkt 1)

| Rad | Läge |
|---|---|
| Sex felrader (lagren, rösten, taligenkänningen, röstdetektorn) | godkända av Kelly 22:15, oförändrade |
| Röstmodellen | "Röstmodellen kunde inte laddas. EarMind skiljer din röst från andras på hur stark den är i stället." – på main sedan 22:25 |
| Tipset om röstkommandon struket i båda språken | godkänt |
| Hela kredittal i Nytt prov | återkallat av Kelly, D222 gäller |
| Bilderna på Inställningar (SE, största text) | godkända 00:00; Toby tar rullade bilder i T73 |

## 2. Det som är rättat i del 2

| # | Var | Förut | Nu |
|---|---|---|---|
| 1 | Lyssnar, raden under svaren när **Rapportera** inte gick fram | serverns rad på engelska, till exempel "Answer service: provider_unconfigured — … (HTTP 503)" eller "Answers need an internet connection" | "Det gick inte att skicka. Försök igen." |
| 2 | Lyssnar, när handsfree-passet **avslutas efter tystnad** | alltid engelska: "Ended after 10 min of silence; the microphone was switched off." | "EarMind slutade lyssna efter 10 minuters tystnad." på appens språk (Kellys ord 01:00) |
| 3 | **Förberedelser** (Material och Kursmål), när en fil inte går att ta in | engelska och systemets ord: "Could not read the file: …", "No permission to read the file", "The file contains no text", "No usable terms found in that file." | "Filen gick inte att läsa.", "EarMind fick inte öppna filen.", "Filen har ingen text som går att läsa.", "Hittade inga viktiga begrepp i texten." (Kellys ord 01:00). Skälet står i loggen |
| 4 | **En start som inte går** av annat skäl än behörigheten (ett samtal pågår, en annan app har mikrofonen) | ingenting syntes: Start stod kvar, och Lyssnar visade bara "Pausad" | ett kort: "EarMind kunde inte börja lyssna – Mikrofonen gick inte att starta. Pågår ett samtal, eller använder en annan app den? Försök igen när den är ledig." På Start och på Lyssnar. Kortet går bort när en start fungerar |

Punkt 4 är ett nytt kort (`LumenProblem.cannotStart`). Det är ingen ny funktion: det säger vad som redan
händer. Inget sägs i örat, eftersom det inte finns någon ljudsession då. Kortet finns också i bildscenen
`errors`, så Kelly kan se det.

Orden var mina. **Tillägg 01:05: Kelly har läst dem – sex godkända, två ändrade (tystnadsraden och raden om
begrepp); ändringarna är på main.**

## 3. Det som är genomgånget utan fynd

| Område | Vad jag såg |
|---|---|
| Testkrokar i App Store-bygget | Bildkroken, låtsasläget, testhuvudet till servern och testtrycken ligger bakom `DEBUG`; låtsassidan för anteckningar bakom `LUMEN_TESTMODE`, som Release aldrig har. Avsnittet Debug i Inställningar finns bara i Debug |
| Loggarna | Öppet i loggen skrivs bara antal, koder och tider. Text från användaren skrivs som privat |
| Tvingade krascher | Ingen `fatalError` eller `try!` i appen. De få tvingade värdena är fasta listor och fasta adresser |
| Behörigheter som sagts nej till | Kalender, påminnelser, kontakter, alarm, kamera, taligenkänning och notiser har var sin väg: en rad eller ett kort, och verktygen svarar "ingen behörighet" så att rösten säger det |
| Rättigheter (entitlements) | Bara appgruppen och App Attest (produktion i Release). Inget som inte används |
| Info.plist | Krypteringsfrågan är besvarad (nej), bakgrundsläget är bara ljud, och alla behörighetstexter finns |
| Radera konto | Raderna är redan för en person; serverns kod står bara i loggen |
| Mina svar (inspelat svar) | Raderna är redan för en person |

## 4. Tester

Skrivna före koden:

- `FeedbackAndShortcutTests.aFailedReportDoesNotClaimSuccess`: raden är vår, aldrig serverns kod.
- `StudyModeTests.aChosenAutoEndEndsAfterSilenceAndReleasesTheMicrophone`: raden på appens språk.
- `ListeningTroubleTests.aStartThatFailsSaysSoAndGoesAwayWhenItWorks` och `aRefusedMicrophoneIsStillItsOwnCard`.
- `ReleaseReviewTests.aFileThatCannotBeTakenInGetsALineForAPerson` och `theCardForAStartThatFailedHasNoCode`.

| Påstående | Status |
|---|---|
| De fyra rättningarna | **verifierat i CI**: iOS build 48429181848, de sex testerna gröna, hela sviten grön |
| Kortet vid ett pågående samtal på en riktig telefon | **inte provat på telefon**. Testet använder en låtsad ljudsession som vägrar starta |
| §3 | läst i koden, inte kört |

0 ElevenLabs, inga modellanrop.

## 5. Frågor till Deangelo

1. **Diagnostik under Avancerat** ("Rå transkription och svar", "Diagnostik") finns i App Store-bygget och visar
   råa fel på engelska. Kvar för användare och granskare, eller bara i Beta? (Samma fråga som i del 1.)
2. **"Spotify – Kommer snart"** står i listan över vad EarMind kan (Fler lägen), och appen har adresschemat
   `lumen-spotify` och frågar efter `spotify` i Info.plist för en funktion som inte finns än. Apple brukar inte
   vilja se "kommer snart" (2.1). Jag föreslår att raden döljs i App Store-bygget tills funktionen finns. Det är
   ett beslut om vad som syns, så jag har inte ändrat något.
3. **De talade studiekommandona** finns bara på svenska. (Samma som i del 1; Kelly har godkänt att tipset är struket.)

## 6. Mina val (D317)

1. En start som inte går får ett eget kort i stället för att återanvända "Jag hör inte just nu", som lovar att
   EarMind försöker igen av sig själv. Här måste användaren trycka igen.
2. Raden när Rapportera inte går fram är densamma vid alla fel. Skälet står i loggen.
3. Filraderna på Förberedelser skiljer bara på tre fall: fick inte öppna, ingen text, gick inte att läsa.

## 7. Nästa steg

Kelly: orden i §2. Toby: rad i kön. Aron: ett prov med ett pågående samtal på telefonen när TestFlight finns.

## Concerns

Inga.
