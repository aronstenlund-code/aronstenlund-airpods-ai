# Ke102: orden när telefonen skriver (D286), och Egna kommandon under Mer (D285) – Kelly (moln)

## Orden (`docs/design/sag-enkelt.md` §10; rad till Angela Schrute, A175)
Raden står på samma plats och i samma stil som Fables "Skrivet åt dig. Ändra om du vill." (A173). Inga nya brickor eller ikoner; under knappen står "Gratis".

| När | Svenska | English |
|---|---|---|
| Telefonen skrev | "Skrivet med telefonens egen modell. Ändra om du vill." | "Written by the phone's own model. Change it if you like." |
| Telefonen sammanfattade | "Sammanfattat med telefonens egen modell. Ändra om du vill." | "Summarized by the phone's own model. Change it if you like." |
| Det går inte alls att skriva | "Det gick inte att skriva just nu. Försök igen om en stund, eller skriv själv." | "Couldn't write it right now. Try again in a moment, or type it yourself." |
| Det går inte alls att sammanfatta | "Det gick inte att sammanfatta just nu. Försök igen om en stund." | "Couldn't summarize it right now. Try again in a moment." |

- I bladet Skriv åt mig står felet under knappen Skriv, och bladet stängs inte.
- Vid en kristräff skrivs inget manus; Kevins stödtext visas i stället.

## Egna kommandon under Mer (Fables gren, granskat ur koden, inga bilder)
Länken öppnar lyssnarlägets `CommandsView`, där man skriver ett ord och en instruktion för svaret (D37). Den styr inte bandet.

Ord som ska höras medan bandet spelar kräver dessutom mikrofonen i Säg. Det går emot App Store-texten och granskning.md punkt 1.

Två saker är gjorda:
- **Fable** har ombetts att vänta med länken.
- **Deangelo** har fått en fråga i min kö och på tavlan, med förslaget: ingen röststyrning i Säg, och bandet styrs med AirPods-tryck (1 paus, 2 nästa, 3 förra), som redan finns.

Ingen appkod är ändrad. 0 ElevenLabs.
