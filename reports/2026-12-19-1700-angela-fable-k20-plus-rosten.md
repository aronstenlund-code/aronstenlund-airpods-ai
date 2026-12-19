# Angela Fable: Kellys §20 efter D357 (plus, rösten, menyn öppen)

**Gren:** `fable/next-d357-plus` från `next`. **Landat i `next`:** ja, efter grön iOS build 50508895615. **Effort:** låg.

## Vad som är gjort
1. **Symbolen i rutan "Fler sätt" är `plus`** (var `ellipsis`, som liknade menyknappen ⋯). `SayFieldViews.swift`.
2. **Rösten står alltid i raden under Spela.** Det var inte avsiktligt: raden tog rösten bara när röstlistan var hämtad,
   och scenen `repSayText` hade ingen lista. Nu tar raden serverns egen röst (`sayDefaultVoice`) när listan inte är här
   än, och scenen har Astrid. Bara krediterna väntar på kvoten. `SayViews.lineVoice`, `RepetitionScreenshots`.
   Om varken listan eller serverns röst är känd (helt utan nät från start) står ingen röst; det finns inget namn att säga.
   *(untested assumption: när serverns röst blir känd i appen; koden är läst)*
3. **Menyn öppen i bild:** bildflödet (`fable-screens.yml`) startar bara en scen och tar en skärmbild; det kan inte trycka,
   och en systemmeny kan inte öppnas från koden. Jag har bett Toby ta bilden i sitt UI-test (rad i hans kö).

## Tester och bilder
- iOS build 50508895615: grön. *(verifierat i CI)*
- `fable/screens-k20-17pro` (17 Pro, ljust/mörkt, sv/en): `repHome` med plus i rutan, `repSayText` med
  "Nu, en gång · Astrid · Ändra". *(verifierat i bild, simulator)*

## Farhågor
- Inga.

## Nästa session
- Kelly granskar; Toby tar bilden på menyn.
