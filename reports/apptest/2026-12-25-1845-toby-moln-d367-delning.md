# D367 punkt 7 och 8: delning och två lika rubriker (Toby, moln)

Körning 51820713032, simulator, `ShareFlowTests` på `next`: grön. 0 ElevenLabs, inga modellanrop. Inte provat på telefon.

**Verifierat i CI (simulator):**
- Delning av en länk från Safari, med appen stängd och i bakgrunden: appen öppnas inte av sig själv, fältet har sidan sedan.
- En skriven, ospelad text som en delning ersatt finns under Senaste efter att appen dödats.
- Två texter med samma första mening visas som "Fotosyntesen" och "Fotosyntesen 2" (punkt 8).
- Delningar äldre än 24 h och halva äldre än 1 h tas bort, en ny halv delning ligger kvar.

**Inte provat:** delning av markerad text, pdf, Word-fil och bilder (punkt 7:s övriga grenar). Pdf och bilder kan leda till att servern läser dem med en modell, så jag lät bli. Reglerna testas i `D367ShareReadingTests`.

Första körningen (51816422661) hade en röd rad: mitt hjälpskript svarade inte inom 60 s och testet läste det som att en delning tagits bort. Rättat i testet.
