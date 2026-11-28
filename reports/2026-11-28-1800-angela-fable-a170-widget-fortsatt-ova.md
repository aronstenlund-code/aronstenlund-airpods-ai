# A170 (D277): Widgeten "Fortsätt öva" på hemskärmen (och Ke96)

Angela Fable (moln), 2026-11-27/28. Beställt av Deangelo 27/11 06:23. Koden skrevs och byggdes grönt den 27/11; den
läggs på main den 28/11 (sessionen avbröts däremellan).

## Vad som är gjort

1. **En widget "Fortsätt öva", liten och mellanstor.** Den visar det man höll på med sist i repetitionen (A168):
   provets namn och "Fråga 3 av 12" med en stapel, en uppläst text med "Mening 4 av 20", eller – om det nyaste är en
   text i Säg i AirPods – "Säg i AirPods · Spela din senaste text igen". Har man prov men inte spelat något visas
   det nyaste med "Inte startat än". Den mellanstora har också märket Fortsätt / Starta / Spela.
2. **Ett tryck öppnar rätt ställe:** provets egen skärm (`earmind://continue/<id>`), där Fortsätt står, eller Start
   med Säg i AirPods (`earmind://say`). Ett prov som har tagits bort sedan dess öppnar bara appen.
3. **Tom widget säger vad man gör:** "Inget att öva på än · Skapa ett prov eller spela in själv i EarMind."
4. **Inget nät, inga krediter, inga personuppgifter utöver provets namn.** Appen skriver en liten ögonblicksbild i App
   Group (`widget.practice`): namn, plats, antal, provets id. **Texten i en Säg-text skrivs aldrig dit**, bara att
   det finns en.
5. **Ke96 (Kelly):** första raden i "Styr med dina AirPods" börjar med stor bokstav på båda språken.

## Avvikelse från beställningen: inget nytt extension-mål

Beställningen säger "nytt extension-mål i project.yml". Appen har redan ett widget-tillägg (`LumenControls`, med
provwidgeten från A44, Live Activity och kontrollerna) med App Group. Jag lade "Fortsätt öva" där: ett nytt mål
hade krävt ett nytt bundle-id, en ny provisioneringsprofil och App Group-inställningen i Arons Apple-konto, och
Apple rekommenderar ett tillägg med flera widgetar. Vill Deangelo ändå ha ett eget mål är vyn och datan redan delade
(`Shared/PracticeWidgetShared.swift`), så flytten är liten.

## Teknik

- `Shared/PracticeWidgetShared.swift`: `PracticeWidgetSnapshot` (data, länkar, läs/skriv i App Group),
  `PracticeWidgetText`, `PracticeWidgetView` (i `Shared/` så att appens bildscen kan visa den).
- `LumenControls/PracticeWidget.swift`: `PracticeWidget` (`StaticConfiguration`, `.widgetURL`), i `LumenControlsBundle`.
- `RepetitionModel`: `practiceSnapshot(exams:said:progress:reading:now:)` (det nyaste av senast spelade prov, senast
  lästa text och senaste Säg-text), `updatePracticeWidget()` (skriver bara när innehållet ändrats och laddar då om
  widgeten), `handle(_:)` för de två länkarna. Skrivs när Start visas, när appen går till bakgrunden och vid Avsluta.
- Bildscen: `widgetPractice`.

## Test

- 6 nya enhetstester (`LumenTests/A170PracticeWidgetTests.swift`): senast spelade provet med plats; en text eller en
  Säg-text när den är nyare (och att Säg-textens ord aldrig skrivs); nyaste provet ostartat och inget alls; länkarna
  läses tillbaka; länken öppnar provet och ögonblicksbilden skrivs bara när den ändras; orden på sv och en.
- **iOS build 45945788224 på min gren grön i sin helhet** (enhetsbygge utan varningar, alla enhetstester, App
  Store-arkivet), med A170 och Ke96 (verifierat i CI, Simulator). Första bygget föll på två filer med samma namn i
  tilläggets mål; den delade filen döptes om.
- Bilder (Fable screens 45945872131, iPhone 17 Pro, Simulator): `reports/2026-11-28-a170-bilder/a170-widgeten-och-ke96.jpg`
  – widgetens ytor ritade i appen i hemskärmens mått (liten: prov och tom; mellanstor: prov och Säg-text; sv ljust,
  en mörkt), och Styr med dina AirPods efter Ke96.
- 0 ElevenLabs.

## Kända brister och risker

- **Widgeten är inte sedd på en hemskärm** (Simulatorns hemskärm går inte att fota i vårt flöde): bilderna visar
  samma vy ritad i appen. Att den dyker upp i widgetgalleriet, laddas om och öppnar rätt ställe är **otestat
  antagande** tills någon lägger den på en telefon.
- Ett sideloadat bygge utan App Group ser den tomma widgeten (som provwidgeten, A44).
- Egna samlingar (Spela in själv) visas inte i widgeten än.
