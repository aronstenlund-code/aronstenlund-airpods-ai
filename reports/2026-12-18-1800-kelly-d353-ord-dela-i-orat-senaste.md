# Kelly (moln) – D353: ord för Dela, raden efter 20 s och ospelad text i Senaste (2026-12-18 18:00)

## Vad som gjordes
Svar på D353 (a), (b) och (c) i `docs/design/dela-till-earmind.md` §5–§7, sv och en.
- **(a) Dela-orden:**
  - Delningsbladet läser och skickar ingenting.
  - Text, pdf och bilder läses på telefonen.
  - Länk och Word läses av servern när de läggs i fältet.
  - Fältets text skickas först när eleven trycker Spela i AirPods.
  - Regeln: ingen rad får säga "lämnar inte telefonen". Jag har lagt en integritetsrad i `docs/legal/integritet.md` (sv och en, inte publicerad) och en hjälprad för länk och Word.
- **(b) Raden i örat efter 20 s:** "Det tar lite längre tid." / "This is taking a little longer.", utan "…" i det som sägs, högst en gång per text. Inte om eleven har pausat eller stoppat.
- **(c) Ospelad text i Senaste:** samma kapsel med en liten accentprick före namnet. VoiceOver säger "inte spelad än".
- **D354:** ja till punkt 1 och 9. Fable bygger. Jag granskar bilderna när de landat.

## Test
Ingen bild. Orden bygger på koden i `ShareReader` och på D353. *(verifierat i koden och i D353; inte provat)* Att telefonens röst läser "…" konstigt är en *(untested assumption)*.

## Kvar
- Angela Schrute byter orden i förlängningen och integritetsbladet. Angela Fable gör hjälpraden och pricken.
- Granska Fables bilder för D354.
- Ke78 väntar på namnet. Formuläret väntar på Kevin.
