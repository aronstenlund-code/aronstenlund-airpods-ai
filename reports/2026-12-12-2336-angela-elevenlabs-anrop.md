# ElevenLabs: genomgång av appens anrop (röst och taligenkänning)

Angela Schrute (moln), 2026-12-12 23:36. Uppdrag: Deangelo (inom D313, samma genomgång som D323 men för ElevenLabs).
Beslut: D329 (mitt val).

## Kort

- **Ett fel rättat:** rösten för svarets första mening hämtades i förväg också när meningen aldrig spelas som den
  står (en dikt som läses rad för rad, en källrad, intervjuförberedelsen). Den var betald, spelades aldrig, och
  raderna gjordes sedan en gång till.
- **(1) Samma text två gånger:** provens, texternas och Säg-texternas ljud återanvänds. Svarens röst sparas inte
  (D48), så den görs om i de fall som står i §1.
- **(2) Scribe:** är bara igång medan ett lyssnarläge är på och stängs när läget stängs, pausas, avbryts eller när
  AirPods tas ur.
- **(3) Före Spela:** inget ljud beställs innan användaren själv trycker. Ett undantag: Dela (§3).
- **Tre saker kostar krediter utan att vara fel** och är inte ändrade (§4). De ändrar hur rösten beter sig, och jag
  kan inte prova på telefon. Fråga till Deangelo och Aron.
- **iOS build 49031341216 grön på grenen `angela/elevenlabs` (11748c66), hela sviten.** Inget är provat på telefon.
- Inga nya funktioner. 0 ElevenLabs, inga modellanrop: testerna använder låtsastjänster.

## 1. Görs samma text med samma röst två gånger?

| Ljud | Görs det om? |
|---|---|
| Prov, text att läsa upp, Säg i AirPods (filer från servern) | **Nej.** Filen heter som serverns hash av texten och rösten. Telefonen hämtar en fil en gång, och två prov med samma text delar fil. Efter en ändring görs bara de ändrade texterna (D144). |
| Samma filer efter att telefonen har rensat utrymme | Hämtas igen från servern, görs inte om. |
| Svar i lyssnarlägena | Varje mening görs en gång per svar. Inget sparas, varken i appen eller på servern (D48). |
| "Upprepa" inom 120 sekunder | **Nej**, svaret spelas ur minnet (A17). Efter 120 sekunder görs texten om. |
| Historik → läs upp igen | **Ja**, vid varje tryck. |
| Provlyssna en röst i Inställningar | **Ja**, vid varje tryck: 46 tecken på svenska, 64 på engelska. |
| Provlyssna en katalogröst i Säg | Nej. Det är ElevenLabs egen provfil som hämtas; inget ljud görs. |
| Appens egna fasta rader med vald ElevenLabs-röst (bekräftelser, tips, rader i Provläge) | **Ja**, varje gång de sägs. |
| Appens felmeddelanden | Läses alltid med telefonens röst, aldrig ElevenLabs. |
| Rösten när ElevenLabs inte svarar | Telefonens röst läser meningen; ElevenLabs frågas inte en gång till för den. Vid slut på kvot frågas den inte alls på 10 minuter (K124). |

Det som står om servern (hash, D144) är läst i appens kod och kommentarer. Serverns egen kod har jag inte granskat;
den är Kevins och Oscars.

## 2. Taligenkänningen (Scribe)

| Läge | Scribe |
|---|---|
| Inget lyssnarläge på | Stängd. Den öppnas bara av användarens tryck, och bara med appen i förgrunden. |
| Låst telefon eller appen i bakgrunden, utan läge | Kan inte öppnas. |
| Lyssnarläge på (också med låst telefon) | Öppen. Det är funktionen, och appen visar att den lyssnar. |
| Läget stängs | Stängs. |
| Användaren pausar | Stängs. |
| Samtal eller Siri avbryter | Stängs, och öppnas igen när avbrottet är över (D74). |
| AirPods tas ur | Stängs, och öppnas igen när de sätts i (D74). Undantag: har användaren valt att svaren ska fortsätta i telefonens högtalare (D86) fortsätter lyssnandet, synligt. |
| Fel i ljudet | Stängs. |

- **Vad som skickas:** bara tal. En röstdetektor på telefonen (på som standard) släpper inte igenom tystnad. Medan
  EarMind själv pratar skickas inget. Var åttonde tysta sekund skickas en kvarts sekund tystnad för att hålla linan
  öppen, ungefär 3 % av den tysta tiden (A11).
- **Två fall där allt ljud skickas:** tills röstdetektorn har laddats efter start, och om den är avstängd i
  inställningarna.
- **När Scribe faller** försöker appen igen efter 1, 2, 4 … högst 30 sekunder så länge läget är på. Försöken i sig
  kostar inga krediter; Scribe räknar sekunder av ljud.
- Att indikatorn för lyssnande syns på låst skärm har jag inte granskat här.

## 3. Startar något anrop innan användaren har tryckt Spela?

- **Spara ett prov eller en text:** inget ljud. Varje sparning säger `defer_audio`.
- **Spela och Starta prov:** här beställs ljudet, en gång. Ett andra tryck beställer inget.
- **Undantag, Dela:** ett prov som aldrig har startats får sitt ljud när användaren trycker Dela (D191), eftersom
  ett delat prov ska ha ljud. Det är användarens tryck, men inte Spela.
- **Lyssnarlägena:** rösten för svarets första mening hämtas i förväg, innan pausen är slut (D80). Det sker efter att
  användaren har slagit på läget.
- **Uppvärmningen** av `/tts` och `/drill` och röstlistorna gör inget ljud.

## 4. Kostar krediter utan att vara fel – inte ändrat

1. **Appens egna fasta rader läses med ElevenLabs-rösten varje gång.** Samma mening görs om vid varje tillfälle.
   Två sätt att slippa det: låta telefonens röst läsa dem, eller spara ljudet i minnet medan appen är igång.
2. **Provlyssningen i Inställningar görs om vid varje tryck.** Den kan sparas i minnet per röst.
3. **Medan en mening spelas hämtas rösten för alla meningar som väntar.** Avbryts svaret är de redan betalda. Det
   går att hämta bara nästa mening.

Hur mycket de tre kostar vet jag inte; appen mäter inte tecken per sort. **Fråga till Deangelo och Aron:** ska
någon av dem göras före släppet? Alla tre rör hur rösten låter eller hur snabbt den börjar, och de behöver provas
på telefon.

Redan känt och kvar enligt D326: ett svar som påbörjas i förväg och slängs kan ha en hämtad röst som aldrig spelas.

## 5. Rättningen (D329)

`AheadAnswer.firstSpokenSentence` ger första meningen bara när den spelas som den står. `ListeningModel.prefetchIfStable`
använder den och hämtar ingen röst för intervjuförberedelsen, som bara visas. Ändringen tar bara bort anrop.

## 6. Tester

Nya, i `LumenTests/ElevenLabsCallsTests.swift` (14 stycken):

- Rösten: `theVoiceIsFetchedAheadOnlyForASentenceThatIsSpokenAsItStands`, `aSentenceFetchedAheadIsAskedForOnce`,
  `nothingGoesToTheVoiceServiceWhenAnswersAreNotSpoken`, `withThePhonesVoiceChosenNothingGoesToTheVoiceService`,
  `theAppsOwnMessagesAreReadByThePhone`.
- Provens ljud: `soundThatIsOnThePhoneIsNeitherMadeNorFetchedAgain`,
  `anExamThatIsOnlySavedAsksForNoSoundHoweverOftenItIsOpened`.
- Scribe: `scribeOpensOnlyWhenListeningIsTurnedOn`, `scribeClosesWhenListeningIsTurnedOff`,
  `scribeClosesWhenTheUserPauses`, `scribeClosesWhenTheAirPodsAreTakenOut`, `scribeClosesWhenACallComes`,
  `scribeClosesWhenListeningFails`, `scribeNeverOpensFromTheBackground`.

Sedan tidigare finns bland annat `A107StartAudioTests` (spara gör inget ljud, Starta prov en gång), `A11Tests`
(inget nytt försök efter stopp) och `K124PhoneVoiceTests` (kvoten slut).

| Påstående | Status |
|---|---|
| Rättningen: ingen röst i förväg för en mening som inte spelas som den står | **verifierat i CI** för regeln (iOS build 49031341216); att `prefetchIfStable` använder den är **läst i koden** |
| Ljud på telefonen görs och hämtas inte igen; inget ljud före Spela | **verifierat i CI**, samma bygge, med låtsasserver |
| Scribe öppnas och stängs enligt tabellen i §2 | **verifierat i CI**, samma bygge, med låtsastjänst; D86-undantaget och återöppningen är **lästa i koden** |
| Vad som skickas till Scribe (bara tal, 3 %) | **läst i koden**, inte mätt |
| Raderna i §1 om Historik, provlyssning, fasta rader och "Upprepa" | **lästa i koden** |
| På en telefon med AirPods | **inte provat** |

## 7. Nästa steg

Deangelo och Aron: frågan i §4. Kevin och Oscar: serverns del av §1 (hash och D144) är inte granskad av mig.

## Concerns

Inga.

## Tillägg 2026-12-13 00:15: main-bygget

iOS build 49035264626 på main (e8cb9827) är grönt på första försöket: **verifierat i CI**. Frågan i §4 är besvarad av Deangelo i D330 (gör alla tre); arbetet pågår på grenen `angela/d330`.
