# Den publika sidan mot 1.1 (Kelly, 2026-12-21)

Uppdrag (Deangelo, D335): sidan och appen ska se ut och låta som samma produkt. Samma ord, samma första steg, bilder från Fables senaste skärmar. Inga löften om det som bara finns på `next`. **Inget publiceras förrän Ke78-namnet finns** och 1.1 är ute. Allt här är utkast i `docs/site-1-1/` (utanför `site/`, så Vercel deployar inget). Skapas av `scripts/site/site-1-1.py`.

## 1. Vad den publika sidan säger idag och var det inte stämmer

| Plats | Idag | I appen (1.1, `next`) | Åtgärd i utkastet |
|---|---|---|---|
| `/start` (sv + en) | fem steg: installera, AirPods-kontroller, första frågan med mikrofon, aktiveringsord, spela in dig själv | Välkommen → Fortsätt → första skärmen. Lyssningsläget och aktiveringsorden är beta (D356) och syns inte för nya | Ny sida med fyra steg: Öppna, klistra in och Spela i AirPods, styr med AirPods, Fler sätt |
| Startsida, avsnittet "Säg" (`.then`) | "tryck Spela", "+ Lägg till fler" | knappen heter **Spela i AirPods** (på `main`: "Spela nu"), "Ändra", "**Lägg till en text till**" | Nya ord, plus en mening om Fler sätt |
| Startsida, steget "Fota boken" | "Frågor eller Läs upp texten" | Läs upp togs bort ur Nytt prov (D354) | "EarMind gör frågor och svar", ny bild (repMaterial) |
| Vanliga frågor "Kan EarMind läsa upp min text?" (html + JSON-LD) | "Välj Läs upp texten i Nytt prov" | Klistra in eller skriv på första skärmen och tryck Spela i AirPods | Ny mening (sv och en där den finns) |

## 2. Det som väntar eller är märkt
- **Dela till EarMind** står inte på sidan. Raden "Spela i EarMind" i delningsbladet är avstängd tills Aron provat den på telefonen (D351). Skriptet har `SHARE = False`; sätts den till True kommer steget "Dela till EarMind" med (text finns sv/en).
- **Ord om vad som lämnar telefonen** följer D353 (a): text, pdf och bilder läses på telefonen, länk och Word läses av servern, foton och dokument sparas inte. Inget lovar att "inget lämnar telefonen".
- **"Spela nu" på main**: skiljer sig från "Spela i AirPods" på `next`. Utkastet ska därför läggas ut först när 1.1 ligger i App Store, annars lovar sidan en knapp som inte finns i 1.0.
- Lyssningsläge/aktiveringsord nämns inte längre på /start. Beta (D356). Finns kvar i FAQ som tidigare tills Deangelo säger annat.
- Nytt prov-bilden (repMaterial) kommer från Fables D354-körning, inte från `main`.

## 3. Bilder
Fables senaste, 17 Pro ljust, sv och en, 600 px breda webp (`docs/site-1-1/img/11/`): fsWelcome (D354), repSayText (k20), repTextPlay (band), repHomeNew (D357, Fler sätt), repMaterial (D354). Skärmbilder av utkastet i mobil (390 px) och dator (1280 px): `docs/site-1-1/skarmbilder/`.

## 4. Att göra när 1.1 är ute och Ke78-namnet finns
1. Deangelo ger go. 2. `cp -r docs/site-1-1/* site/` (index.html, sv.html, start.html, sv/start.html, img/11). 3. Kontrollera storlekarna med site-check-flödet. 4. Först då push till main.
