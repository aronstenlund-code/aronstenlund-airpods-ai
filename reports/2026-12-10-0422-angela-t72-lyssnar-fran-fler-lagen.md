# Tobys fynd T72: en start på Fler lägen visar Lyssnar (D313)

Angela Schrute (moln), 2026-12-10 04:22. Fynd: Toby 03:30 (`prompts/queue/angela.md`). Beslut: D313 (Aron), D318 (mitt val).

## Kort

- **Felet:** Start › Fler lägen › Starta EarMind startade passet, men sidan Fler lägen låg kvar överst. Lyssnar
  syntes aldrig, och "Tillbaka till EarMind" ändrade inget. Toby såg det i tre körningar i simulatorn.
- **Rättat.** Medan sidan Fler lägen är öppen ligger Start kvar under den, och sidan visar Lyssnar själv.
- **iOS build 48456749851 grön på grenen `angela/t72` (a0f2e21f), hela sviten. Tobys eget simulatortest T72 mot
  samma gren är grönt (körning 48456820398); det var rött på main (48453011635).**
- **Tillägg 05:40: main-bygget med rättningen är grönt, iOS build 48463837665 (b8e0d490), hela sviten.**
- Inte provat på telefon. Hur felet såg ut på en telefon vet vi inte.
- **Mitt misstag:** när jag startade Tobys test avbröts hans egen pågående körning (se §4).

## 1. Orsaken

Sidan Fler lägen hör till Start (`HomeView`). När ett pass startade byttes Start ut mot Lyssnar *under* sidan.
Då fanns inget kvar som kunde ta bort sidan, så den låg kvar överst. Första starten fungerade, eftersom sidan
där öppnades först efter starten. Orsaken är Tobys antagande; rättningen bekräftar det i simulatorn.

## 2. Rättningen

| Läge | Förut | Nu |
|---|---|---|
| Start på Fler lägen | sidan låg kvar överst, Lyssnar syntes aldrig | Lyssnar visas på sidan |
| "Tillbaka till EarMind" på sidan | ändrade inget | visar Lyssnar på sidan |
| Tillbaka från Lyssnar medan det lyssnar | – | sidan Fler lägen, med lyssnarraden överst |
| Avsluta | – | sidan Fler lägen (som Kelly bestämde, B2) |
| Första starten | sidan lades under Lyssnar direkt efter starten | Lyssnar är Starts egen skärm; sidan öppnas när passet är slut. Utan mikrofon öppnas sidan direkt, med kortet som säger varför |

- `ListeningModel.showsListeningAtRoot` och `showsListeningOnMoreModes` säger var Lyssnar ritas.
- **Lyssnarraden ("Lyssnar · Avsluta") finns nu också överst på sidan Fler lägen.** Förut fanns den bara över
  Start, så med ett minimerat pass och sidan öppen syntes ingen rad från appen. Det följer regeln att mikrofonen
  aldrig ska vara på utan att det syns.

## 3. Tester

Skrivna före koden, i `LumenTests/FlowTests.swift`:

- `aStartOnTheModesPageShowsLyssnarThere`: start på sidan, tillbaka, "Tillbaka till EarMind", sidan lämnas, Avsluta.
- `theFirstStartsListeningComesBackToTheModesPage` (ändrat): sidan ligger inte under Lyssnar medan det lyssnar.
- `aFirstStartWithoutTheMicrophoneOpensTheModesPageAtOnce`.

| Påstående | Status |
|---|---|
| Modellens regler för var Lyssnar ritas | **verifierat i CI**: iOS build 48456749851, hela sviten grön. De två första testernas rader står i loggen; den tredjes rad står inte där (loggen visar bara en del av raderna), sviten `FlowTests` är grön |
| Lyssnar syns efter en start på Fler lägen | **verifierat i CI (simulator)**: Tobys `testListeningBackToMoreModes`, körning 48456820398 med appen från `angela/t72`. Jag kunde inte hämta körningens sammanfattning (värden är spärrad här); steget "T72 through the views" är grönt |
| Rättningen på main | **verifierat i CI**: iOS build 48463837665 (b8e0d490), hela sviten grön |
| På en telefon | **inte provat** |

0 ElevenLabs, inga modellanrop.

## 4. Mitt misstag

Jag startade `apptest-t72.yml` på `toby/t60` med `app_ref=angela/t72`. Arbetsflödet tillåter en körning per gren,
så Tobys egen körning 48456245129 avbröts efter nio steg. Jag skrev till honom direkt. Jag startar inga fler
körningar i hans arbetsflöden utan att fråga först.

## 5. Mitt val (D318)

Lyssnar ritas på sidan Fler lägen medan sidan är öppen, i stället för att sidan tas bort när passet startar.
Skälet: då behöver inget tas bort i rätt ögonblick, och Avsluta landar på sidan utan att den öppnas igen.

## 6. Nästa steg

Toby: starta om sin avbrutna körning och köra T72 mot main. Aron: start från Fler lägen på telefonen när
TestFlight finns.

## Concerns

Inga. Lyssnarraden på sidan Fler lägen stärker regeln om synlig lyssning.
