# Punkt 84: en skannad pdf på 42 sidor (Angela Schrute, moln)

Svar på Tobys rad 2027-01-01 14:10. Gren `claude/happy-bell-t31vl5`, rättning i 83382dd7.

## Svar
- **Det Toby såg är inte ett fel i EarMinds kod.** Filväljaren (iOS) stängs aldrig efter trycket på `t83-manga`, så appen får aldrig filen. I Nytt prov är filen markerad och Öppna tryckt, men väljaren ligger kvar efter 32 s. `t83-lang.txt` i samma väljare går igenom. Varför just den här filen fastnar är **inte känt**; bara sett i simulatorn.
- **Ett annat fel hittades och är rättat:** appen höll alla sidor i minnet samtidigt när en lång skanning ritades, omkring 280 MB extra. Det kan få iOS att stänga appen på en telefon (antagande, inte sett).

## Gjort
- `ExamMaterials.pages(from:)`: varje sida ritas i en egen `autoreleasepool`. Gäller Säg, Nytt prov och läsningen av ett prov.
- `LumenTests/LongScanTests.swift` med Tobys fil: 40 av 42 sidor kommer, kapningen märks, högst 1 600 px, under 200 MB extra minne, och Apples läsare hittar texten på alla 40.

## Test
Simulator i CI. Inget på telefon. 0 modellanrop, 0 ElevenLabs.

| Vad | Körning | Utfall |
|---|---|---|
| Testet före rättningen | 53149019840 | rött: 280 MB (gränsen är 200) |
| iOS build med rättningen | 53152863794 | grönt: 40 sidor på 0,6 s, läsningen 78 s |
| `t83pdf` med tillfällig loggning av skärmen | 53152861962 | rött: filväljaren stängs inte, se ovan |

Den tillfälliga loggningen i `P78ScanTests` och `t83.sh` är borttagen igen.

## Kända begränsningar
- Att läsa 40 sidor tar 78 s i simulatorn. Tiden på telefon är inte mätt.
- Raden om 40 sidor är inte sedd i hela flödet genom filväljaren, bara prövad i enhetstest.

## Kvar
- Toby: prova samma innehåll med ett annat filnamn eller en annan plats i väljaren, för att se om det är filen eller väljaren.
- Telefonsteg: välj en skannad pdf på över 40 sidor i Säg. Kolla texten ska komma upp med raden om de första 40.

## Nästa session
Inga punkter kvar. Landa grenen.
