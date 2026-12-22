# Angela Fable: Kellys 10f, iPad-bredden för 1.1-vyerna (D360)

**Gren:** `fable/next-ipad` från `next` (b38fd6c). **Landat i `next`:** ja, efter grön iOS build 51104077095 (eeef6d7).
**Effort:** medium. Ljudlogiken orörd. Appen är fortfarande bara för iPhone (`TARGETED_DEVICE_FAMILY: "1"`); om 1.1 ska
finnas för iPad är Deangelos och Arons beslut (`vandkort-ipad.md` §2.1). Bilderna är tagna på iPad-simulatorn, där appen
fyller hela fönstret.

## Vad som redan fanns (Ke110, D334–D335)
- `Shared/ReadableColumn.swift`: spalten på 672 punkter som växer med Dynamic Type, marginalen räknad ur bredden, och
  `mainButtonWidth()` för 440. Smalare än 712 punkter är allt som förut.
- Start (listan med Säg-fältet, bandet, Dela-raden, proven) låg redan i spalten (`RepetitionHomeSection` `.readableColumn()`).
- Uppläsningen: texten, toppen och botten i spalten (`ReadingViews`).

## Vad som är gjort nu
De fyllda knapparna i 1.1-vyerna var lika breda som spalten (672). Nu är de **högst 440 punkter** och centrerade, från
samma ställe (`mainButtonWidth()`), ingen skärm har egna siffror:
- Spela i AirPods (Säg), bandets Spela i AirPods, Lägg till i bandet (`SayViews`, `SayBandViews`)
- Starta prov / Fortsätt på provkortet (`RepetitionHomeSection`)
- Öva de N igen i sammanfattningen (`PracticeSummaryViews`)
- Börja om i uppläsningen (hade `maxWidth: 440` skrivet för hand; nu samma hjälp)

På iPhone är skärmen smalare än 440, så inget ändras där.

## Medvetet inte ändrat
- **Raden ovanför tangentbordet** (Spela/Klar) är systemets egen verktygsrad (`ToolbarItemGroup(placement: .keyboard)`).
  Den följer tangentbordets bredd, som systemet ritar den, på samma sätt som designen lämnar verktygsraden nederst
  (Nytt prov) som systemets. På iPad syns Spela där bara när Säg-kortets Spela är bakom tangentbordet. Vill Kelly ha
  raden i spalten är det en egen ändring (egen rad i stället för systemets). *(untested assumption: hur raden ser ut på
  iPad; inte fotad, bildflödet öppnar inte tangentbordet på iPad)*
- **Liggande:** bildflödet kan inte vrida skärmen. Regeln läser bara bredden, så liggande ger mer luft på sidorna. Bett
  Toby pröva liggande i sitt XCUITest (T76/T77).

## Tester och bilder
- iOS build 51104077095 (enhetsbygge och LumenTests): grön. *(verifierat i CI)*
- `fable/screens-ipad13` (iPad Air 13", stående, standardtext, ljust/mörkt, sv/en): `repHome`, `repSayText`,
  `repSayOnCard`, `repSayBand`, `repSayShared` (Dela), `repTextPlay`, `repSummary`, `repHomeSaid`. Spalten i mitten,
  knapparna 440 och centrerade, sammanfattningen som systemets formulärblad. *(verifierat i bild, simulator)*
- `fable/screens-ipad13-ax` (13", största text): `repHome`, `repSayText`, `repTextPlay`. Spalten växer med texten och
  fyller nästan skärmen; knapparna stannar på 440; tryckraden står i tre rader. *(verifierat i bild, simulator)*
- `fable/screens-ipad11` (iPad Air 11", samma scener, sv/en, ljust/mörkt; körning 51121849259, tredje försöket fick en runner): samma spalt och knappar. *(verifierat i bild, simulator)*

## Fynd
- I `repSayBand` är rubrikens "V" kapat i vänsterkanten, på 11", 13" **och iPhone 17 Pro** (fanns före 10f). Rättas
  separat på `fable/next-rubrik`: rubriken byter storlek utan animation. *(verifierat i bild; orsaken untested assumption)*

## Farhågor
- Inga.

## Nästa session
- Kelly granskar bilderna. Toby prövar liggande och delad skärm.
