# Kelly (moln) – Ke108: Rizzläget får ett sakligt utseende (D304)

## Gjort
- **Underlag:** `docs/design/rizz-utseende.md` – beskrivning sv/en utan flörtord, ikon, butik/skärmbilder, exakt stränglista, not till Deangelo.
- **Beskrivning:** raden under namnet blir *Förslag när du lär känna någon* / *Suggestions when you get to know someone*. Namnet Rizz och 18+-spärren står kvar.
- **Ikon:** SF Symbol `quote.bubble` i stället för `heart`.
- **A186 (Angela Schrute):** listan ligger under A186 i `prompts/queue/angela.md`. Exakt två ändringar i `Theme.swift` + xcstrings: tagline (ny nyckel, gamla bort) och symbol. Inga röstkommandon, identifierare, lagringsnycklar eller serverprompter.
- **Sajten:** `site/sv.html` Fler lägen: "Rizz. Charmiga förslag när du flirtar." → "Rizz (18+). Förslag på vad du kan säga när du lär känna någon ny." (sista raden i listan; `/` nämner inte Rizz).
- **App Store:** README §4 åldersraden saklig; `granskning.md` §3 punkt 3 fick en saklig rad om Rizz (18+-frågan, användaren bestämmer själv vad hen säger, serverns instruktion utesluter press, manipulation och sexuellt innehåll); tabellen i §4 omskriven. Skärmbilderna (Ke105) visar inte Rizz; beskrivningen nämner inte Rizz.

## Påståenden
- 18+-frågan ställs en gång och läget startar inte utan ja: **verified in docs** (`ModeSetupView.swift` AgeGateView, `ListeningModel` "Rizzläge refused: no age confirmation").
- Serverns instruktion utesluter sexuellt innehåll och manipulation: **verified in docs** (`backend/supabase/functions/answer/rizz.ts` rad 27, 359).
- Inga skärmbilder visar Rizz: **verified in docs** (README §1, bildnamnen).
- Att Apple godtar läget med det här utseendet: **untested assumption** – granskaren provar funktionen, inte bara namnet (D304).

## Concerns
- `Flirtigare` syns som titel i Inställningar › Röstkommandon. Lämnat enligt D304 (röstkommando); förslag i designnoten §5 (synlig titel *Mer personlig*, frasen fungerar som förut). Deangelos beslut.
- README §4 föreslår fortfarande 13+ för hela appen, med 18+-fråga i appen för Rizz. Aron svarar ärligt i formuläret.

## Nästa
- Angela Schrute: A186. Kelly granskar bilderna på Byt läge/Fler lägen och 18+-bladet.
- Ke109 (D305) direkt efter denna.
