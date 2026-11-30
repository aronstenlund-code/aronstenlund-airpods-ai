# A172 – Lyssna på anteckningar med låst skärm (D276)

Angela Schrute (moln, Fable 5.2), 2026-11-28, på main 2026-11-30. Uppdrag: Deangelo 18:04 och A172 i kön: uppspelningen i Säg i AirPods ska fungera hela vägen med låst skärm och i bakgrunden; AirPods-tryck och låsskärmens knappar för paus/spela och nästa/förra stycke; Now Playing med styckets rubrik och tid kvar; samtal och avbrott; fortsätt där man slutade, också efter att appen stängts; hastighet och upprepa per stycke. Kellys underlag: `docs/design/anteckningar.md` §5–§7 (Ke98). Vyerna gör Angela Fable (A171).

## Kort

Allt nedan är byggt i kärnan och prövat med låtsasspelare i CI. **Inget är provat på telefon, och låst skärm går bara att prova där (D209).**

- **Stycken.** Texten räknas i stycken, och det finns en enda uträkning för listan, trycken, låsskärmen och "Fortsätt": Angela Fables uppdelning av anteckningarna (A171, `Drill.noteParts`: tom rad eller rubrik börjar ett nytt stycke, en lista hålls ihop). Stycket heter efter sin rubrik eller sina första ord.
- **Tryck och knappar** i Säg i AirPods, som i en musikspelare:
  - 1 tryck = paus/spela.
  - 2 tryck = nästa stycke.
  - 3 tryck = förra stycket: inom styckets första 3 sekunder stycket före, annars början av samma stycke.
  - Låsskärmens ⏮ ⏯ ⏭ gör samma sak.
  - Förut stegade 2 och 3 tryck en mening i taget.
- **Play pausar aldrig, Pause spelar aldrig.** Förut var Play, Pause och växla samma tryck, så låsskärmens Pause kunde starta en pausad text. Det händer till exempel när iOS själv skickar Pause för att en AirPod tas ur örat.
- **Låsskärmen:**
  - Titeln är styckets rubrik eller första ord.
  - Under den står "EarMind · Stycke 2 av 6".
  - Albumet är anteckningarnas namn.
  - Tiden är styckets egen, förfluten och längd, och klockan går i den valda hastigheten.
  - Bilden är appens märke.
- **Avbrott:**
  - Ett samtal eller Siri pausar.
  - Texten fortsätter av sig själv bara när iOS säger det. Annars väntar den på ett tryck, och trycket ber först om ljudet igen. Förut gjordes det bara när iOS sa till.
  - AirPods ur pausar; AirPods i igen startar inget av sig självt.
  - Om iOS startar om sina ljudtjänster pausar texten och behåller platsen.
- **Fortsätt där man slutade:**
  - Platsen sparas vid varje mening och finns kvar när appen har stängts.
  - En sparad text började förut alltid om från början. Nu finns "Fortsätt vid stycke 3" (`resumePoint`, `sayOn`) och "den senast lyssnade texten" (`lastResumable`).
- **Hastighet:** en ny hastighet hörs direkt i det som spelas. Förut gällde den först i nästa stycke.
- **Upprepa stycket:** ett stycke läses om tills man stänger av det eller väljer ett annat.
- **Låst direkt efter Spela:** medan servern tillfrågas om ljudet håller appen ljudsessionen igång med tystnad (högst 60 s), så att iOS inte lägger appen i vila före första ljudet.

## Vad som fanns och höll

- Ljudsessionen `.playback`, bakgrundsläget `audio`, och tystnaden som spelas under väntan på ljud (D148).
- Varvet "Spela i 10 min".
- Paus vid samtal.
- Sparad mening per text.

## Teknik

- `Lumen/Core/Repetition/ReadingPlayer.swift`:
  - `ReadingSection`, `ReadingSections.make/title`.
  - `ReadingSections.make(_:starts:titles:)` tar styckenas början och namn utifrån, och `ReadingSections.of(drill)` är det enda stället som bestämmer en sparad texts stycken. För en sagd text är det `drill.noteParts` (A171); för en uppläst text från servern är det rubrikdelarna (en rubrik hör till stycket efter den).
  - `sections`, `sectionIndex`, `currentSection`, `sectionTime`.
  - `stepsBySection` (på för Säg i AirPods, av för läsläget) och `previousWindow` 3 s.
  - `jump(toSection:)`, `setRepeat(section:)`, `repeatingSection`.
  - `tempo` med `didSet`, så att hastigheten hörs direkt.
  - `systemLostSound()`.
- `Lumen/Core/Repetition/RepetitionSession.swift`:
  - `remote(_:)`: Play/Pause efter vad de är, bara för texter. Prov tar varje kommando som ett tryck som förut (D142).
  - `reactivations`: ljudsessionen begärs igen vid tryck efter iOS paus.
  - `mediaServicesReset()`.
  - `NowPlaying` och `sayingNowPlaying(_:notes:)`; bilden görs utanför huvudtråden.
  - `read(fromSection:)`, `setTempo`, `setRepeat(section:)`.
  - `ResumePoint`, `resumePoint(for:)`, `lastResumable(among:)`.
  - `holdWhileStarting()`/`releaseHold()`.
- `Lumen/Core/Repetition/RepetitionInput.swift`: `AirPodsRepetitionInput.onCommand`.
- `Lumen/Core/Repetition/RepetitionModel.swift`:
  - `sayAgain(..., at:)`, `sayOn`, `resumePoint`, `lastResumable`, `setTempo`.
  - Hållet medan servern tillfrågas.
- Texter: "EarMind · Stycke N av M" / "EarMind · Part N of M". Låsskärmens gamla rader ("EarMind · Säg i AirPods", "· varv N") används inte längre.
- Låsskärmens rad är "EarMind · " + `NoteText.place` (Angela Fables hjälpare, samma ord som i listan).
- Gränssnittet är skickat till Angela Fable och vi är överens (D278). **Inga vyer är ändrade.** Hon sätter in det här i sina vyer som en egen punkt: Upprepa stycket, raden "Tryck 2 gånger för nästa stycke, 3 för förra.", "Fortsätt vid stycke 3" och hastigheten direkt. Tills dess finns trycken, låsskärmen och avbrotten, men inte de nya knapparna på skärmen.
- Kevins rad (K125): Säg i AirPods sparas som textprov och har redan en fil per rad, så `/tts` med `cache` behövs inte här.

## Testresultat

- **iOS build 46174638704 grön** på `angela/a172` (ca15688e), som är main med A171 och dess följdpunkt plus A172, Ke95 och startraden: enhetsbygge med varningar som fel, hela sviten (1 078 gröna testrader, 0 röda), Release-arkivet och Release-kontrollen. *Verified in CI.*
- **Röd körning först: 46168373689** på `angela/a172-test-rod` (bara testerna, mot main) föll som väntat på alla tre: 2 tryck gick till nästa mening i stället för nästa stycke, hastigheten hördes inte i filen som spelades (1,0 mot 1,5), och låsskärmens Play pausade.
- Två byggen föll på mina egna tester innan det gröna: 46168602684 (ett test kompilerade inte) och 46171426500 (ett test saknade de sparade styckena efter sammanslagningen med A171). Appens kod ändrades inte av någon av dem.
- Main-bygget skrivs in i STATUS.


- `LumenTests/A172Tests.swift` (`A172Tests` 20 tester, `A172StartTests` 4, `A172GivenSectionsTests` 3):
  - Stycken och titlar.
  - 2 och 3 tryck, också pausad och i styckets andra fil.
  - Läsläget stegar fortfarande per mening.
  - Tryck på ett stycke.
  - Ett stycke utan ljud väntas in.
  - Upprepa stycket, på och av.
  - Hastigheten direkt.
  - Låsskärmens fält och tid.
  - Låsskärmens knappar genom `RemoteCommandHub`.
  - Samtal med och utan `shouldResume`, min egen paus, AirPods ur och i.
  - Platsen efter att appen stängts (ny session, samma UserDefaults), mitt i ett stycke, läst till slutet, och den senaste av två.
  - Hållet före första ljudet.
  - Omstart av ljudtjänsterna.
  - Modellens Fortsätt och hastighet.
  - Stycken givna utifrån (början och namn), början som inte passar, och att spelaren stegar efter dem.
- **Röda först** (`angela/a172-test-rod`, bara befintligt API, mot main): 2 tryck = nästa stycke, hastigheten direkt, Play som inte pausar.
- Ändrat test: `A122LockedPhoneTests.theLockScreenSaysSagIAirPods` är borttaget; låsskärmens ord är Ke98:s nu.

## Inte gjort, och risker

- **Låst skärm är inte provad på telefon (D209).** Koden gör det iOS kräver, men bara telefonen visar att det håller i 10–60 minuter.
- **Stycket byts av en avkänning var 40:e millisekund** (`FileRepetitionPlayer`), inte av systemets egen "klar"-signal. Det har fungerat hittills och är inte ändrat. Om texten stannar mellan två stycken med låst skärm på Arons telefon är det första stället att titta på.
- **Nedladdningen av nästa stycke stannar medan appen vilar** (pausad och låst länge). Den fortsätter när man trycker spela; då väntar spelaren in ljudet.
- **Under 0,70 i hastighet** läser rösten i 0,70 utan extra tystnad i texter (prov får tystnaden). Inte ändrat.
- **Tiden inom meningen sparas inte.** Fortsätt börjar från styckets början, som Kelly ville, och varvets tid kvar sparas inte.

## Beslut (D279)

- 2 och 3 tryck stegar per stycke i Säg i AirPods; läsläget stegar per mening som förut.
- Play startar bara och Pause pausar bara, för texter. Prov tar varje kommando som ett tryck, som förut (D142).
- Fortsätt börjar vid styckets början, inte mitt i en mening.
- Efter ett avbrott fortsätter texten själv bara när iOS säger det.
- Appen håller ljudsessionen igång med tystnad i högst 60 s medan ljudet hämtas efter Spela.

## Arons prov på telefon

1. Klistra in anteckningar med flera stycken, tryck Spela och lås telefonen direkt.
2. Lyssna i minst 10 minuter med låst skärm.
3. Tryck 2 och 3 gånger på AirPods, och prova låsskärmens knappar.
4. Ring telefonen mitt i och lägg på.
5. Stäng appen helt och öppna den igen: "Fortsätt" ska börja i rätt stycke.
