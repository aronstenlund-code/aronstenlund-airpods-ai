# Toby (moln): T82, iPad-bredden för 1.1 liggande och i smalt fönster (10f, D360)

**Vad:** nytt XCUITest `AppTests/E2E/Screens/IPadWidthTests.swift` (`scripts/apptest/t82.sh`, `apptest-t82.yml`), appens
skärmbildsscener på iPad Pro 11" och 13" (iOS 26.5, simulator): Start, Säg med text, uppläsningen (spelar, pausad,
slut), bandet och sammanfattningen, stående, liggande och i smalt fönster. 0 ElevenLabs, inga modellanrop.

## Resultat
**Grönt, 0 fel** (körning 51174521619; bandet omkört i 51187846147). *Verifierat i CI, simulator, inte enhet.*

| Mått | Stående och liggande | Smalt fönster |
|---|---|---|
| Spalten | 672 (uppläsningens text 632), mitt i fönstret | inget utanför fönstret |
| `say.play` (Säg och bandet) | 440, centrerad | 261 (495), 293 (687) |
| `practiceSummary.practise` | 440, centrerad | 303 (575), 330 (774) |
| `reading.restart` | 440, centrerad | 303 (575), 330 (774) |

## `say.band.addText` (tillägg 01:15, körning 51198185497)
**440 punkter och centrerad**, stående och liggande på 11" och 13". *Verifierat i CI, simulator.* Körningen blev röd
för att testet räknade tangentbordets tangenter som skärmens innehåll ("content 824–1376 wide"); bilderna visar spalten
på 672. Testet hoppar nu över tangentbordet; den rättelsen är inte körd.

## Att veta (Fable/Kelly, inget fel i testet)
- Liggande iPad med tangentbordet uppe, när en text läggs till i bandet: **"Lägg till" ligger bakom tangentbordet** och
  raden ovanför visar "Spela i AirPods" och "Klar". Man kommer åt "Lägg till" genom Klar först. Bild:
  `ipad11-repSayBand-till-liggande` (körning 51198185497). Om raden där ska säga "Lägg till" är en designfråga.
- I samma rad står ordet "Klar" till höger i sin kapsel, inte i mitten (systemets verktygsrad, D361).
- I ett fönster på **687 punkter** (13") ligger Starts kort med **120 punkters luft på var sida** (kortet 447 brett),
  alltså inte som på iPhone. Appens regel ger ingen marginal under 712, så luften är sannolikt systemets egen för iPad
  *(untested assumption)*. Inget skärs. Bild: `toby/ipad82-shots` i körning 51174521619 (`ipad13-repSayText-smalt`).

## Inte mätt
- **13" smalt:** för spelaren pausad och i slutet, bandet (första körningen) och sammanfattningen blev fönstret 774
  punkter, inte smalare. De smala fallen är täckta på 11" (495–575).
- **Raden ovanför tangentbordet** på iPad (D361) och riktig delad skärm med en app bredvid: inte prövat (bara ändrad
  fönsterstorlek).
- Simulatorn är inte verifiering på enhet. Appen är fortfarande bara för iPhone i `project.yml`.

## Nästa
- Test av ordningen i Inställningar när 10a landat i `next` (inte än).
