# A182 – Tyst väntan högst en timme (D298)

Angela Schrute (moln), 2026-12-02 09:21. Uppdrag: Deangelo 08:50, A182 i `prompts/queue/angela.md`. Beslut: D298
(Deangelo), D301 (mina val inom det).

## Kort

- **Högst 60 minuter bort:** som förut. Appen väntar med tyst ljud, låsskärmen räknar ned och bandet börjar av sig
  självt. Det gäller Om en timme och ett valt klockslag inom en timme.
- **Längre bort än 60 minuter:** ingen tystnad i bakgrunden. En påminnelse sätts **vid tiden**, och ett tryck på
  den spelar bandet, så länge som man valde. Är appen öppen vid tiden börjar bandet av sig självt.
- **Avbryt** tar bort påminnelsen. Inget börjar.
- Inte provat på telefon. Det som behöver Arons telefon står i §5.

**iOS build 46834767276 grön på grenen `angela/a182` (main + A182), hela sviten, första körningen – verifierat i CI.** Kellys ord (Ke107) för raden och för aviseringar kom efter det bygget och ligger på `angela/a183`; de följer med A183 till main. **Main-byggena är gröna:** 46840508679 (A182) och 46845287692 (med Kellys ord och Oscars två tester: exakt en timme, och från påminnelse till en tid inom timmen).

## 1. Vad som är byggt

- `SayLater` har ett märke `byReminder` (sparas med planen) och regeln `SayLater.startsByReminder(at:now:)`:
  mer än 60 minuter bort, med en sekunds marginal så att "Om en timme" alltid är den tysta väntan.
- `SayBandModel.playLater(at:_:clock:)`:
  - inom timmen: som förut (väntan i spelaren, påminnelsen 30 s efter tiden som väg tillbaka);
  - längre bort: påminnelsen sätts vid tiden, planen sparas med märket, ingen väntan startas. En tyst väntan som
    redan pågick för en annan tid avslutas.
- Textens ljud görs fortfarande direkt när man trycker Spela, så att trycket på påminnelsen spelar utan väntan.
- `SayBandModel.startsByReminder(_ when:)` för vyn före Spela.
- En plan som kommer med påminnelse startar aldrig en tyst väntan senare, inte heller när appen öppnas den sista
  timmen. En plan som sparades före den här ändringen (utan märke) väntar tyst bara sin sista timme.

## 2. Mina val (D301)

1. **Utan aviseringar nekas en tid längre bort än en timme**, med raden "Slå på aviseringar för EarMind, annars
   kommer ingen påminnelse." (Kellys ord). Påminnelsen är enda vägen dit, och utan den skulle
   starten aldrig komma. Inom timmen behövs ingen avisering, som förut.
2. **Det som ska börja med påminnelse börjar med påminnelse**, också om appen öppnas en halvtimme före. Skäl: en
   regel som är lätt att säga ("mer än en timme bort: du får en påminnelse") och ingen tystnad som startar för att
   man råkade öppna appen.
3. **Raden om batteri** sägs bara vid "Tills jag stoppar". Förut sades den också vid en väntan över tre timmar; en
   sådan väntan drar inte batteri längre.
4. **Orden:** Kellys Ke107-ord gäller för raden före Spela och för aviseringar (de läggs in med A183); resten är
   mina förslag:
   - före Spela (Kelly): "Du får en påminnelse 23:30. Tryck på den, så börjar det i dina AirPods." / "… i morgon 07:00 …";
   - medan den väntar: "Påminnelse 23:30" / "Påminnelse i morgon 07:00" (`SayBandText.waits(_:now:)`);
   - påminnelsen själv är den som fanns: "Dags att lyssna" / "Tryck här, så börjar det i dina AirPods."

## 3. Till Angela Fable (vyn)

- Raden före Spela kommer redan rätt: vyn läser `SayBandText.laterLine(when, now:)`, som nu säger påminnelsen.
- Kortet medan något väntas: byt `SayBandText.starts(at:now:clock:)` mot `SayBandText.waits(later, now:)`, så står
  det "Påminnelse i morgon 07:00" i stället för "Startar i morgon 07:00". `later.startsByReminder` säger vilket.
- `SayBandViews.swift` rad 260 visar batteriraden när väntan är över tre timmar. Den delen är inte sann längre.
- `band.problem` bär raden om aviseringar när starten nekas.
- Två förväntningar i `A177AnyTimeViewsTests` följer D298 (batteriraden vid i morgon 07:00). Jag har ändrat dem.

## 4. Tester

`LumenTests/A182ReminderStartTests.swift`, 10 tester, skrivna före koden:

- 59 minuter och Om en timme = tyst väntan;
- 61 minuter = påminnelse vid tiden, ingen väntan, ljudet görs direkt, trycket spelar med vald längd;
- i morgon 07:00 = påminnelse; appen öppnad på natten och en halvtimme före startar ingen tystnad; öppen app vid
  tiden börjar själv;
- ett tryck långt efter tiden spelar ändå;
- Avbryt tar bort påminnelsen och inget börjar;
- utan aviseringar nekas en tid längre bort, inom timmen fungerar det;
- en ny tid längre bort avslutar en tyst väntan som pågick;
- en plan från förr väntar tyst bara sin sista timme;
- orden;
- hela vägen med riktiga spelaren: inget öppnas och inget låter förrän trycket.

Tre äldre tester i `A176AnyTimeTests` följer D298.

| Påstående | Status |
|---|---|
| Regeln 59/61 minuter, i morgon 07:00, avbryt | **verifierat i CI** (iOS build 46834767276, `A182ReminderStartTests` 10 av 10) |
| Påminnelsen kommer vid tiden på en låst telefon, och trycket spelar bandet | **oprövat antagande** (kräver telefon) |
| Ingen tystnad spelas i bakgrunden för en tid längre bort | verifierat i CI att spelaren inte startas; batteri och bakgrund på telefon **oprövat** |

0 ElevenLabs, inga modellanrop.

## 5. Provlista för Arons telefon

1. Lägg en inspelning i bandet. Välj tid: 5 minuter fram. Tryck Spela, lås telefonen. Väntat: nedräkning på
   låsskärmen, bandet börjar själv (som förut).
2. Välj tid: 1 timme och 5 minuter fram. Tryck Spela. Väntat: raden säger att du får en påminnelse; ingen spelare
   på låsskärmen; ingen orange eller grön prick.
3. Lås telefonen och vänta till tiden. Väntat: en avisering "Dags att lyssna". Tryck på den: bandet börjar.
4. Gör om 2, och tryck Avbryt. Väntat: ingen avisering kommer.
5. Stäng av aviseringar för EarMind i Inställningar och gör om 2. Väntat: raden om aviseringar, inget sätts.

## 6. Kända begränsningar

- Med påminnelse börjar ljudet först när man trycker. Det är beslutets pris (D298).
- Påminnelsen har telefonens vanliga ljud och bryter inte igenom Fokus eller tyst läge.
- En plan från en äldre version av appen (utan märke) har sin påminnelse 30 s efter tiden, inte vid tiden.

## 7. Nästa steg

- Kelly: orden (Ke107) och granskningsanteckningen punkt 11.
- Angela Fable: de tre sakerna i §3.
- Toby: rad i kön.

## Concerns

Inga. Ändringen minskar ljud i bakgrunden.
