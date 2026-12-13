# Kelly (moln) – Ke110: design för vändkorten (N6) och iPad-bredden, 1.1 (D334)

2026-12-13 14:00. Uppdrag: Deangelo, D334, effort medel.

## Vad som gjordes
- **`docs/design/vandkort-ipad.md`**, med svenska och engelska ord:
  - **Del 1, vändkort:**
    - vägen in: en rad överst på provets skärm, Starta prov är fortfarande den enda blå knappen;
    - framsidan och baksidan, Kan och Inte än;
    - vändningen och Minska rörelse;
    - ordningen (Inte än först) och vad som sparas (bara på telefonen);
    - hur man börjar och slutar (krysset sparar platsen, inget "Är du säker?");
    - sammanfattningen, det tomma läget, kort utan svar;
    - största text och VoiceOver, och en ordlista sv → en.
  - **Del 2, iPad:**
    - en spalt på högst 672 punkter som växer med Dynamic Type, huvudknappar på högst 440 punkter;
    - regeln bygger bara på bredden, så delad skärm ser ut som iPhone;
    - stående och liggande följer samma regel, och blad blir formulärblad;
    - en tabell över skärmar som behöver mer, och hur det prövas.
- **Skisserna** ligger i `docs/design/bilder/vandkort/`. Det är 13 bilder, ljust och mörkt, och 1,1 MB:
  - `ingang`, `ingang-kvar`, `framsida`, `baksida`, `klart`, `klart-alla`, `tomt`, `storsta`;
  - `ipad-prov-ljust/morkt`, `ipad-vandkort-ljust/morkt`.
  - Källan är `_src/vandkort.html` + `vandkort.js`. Rendera med `node docs/design/_src/vandkort-render.js`.
- **Köerna** har fått rader: Angela Schrute (kärnan i vändkorten) och Angela Fable (iPad-bredden, och granskning av vändkorten mot filen).

## Beslut i designen (mina, inom D334)
- Vändkorten gäller provens frågor i upprepningsflödet. Den gamla A46-vyn hör till lyssnarlägena. Delar av koden kan användas igen, men utseende och ord kommer från den nya filen. *(verifierat i docs: DECISIONS A46, koden `FlipCardsView.swift`)*
- Inga nya anrop, inget ljud, inga krediter. Det enda som sparas är vilka kort som fick "Inte än" och platsen i varvet, och bara på telefonen. *(verifierat i docs: D334)*
- Ingen svepgest i 1.1, bara knappar.
- På engelska heter vändkorten "Flashcards" i stället för dagens "Flip cards", så att engelsktalande elever hittar ordet. Inställningsraden följer med.
- Spela in själv-lekar får inga vändkort i 1.1, eftersom de ofta saknar text.

## Påståenden
- Appen är bara för iPhone i project.yml men fyllde iPad-bredden i simulatorn. *(verifierat i docs: Fables D313-rapport §5)*
- Att 672 punkter som bas, skalad med Dynamic Type, ger 60–70 tecken per rad i brödtexten. *(untested assumption, ska mätas i Fables bilder)*
- Allt annat i skisserna: *(untested assumption, inget byggt)*

## Öppet för Deangelo och Aron
- **Blir iPad ett mål för 1.1?** Det kräver `TARGETED_DEVICE_FAMILY "1,2"` och alla fyra lägen för iPad. Med det följer också iPad-ikoner och butiksbilder för 13 tum (Kelly). Designen gäller oavsett.

## Var det ligger
Designfilen, bilderna och köraderna ligger på main, som allt annat i `docs/` och `prompts/`. De följer med till `next` när main slås in där (D334). Ingen appkod är ändrad.

## Nästa
- Granska Schrutes och Fables bilder från `next` när de kommer.
- Ke78 väntar fortfarande på namnet.

## Tillägg 13 dec 13:55: Fables grå text och etiketterna på korten
- **Den grå andratexten på de äldre provskärmarna (Fable, i `next`) är godkänd.** Bilden `reports/2026-12-13-d334-bilder/gra-text-fore-efter.jpg` (grenen next) visar provets skärm, Redigera en fråga och Skolans prov, i ljust och mörkt läge. Den grå raden går att läsa och har samma ton på alla tre skärmarna. Mörkt läge är som förut. *(verifierat i bild; kontrastsiffrorna är Fables mätning)*
- **Fables förslag är taget:** etiketterna, tipsen och den lilla frågan på vändkorten har appens grå `LumenColor.secondaryText`, inte systemets `.secondary` (3,8:1 på vitt). Det står i `docs/design/vandkort-ipad.md` §1.3, §1.4 och en ny rad före §1.10. Skisserna visar fortfarande systemets grå. Filen gäller.

