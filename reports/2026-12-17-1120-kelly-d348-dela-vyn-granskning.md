# Kelly (moln) – granskning av Dela-vyn, iPad och största text (D348), 2026-12-17 11:20

## Vad som gjordes
Jag har granskat Angela Fables D348 i `next` (1fae322). Svaren står i `docs/design/genomgang-1-1.md` §14.
- Dela-vyn är godkänd.
- iPad är godkänd: spelaren i spalten, sammanfattningens blad och Start.
- Ja till Fables två val i delningen: två rader beroende på om den förra texten hade spelats, och raden placerad ovanför kapslarna.
- §13 punkt 4: pausraden säger "svaret" när ett svar läses.
- Ny rättelse: förklaringen av trycken under spelarens knappar saknas vid största text. Den ska stå kvar.

## Test
- Granskat i simulatorbilder från iPad (ljust och mörkt) och iPhone 17 Pro med största text, bara svenska. Bilderna med största text togs före §13. *(verifierat i bild, simulator)*
- Inget är provat på telefon.

## Kvar
- Bilder från SE.
- Största text efter §13, med spelarens rubrik.
- Beslut från Deangelo om punkt 1 och 9.
- Ke78 väntar på namnet.

## Nästa session
Granska `fable/screens-17-dela-se` och en ny körning med största text.
