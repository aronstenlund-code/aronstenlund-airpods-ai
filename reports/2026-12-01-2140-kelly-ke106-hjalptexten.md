# Ke106: hjälptexten om Säg i AirPods (Kelly (moln))

`docs/HJALP.md` är omskriven efter appen på main (D280–D294). Hjälp-AI:n svarar bara utifrån den texten. Ändrade avsnitt:
- **Vad EarMind är:** börjar nu med att EarMind läser upp det du vill höra.
- **Säg i AirPods**, helt nytt:
  - frågan och de tre valen: Skriv eller klistra in med Skriv åt mig, Sammanfatta och fota en sida; Spela in, din egen röst och gratis; Bifoga en video, där ljudet tas ut på telefonen;
  - När? och Hur länge? med alla val, förvalen och Spela nu;
  - bandet med Lägg till fler och "…";
  - Om en timme och Välj tid…: låsskärmen, AirPods ur, samtal, Avbryt och påminnelsen;
  - tryck på AirPods: 1 paus, 2 nästa, 3 förra (A172);
  - kostnaden, och att egna inspelningar och videoljud är gratis;
  - Mer och stycken.
  
  Det gamla "Spela i 10 min" är borta.
- **När servern inte kan:** Skriv åt mig och Sammanfatta med telefonens egen modell (D286/D291), med appens exakta rader.
- **Låst skärm:** Säg i AirPods och Om en timme står som "ska", eftersom det inte är provat på telefon (D209).

Knappnamnen är svenska med engelska inom parentes, kontrollerade mot String Catalog. Där står "Ändra" som "Edit" i dag; det står inte i hjälptexten.
**Siri (D295) är inte med**, eftersom A181 inte är på main. Det läggs till när den är det. Kevin har en rad om K132 (synka `hjalp.ts` och driftsätt `/help`).
