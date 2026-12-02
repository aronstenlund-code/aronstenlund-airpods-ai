# A185 – Appbygge när krisfilen ändras (D300)

Angela Schrute (moln), 2026-12-02 08:37. Uppdrag: Deangelo 08:50, A185 i `prompts/queue/angela.md`.

## Vad som är gjort

`ios-build.yml` startar nu också när `backend/supabase/functions/_shared/crisis-v1.json` eller något under
`testdata/crisis/` ändras. Allt annat under `backend/` och `testdata/` startar fortfarande inget appbygge.

## Teknik

GitHub kan inte ta tillbaka en sökväg i `paths-ignore`. Därför är filtret omskrivet till `paths`: först `**`
(allt bygger), sedan samma undantag som förut med `!` framför, och sist de två sökvägarna som tas tillbaka.
Ordningen avgör: en senare rad vinner. Samma ändring för `push` och `pull_request`. Inget undantag är borttaget.

## Vad som är provat

| Påstående | Status |
|---|---|
| Filtret ger samma utfall som förut för 15 provade sökvägar (appkod bygger; docs, rapporter, backend, site, Tobys och Oscars filer bygger inte) och bygger för krisfilen och `testdata/crisis/` | provat i min behållare med en efterbildning av GitHubs regel, inte hos GitHub |
| En push som ändrar `ios-build.yml` startar ett bygge med det nya filtret | **verifierat hos GitHub**: pushen 1ad66292 startade iOS build 46834168043 |
| En push som bara ändrar docs startar inget bygge | **verifierat hos GitHub**: Deangelos och Tobys pushar av bara dokument efter 1ad66292 startade inget appbygge |
| En push som bara ändrar krisfilen startar ett bygge | **verifierat hos GitHub**: Oscars push abc77040, som bara ändrade `testdata/crisis/` och dokument, startade iOS build 46834772318 |

## Risk

Om filtret vore fel skrivet kunde appbygget sluta starta. Därför de två raderna ovan: de visar att det startar
och att det inte startar när det inte ska.

## Nästa steg

Första gången krisfilen eller fallen ändras: se att ett appbygge startar på den pushen.
