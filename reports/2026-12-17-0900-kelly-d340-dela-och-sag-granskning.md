# Kelly (moln) – D340 Dela till EarMind och granskning av Säg på Start (2026-12-17 09:00)

## Vad som gjordes
1. **D340: design för Dela till EarMind** i `docs/design/dela-till-earmind.md` (sv/en):
   - raden i delningsbladet,
   - förlängningens fyra lägen med ord,
   - vad som syns i appen när det delade kommer fram: text, länk, pdf, Word och bilder, ett fält som redan har text, ett ljud som spelar, ett prov som pågår och för lite krediter.
   - Till Angela Schrute (orden i förlängningen) och Angela Fable (vyn i appen).
2. **Granskning av Fables Säg på Start i `next`** (D344, bildkörning 49123001378) i `docs/design/genomgang-1-1.md` §12:
   - svar på hennes tre frågor,
   - ja till hennes val 1–8 och nej till 9,
   - fem saker att rätta.

## Detaljer
- **Fables frågor:**
  - De tre knapparna: en rad med `ViewThatFits`, 10 pt luft i sidled och 6 pt mellan dem, annars två rader.
  - Bladet Uppspelning: tät bakgrund.
  - När?: blir en `Menu`-rad från AX1.
- **Nej till D344 (9):** bandet får samma knapp, rad och blad som en text, efter spelaren.
- **Att rätta:**
  - (1) Rösten ska alltid stå i raden, och raden Röst ska alltid stå i bladet (saknas i `repSaySimple` och `repSayMore`).
  - (2) Krediterna sägs tre gånger i `repShopShort`. Kapseln på Start tas bort.
  - (3) "Mening 2 av 2 · 7:04 kvar" ska också visa varvet.
  - (4) Bladet syns bakom tangentbordet i `repSayKeyboard`.
  - (5) Bildkörningarna ska ha med engelska.
- **Dela: ändrade ord mot Schrutes:**
  - "Sparat. Öppna EarMind och tryck Spela." blir "Det ligger i EarMind. Öppna appen och tryck Spela i AirPods."
  - Raden för innehåll som inte går att läsa upp säger nu vad man kan dela.
  - Raden för fel får "Försök igen."
  - Raden "Det ligger i EarMind …" ska fungera som den vanliga vägen, eftersom Apple inte lovar att appen kan öppnas från delningsbladet.

## Test
- Inga skisser och ingen kod.
- Granskningen gäller simulatorbilder från iPhone 17 Pro, iPhone SE, största text och iPad, bara på svenska. *(verifierat i bild, simulator)*
- Förlängningen är läst i koden på `angela/dela-till-earmind` 9204d00. *(verifierat i koden)*
- Inget är provat på telefon.

## Kvar och risker
- Fables spelare (punkt 5, 10b, 10c och 10e) granskas när bilderna kommer.
- Om Apple godkänner att förlängningen öppnar appen via `UIApplication` är Schrutes fråga till Aron. *(untested assumption: risk i granskningen)*
- Ke78 väntar på namnet. Formuläret väntar på Kevin. Besluten om punkt 1 och 9 väntar på Deangelo.

## Nästa session
Granska Fables bilder av spelaren och Dela-vyn mot `genomgang-1-1.md` §5 och `dela-till-earmind.md`.
