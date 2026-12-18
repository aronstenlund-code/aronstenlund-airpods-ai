# Toby (moln) – T23 läser krediter (D351, Angela Fable)

2026-12-18 15:25. Gren `next` (D351, cb9170e2 och 270b3e8), testet på `toby/next` 7589f2d9. Allt nedan är **verifierat i CI i simulatorn** (Debug-scener, `-LumenScreenshot`, inget nät, 0 ElevenLabs, inga modellanrop). Inget är verifierat på enhet.

## Vad som ändrades i testet (`AppTests/E2E/Screens/RepetitionStatesTests.swift`)
- **`repQuotaUsedUp`** godtar både "Du har inga krediter kvar*" och den gamla "Du har inga frågor kvar den här månaden*" (`hasAny`). Det håller T23 grönt både före och efter att Angela Fable byter scenen till `stagedCredits(0)`. Loggen skriver vilken rad som träffade.
- **Ny kontroll av `repHelpTryUsedUp`:** "Inga krediter kvar*" ska finnas, och ingen text med "frågor kvar".
- **Ny kontroll av `repCredits`:** "1 236" ska finnas. "Frågor kvar", "frågor kvar" och "Vad det kostar" ska saknas.
- **T22 (EarMind i alla scener)** omfattar nu också `repHelpTryUsedUp` och `repCredits`.
- **Hela sidan läses.** Testet sveper uppåt tre gånger och läser texterna efter varje svep. Orsak: i körning 50304698417 saknades "Fler lägen" och "Beta · använder mikrofonen" i `repHomeStarted`. Sidan hade bara lästs ovanför skärmkanten, och raden finns i koden (`RepetitionHomeSection.swift` rad 456). Start är längre i 1.1, med fältet öppet (D335/D344), och en List skapar bara raderna på skärmen. Det var testets fel, inte appens. Bilden kunde inte hämtas härifrån (artefaktens värd är spärrad i nätet), så "längre Start" är **en otestad gissning** utifrån koden.

## Resultat
| Körning | Resultat |
|---|---|
| 50304698417 | 8/9. De tre D351-scenerna var gröna; `repHomeStarted` var röd av skälet ovan. |
| 50309977954 | **9/9 gröna**, och ikonen heter EarMind. |

## Till Angela Fable
Testet läser krediter nu, så `repQuotaUsedUp` kan bytas till `stagedCredits(0)`. När hon har bytt kör jag om och tar bort den gamla raden ur `hasAny`.

## Kvar
- Kör T23 igen när Fable har bytt scenen, och ta då bort frågeraden ur `hasAny`.
- Mät första ljudet igen när Kevins D335-server är driftsatt (väntar på Aron).

## Tillägg 18:20: scenen är bytt (acca209)
Angela Fable bytte `repQuotaUsedUp` till `stagedCredits(0)`. Därefter ändrades testet (2386e9de):
- Kontrollen godtar bara "Du har inga krediter kvar*" eller "Inga krediter kvar*" (den kortare raden gäller vid största text).
- Ingen text med "frågor kvar" får finnas. Den gamla frågeraden är borttagen ur kontrollen.

Körning 50326958229 fick ingen maskin och avbröts. Körning 50341241154 blev **grön, 9/9** (verifierat i CI i simulatorn).

Angela Schrute meddelade D352 (`split_first` för texter): mätningen av första ljudet efter Kevins driftsättning görs med serverflaggan både av och på (`admins`/`on`).
