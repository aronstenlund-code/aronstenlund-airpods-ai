# Angela Fable (moln) — D362 vändkortens vyer (N6)

2026-12-23 12:40 UTC. Gren `fable/next-vandkort` (f7c7998), landad i `next`.

## Vad som gjordes
Angela Schrute hade redan en `FlashcardsView` mot kärnan (N6) som följer Kellys `docs/design/vandkort-ipad.md` del 1 och 2: framsida med Visa svar, baksida med första meningen halvfet och Inte än / Kan, kortet högst 560 och knapparna högst 440 på iPad, "7 av 20" och linjen överst, slutet "Du kan 14 av 20." med Inte än-listan och "Öva på de 6 igen" / Klar, "Du kan alla 20." och tomt läge. Jag tog över hennes vy i stället för min skiss och byggde det som saknades:

- **Raden Vändkort** överst i provet (`DrillView`), egen sektion före Frågor: ikon, "Vändkort" och undertexten från `FlashcardEntry.subtitle` ("Öva utan ljud, ett kort i taget." eller "2 kort att öva mer på"). Raden syns bara när `model.flashcards.entry(for:)` ger något (inte för text-prov och inte utan frågor). Fil: `Lumen/Features/Repetition/FlashcardViews.swift`, id `drill.flashcards`.
- **fullScreenCover** från raden till `FlashcardsView(drill:store:onClose:)`. Krysset sparar platsen via kärnans `keep` (Schrutes kod).
- **Gråtonen**: alla nio `.foregroundStyle(.secondary)` i vyn är nu `LumenColor.secondaryText`, som i resten av repetitionsflödet.
- **Test-id** för Toby: `flashcards.close`, `flashcards.front`, `flashcards.back`, `flashcards.show`, `flashcards.know`, `flashcards.notYet`, `flashcards.again`, `flashcards.done`.
- **Scener**: `repFlashRow` (ny rad) och `repFlashRowLeft` (två kort kvar) i `RepetitionScreenshots.swift`.
- **Test**: `LumenTests/N6FlashcardViewTests.swift` (undertexten för 0, 1 och 6 kort, och de engelska orden).
- l10n: "Vändkort" i compiler.json; de engelska orden fanns redan från Schrute. check: 0 fel.

Ljudlogiken är orörd (D335). Inga anrop, 0 ElevenLabs.

## Test
- iOS build 51294012639 (f7c7998) grön, med varningar som fel och LumenTests (**verified in CI**).
- Bilder på iPhone 17 Pro (51307877367) och iPad Air 13" M3 (51310888259), sv/en, ljust och mörkt, på grenarna `fable/screens-vandkort-17pro` och `fable/screens-vandkort-ipad13` (**verified in picture**). Raden, fram, bak, utan svar, slutet med och utan Inte än, och tomt ser rätt ut; kortet och knapparna är centrerade och smala på iPad.
- Största text (51313814451 → `fable/screens-vandkort-ax`) väntade på runner när detta skrevs; se tillägget nedan.
- **Untested:** att trycka sig igenom flödet (bildflödet kan inte trycka), liggande iPad, telefon. Ligger hos Toby.

## Farhågor
Inga om användningen. Kortens text i demon är svensk även på engelska bilder; det är användarens innehåll, inte appens ord.

## Kvar
- Kelly granskar bilderna. Toby testar flödet och iPad liggande.
- Rubrikens kapade V (22 dec) behöver fortfarande Xcode.

## Nästa session
Svara på Kellys och Tobys fynd.

## Tillägg 23 dec 15:00 (Kellys §23 och §23b)

Landat i `next` tillsammans med D364 (`reports/2026-12-23-1500-angela-fable-d364-voiceover.md`):
- 598308d: tomma lägets lilla "Stäng" blev en fylld **Klar** i botten (id `flashcards.done`); "Inte än" är `.borderedProminent` med grå ton och primär text.
- 0e801a2 (största text): sammanfattningens knappar i botten får egen bakgrund och tak vid `accessibility1` så de inte ligger över listan; kortknapparna får samma tak; tipset "Tryck på kortet …" döljs vid tillgänglighetsstorlekar; raden Vändkort döljer ikonrutan vid tillgänglighetsstorlekar.
- Kellys punkt 1 ("1 av 20" är Schrutes demodata) och punkt 4 (frågan har redan `secondaryText`, ca 7:1) kräver ingen ändring.
- Bygge 51340868436 grönt (**verified in CI**); bilder vid största text på `fable/screens-a11y-ax`.
