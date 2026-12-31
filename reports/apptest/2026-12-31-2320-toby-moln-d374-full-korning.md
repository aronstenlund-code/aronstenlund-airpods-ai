# D374: full testkörning av 1.1 i simulatorn

Toby (moln), 2026-12-31 23:20. Allt nedan är **prövat i simulatorn i CI**, ingenting på telefon. 0 ElevenLabs-anrop och
0 modellanrop (D180, D323).

Körningen är inte ett enda pass på ett och samma bygge: flöden som föll på gamla tester kördes om efter ändringen
(körningar 52852906703, 52930425843, 52967724906, 52993731575, 53010721123, 53024191056, 53033470361).

## Flödena

| Flöde | Resultat |
|---|---|
| t57, t58, t59, t60, t66, t69, t70, t71, t72, t77, t78, t80, t81, t82, t83, t85 | gröna |
| states, settings, ipad | gröna |
| ax (D367AxTests) | **röd i punkt 70**: klistra in över 40 000 tecken och över 150 rader. Ingen text kommer in i fältet, varken med systemknappen eller med långtryck › Klistra in. Sannolikt testets begränsning (otestat antagande). Telefonsteg 5c. |
| t84 | **röd**: bandets rad läser namn och längd i två stopp i simulatorns träd (känt sedan 23 dec). VoiceOver otestat, telefonsteg 16b. |
| t64 (anteckningar ur en bild) | **inte klar**, se nedan |
| t65 (Säg enkelt) | **inte klar**: bandet går runt, men testet började räkna mitt i varvet. Testet ändrat, omkörningen pågår. |
| Utan nät | Scenerna gröna, och hela provet utan nät (`offline.sh`, T27, körning 53047789124): spela, tryck och omstart utan nät **gröna**. **Röd** sista punkten: när nätet kom tillbaka var **Dela** fortfarande grå efter cirka en minut. |

### Dela efter att nätet kommit tillbaka

Appen hade startats om utan nät före punkten, och i simulatorn blir den då ett nytt anonymt konto (nyckelringen går inte
att läsa, loggen visar det). Det är troligen därför Dela är grå (otestat antagande). Kontrolleras på telefon, steg 16c.

### t64

Testet hade två gamla förväntningar, båda ändrade: raden heter nu "Bilden sparas inte.", och styckena ligger under
**Ändra** › Stycken. Första ändringen är bekräftad grön i tre av fyra pass (53033470361), den andra är inte körd än.

I passet `vision` (telefonens egen läsning av en riktig bild) säger appen "Ingen text hittades" i båda körningarna.
Oklart varför: testet kan ha valt fel bild i simulatorns bildbibliotek (bilderna i körningen går inte att hämta härifrån).
Inte bevisat något fel i appen, och inte bevisat att det fungerar. Telefonsteg 18.

## Språk, största text, mörkt läge

222 scener fotograferade i vart och ett av sv ljust, en ljust, sv mörkt, sv största text och en största text
(grenarna `toby/d374-<läge>`). Flödena körs i huvudsak på svenska; engelska är prövad med bilderna.

- en ljust: kvarvarande svenska ord, och en tom bild på Start för prov (repHome) en gång. Raderna ligger i `angela.md`.
- Största text: fynden ligger i `angela.md` (bland annat rubriken bakom Fortsätt, avkortade rader i Sov).
- sv mörkt och sv största text ser användbara ut.
- Vita bilder utan förklaring: repList, repMaterial, repMaterialFirst (sv största), repMaterial, repShareReady,
  repPlayFirst (sv mörkt). Samma scener är bra i andra lägen; troligen att bilden togs för tidigt (otestat antagande).
- sv ljust är bara stickprovad.

## Bara på telefon

`reports/apptest/2026-12-30-2325-toby-moln-d374-telefonlista.md` (tryck, låst skärm, VoiceOver, kamera, widgetar, i
den ordning Aron gör det). 1 500-teckensstycket som ska läsas till slutet (punkt 74) har jag inte prövat i något flöde.

## Kvar

1. En sista omkörning av t64 och t65. Resultatet läggs till här.
2. Inte i körningen: det som landat efter 70–74 utöver det flödena råkar gå igenom (75–84, D377). Raderna står kvar i min kö.
