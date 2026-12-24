# Kellys genomläsning av texterna (D363, 23 dec)

Texterna i README.md är läsbara och roliga. Fem ställen jag ändrat i skyltarna (README är Deangelos, orörd):

| Plats | README | Skylten | Varför |
|---|---|---|---|
| 1, sluttext | "…och nu vill de alla ha den." | "…och nu vill alla ha EarMind." | "de alla ha den" låter översatt och "den" är otydligt (vilken?). Namnet i bild ger mer. |
| 5 | "…efter att EarMind läst mina anteckningar 3 gånger" | "…läst **upp** mina anteckningar…" | "läsa anteckningar" betyder att appen läser dem för sig själv. Det är upp-läsningen som är poängen. |
| 6, klipp B | "jag, som har lyssnat på mina anteckningar i 40 min med hunden" | "…i 40 min **på hundpromenaden**" | "med hunden" är oklart. Promenaden är bilden i klippet. |
| 4, sluttext | "klistra in. lyssna. klar." | oförändrad, gemener | Samma ord som slutbilden. |
| 2 | "Plugga" / "Plugga med EarMind" | oförändrad | Bra och kort. |

Övriga (1 hook, 3, 6 A) är idiomatisk svenska och lämnades. Inget "ni/du"-fel hittades.

**Fakta att se upp med (README, ej ändrat):**
- Slutbilden säger "Klistra in. Lyssna. Klar." Det stämmer på 1.0 (`main`). Appens knapp heter dock "Spela nu" på main och "Spela i AirPods" på `next`; ingen annons ska visa knappen med ord förrän 1.1 är ute, eller använd en skärminspelning från den version som finns i App Store.
- Klipp 3 (ljudet från appen): Arons egen användning, några krediter (D180 gäller bara tester). Lägg inspelningen på en telefon med EarMind 1.0.
- "Mobilen i fickan" är ok; "i skåpet/andra sidan skolan" inte (README säger det redan).

## Filer
- `slutbild/slutbild-earmind-sv.png`, `-en.png`: 1080×1920, ikonen (`AppIcon-1024.png` med rundade hörn, 440 px) + texten, vit bakgrund, lite till vänster om mitten (säkra ytan, ADS.md regel 23). Ingen väntelista, ingen knapp.
- `skyltar/*.png`: genomskinlig bakgrund, vit fet text med svart kant, högst 900 px breda. Dra in i CapCut och placera i övre tredjedelen, ovanför höger-knapparna. Bara svenska (annonserna är svenska).
- Typsnitt: Inter. Appen använder iOS systemtypsnitt (SF Pro), som inte får användas i material utanför Apple-plattformarna; Inter är samma stand-in som på earmind.vercel.app.
- Skapas av `scripts/marketing/memes-2026-12.py`.
