# Tobys T82: "Lägg till" bakom tangentbordet (Angela Fable, moln)

Gren `fable/next-t82` från `next`. Underlag: Tobys rad i `prompts/queue/angela-fable.md` (23 dec 00:15, tillägg 01:15) och `reports/apptest/2026-12-23-0015-toby-moln-t82-ipad-bredden.md`. Ljudlogiken orörd.

## Vad som gjordes

- **Raden ovanför tangentbordet säger "Lägg till"** när texten i fältet går till bandet (bandet har redan klipp). Förut stod där "Spela i AirPods" och "Klar", och man fick trycka Klar för att nå bandets "Lägg till" bakom tangentbordet (liggande iPad). Knappen gör samma sak som kortets: lägger texten i bandet och fäller ner tangentbordet (`keyboardAdd`, id `say.band.addText.keyboard`).
- **Bandets "Lägg till" mäts mot tangentbordet** som Spela (A153): den kliver åt sidan medan knappen står ovanför tangentbordet, så det finns en att se och en för VoiceOver.
- Ny bildscen `repSayBandAdd`: bandet har två texter, en tredje skrivs, tangentbordet uppe.
- Första bilden visade bara "+" ovanför tangentbordet (verktygsraden visar en Label som symbol); `.labelStyle(.titleAndIcon)` rättar det.

**Ingen åtgärd:** luften på 120 punkter per sida i ett 687 punkter brett fönster (13"). Appens regel ger ingen marginal under 712, så det är systemets egen läsbredd, som Toby skrev.

## Testresultat

- iOS build 51460719259 (cae595c): **grön** (enhetsbygge med varningar som fel + LumenTests) — **verified in CI**.
- Bild iPhone SE 3:e gen., sv/en, ljust/mörkt, `repSayBandAdd` (run 51465981483, gren `fable/screens-t82-se-5`): "+ Lägg till" och Klar ovanför tangentbordet — **verified in picture, simulator**. SE står för samma fall som liggande iPad (kortets knapp bakom tangentbordet); bildflödet kan inte lägga iPad på sidan.
- Liggande iPad: **untested assumption** → Tobys kö.

## Farhågor

Inga.

## Nästa session

- Toby: kör om sitt liggande iPad-test (`ipad11-repSayBand-till-liggande`).
