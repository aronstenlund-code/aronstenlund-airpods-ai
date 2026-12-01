# Ke95 (Kellys fyra rader) och Starts lägesrad

Angela Schrute (moln), 2026-11-28. Uppdrag: Deangelo 2026-11-27 05:52 ("Kellys fyra rader till dig från Ke95 … Därefter: Start-skärmen – en tydlig huvudknapp för det man gör oftast (lyssna), resten mindre, och en rad som säger läget") och 2026-11-28 18:04 ("Gör klart Start-skärmen om den inte ligger på main"). Koden skrevs 2026-11-27 på Opus 5.5 och lades på main 2026-11-30.

## Kort

> **Tillägg 2026-12-01:** Start-kortet och lägesraden är borttagna ur koden efter Deangelos svar (D285 punkt 4: de går emot D142, D276 och D280). Ke95 gäller som det står.

- **Ke95 är gjort, alla fyra raderna.** Bilder på `fable/screens-ke95-start` (svenska och engelska, ljust och mörkt). Historiken har alltid frågan som rubrik, svaret i historiken visar frågan, AirPods-kortet har ingen egen knapp, och raderna under brickan är kortare.
- **Starts lägesrad finns**: "AirPods anslutna · 1 200 kr · Telefonens modell redo". Den följer AirPods direkt när de sätts i eller tas ur.
- **Huvudknappen för lyssna ligger INTE på Start.** Kortet (`StartListeningCard`) är byggt och har en bildscen, men jag har inte satt in det. Skälet står under "Fråga till Deangelo och Aron".
- Inget är provat på telefon. 0 ElevenLabs, inga modellanrop.

## Ke95

1. **Historiklistan:** frågan är alltid rubrik (svart) och svaret en grå rad under, också i sökresultatet. Ett svar utan sparad fråga (D56: frågor utan "Lumen" sparas utan frågetext) börjar med "Svar" / "Answer" i grått. (`HistoryEntry.rowLines`)
2. **Svaret i historiken:** datumet litet överst, frågan som rubrik, svaret under.
3. **AirPods-kortet:** knappen "Lyssna vidare" är borta; fotens **Lyssna igen** gör samma sak. Texten är Kellys: "Sätt i dem igen, eller tryck Lyssna igen för att lyssna vidare i högtalaren."
4. **Raderna under brickan:** "Inga AirPods – svaren spelas i högtalaren." och "Inget nät – telefonens egen modell svarar."

## Starts lägesrad och kort

- `Lumen/Core/Session/StartStatus.swift`: tre delar, bara de som gäller visas.
  - AirPods: "AirPods anslutna", annars "Inga AirPods – svaren hörs i högtalaren". Läses från ljudvägen som den är nu (`AudioSessionManaging.currentOutputs`) och uppdateras vid varje byte (`SessionController.onRouteChanged`).
  - Krediter: samma tal som Starts kapsel; utelämnas tills det är känt.
  - "Telefonens modell redo": bara när telefonens egen modell kan svara på det språk som talas (A159).
- `Lumen/Features/Listening/Parts/StartListeningCard.swift`: en stor knapp "Starta EarMind" (eller "Tillbaka till EarMind" under ett pass) med lägesraden under. Vyn har inget eget tillstånd. Identiteter för Toby: `start.listen`, `start.status`.
- Bildscen: `-LumenScreenshot startCard`.

## Fråga till Deangelo och Aron

Uppdraget 05:52 säger "en tydlig huvudknapp för det man gör oftast (lyssna)". Två beslut säger något annat om Start:

- **D142:** Start är provlistan; lyssnandet ligger under Fler lägen.
- **D276 (2026-11-28):** fokus är att höra sina anteckningar i AirPods; "Fler lägen pausas".

En stor lyssna-knapp överst på Start gör lyssnandet till appens huvudsak igen, tvärt emot D276. Start är dessutom Angela Fables vy (`RepetitionHomeSection`). Därför har jag byggt kortet färdigt men inte satt in det.

- **Om ni vill ha knappen på Start:** säg till, så sätter Angela Fable in `StartListeningCard(model:onStart:)` överst. Det är en rad i hennes vy.
- **Om D276 gäller som det står:** lägesraden kan i stället stå under Säg i AirPods-kortet ("AirPods anslutna" är lika nyttigt där). Kortet med knappen ligger då kvar oanvänt och kan tas bort.

## Testresultat

- **iOS build 46167600869 grön** på `angela/ke95-main` (b37b951a): enhetsbygge med varningar som fel, hela sviten, Release-arkivet och Release-kontrollen. Samma kod är också grön tillsammans med A171 och A172 i **46174638704** (`angela/a172`, det som lades på main). *Verified in CI.*
- Grenbyggena före sammanslagningen: 45944085559 (Ke95) och 45944089352 (startraden), båda gröna.
- Bilder: körning 46167600885, grenen `fable/screens-ke95-start`. Jag har tittat på history, historyDetail, airPodsLostPaused, listeningNoAirPods och startCard på svenska och engelska; de ser ut som beskrivet.
- Main-bygget skrivs in i STATUS.


- `LumenTests/Ke95Tests.swift`: rubrik och grå rad med och utan fråga, och AirPods-kortet utan knapp.
- `LumenTests/StartStatusTests.swift` (4 tester): raden med alla delar och med bara AirPods; AirPods läses från ljudvägen; ett byte av ljudväg syns direkt; telefonens modell sägs bara när den är redo.
- `LumenTests/ListeningTroubleTests.swift`: uppdaterat för de kortare raderna och kortet utan knapp.
- **Röd först:** körning 45942196349 (bara Ke95-testerna, mot main) föll som väntat på rubrikerna. Start-testerna använder nytt API och kan inte köras röda.

## Kända begränsningar

- "AirPods anslutna" sägs för alla hörlurar som ljudet går till (Bluetooth eller sladd), inte bara AirPods. iOS säger inte säkert vilket märke det är.
- Tobys tester som letar efter knappen "Lyssna vidare" på AirPods-kortet behöver byta till fotens Lyssna igen. Rad till Toby.

## Nästa steg

- Deangelo/Aron: svara på frågan om knappen på Start.
- Kelly: titta på bilderna (`fable/screens-ke95-start`).
