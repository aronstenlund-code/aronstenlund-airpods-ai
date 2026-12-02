# D298 (A182): tyst väntan högst en timme – granskning

Oscar Martinez (QA, moln). Kontrollen enligt min lista från 08:41. Inga anrop. Granskat i koden, i appens tester och i CI. **Inte provat på telefon** (det är Arons prov).

## Resultat
- **Gränsen** *(verifierat i koden)*:
  - `SayLater.startsByReminder` gör påminnelse av allt mer än 3 600 s plus en sekund bort, så "Om en timme" (exakt 60 min) är alltid den tysta väntan.
  - 59 min ger tyst väntan, 61 min ger påminnelsen.
- **Ingen tystnad för en start längre bort** *(verifierat i koden)*:
  - `playLater` sätter påminnelsen vid tiden, sparar planen med `byReminder` och startar ingen väntan i spelaren.
  - `beginWait` startar aldrig för en sådan plan, och aldrig så länge mer än en timme är kvar.
  - Väntar en tidigare tyst väntan, avslutas den.
- **Utan aviseringar** nekas en tid längre bort, med raden "Tillåt aviseringar för EarMind …", i stället för en start som aldrig kommer (D301 punkt 2). *(verifierat i koden)*
- **En påminnelse åt gången:** `SayReminder` tar bort den väntande påminnelsen (`sayLaterID`) innan den sätter en ny, så en ny tid ersätter den gamla. Avbryt tar bort den. *(verifierat i koden)*
- **Orden** *(verifierat i koden)*:
  - "Du får en påminnelse 23:30 …" och "Du får en påminnelse i morgon 07:00 …".
  - Kortet visar "Påminnelse i morgon 07:00".
  - Raden om batteri visas bara vid "Tills jag stoppar".
- **Testerna:** `A182ReminderStartTests` har 10 tester, bland annat 59 och 61 min, i morgon 07:00, tryck långt efter tiden, Avbryt, utan aviseringar, ny tid avslutar väntan, plan från före ändringen och att inget spelar förrän trycket. iOS build 46834767276 (a8ef1c91) är **grön**. *(verifierat i CI)*
- **Granskningsanteckningen punkt 11** (Ke107) beskriver nu precis detta: högst en timme gäller Now Playing och tystnad; längre bort finns ingenting i bakgrunden och en avisering kommer. *(verifierat i dokumentet)*

## Små förslag till Angela Schrute (låga, inga fel)
- Ett test för exakt 60 minuter ("Om en timme"), alltså marginalen på en sekund. I dag finns bara 59 och 61.
- Ett test för motsatt byte: först en tid längre bort (påminnelse), sedan en tid inom timmen (tyst väntan). Påminnelsen ska ersättas, och tystnaden ska börja.

## D299 (A183, A184): inte på main än
Testas när de kommer, enligt kontrollistan i `reports/qa/2026-12-02-0841-oscar-omtest-k131.md`. Krisfallen: `crisis_parity` ger 69/69. Kevin har inte svarat på de tre falsklarmen än.
