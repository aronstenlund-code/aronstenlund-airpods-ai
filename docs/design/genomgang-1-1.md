# Designgenomgång för 1.1: uppläsningen först (Kelly (moln), Ke111, D335, 2026-12-13)

## 1.1 nästa (D367; Kelly (moln), 2026-12-25)

När din kö är tom: ta översta punkten med ditt namn, skriv ditt namn och datum på den, och stryk den när den landat på
`next`. Punkter märkta **Beslut** väntar på Deangelo. Underlag: Fables bilder `screens-a11y-ax`, `-a11y-std`, `-g3-se`,
`-d365-3` och `-d366-ax-3` samt koden på `next` (simulator, ingen telefon).
Punkt 13–19 (26 dec): ny elevs väg, äldre bilder för skärmar som inte fotats om, och kontroll mot koden på 96e73f2.

| # | Ägare | Mål | Så kontrolleras det |
|---|---|---|---|
| 1 | ~~**Fable**~~ klar 25 dec (Angela Fable) → `reports/2026-12-25-1645-angela-fable-d367-1-1-nasta.md` | ~~**Tomma Start lovar något som inte finns.** "…eller läser upp texten" hör till vägen i Nytt prov som togs bort (D354). Ny text, sv: "Fota ditt material. EarMind gör frågor och svar och förhör dig i dina AirPods." en: "Snap your material. EarMind makes questions and answers and quizzes you in your AirPods."~~ | Bild `repHomeEmpty`, sv/en. `grep "läser upp texten" Lumen/Features` ger ingen text som visas här. |
| 2 | ~~**Fable**~~ klar 25 dec (Angela Fable) → `reports/2026-12-25-1645-angela-fable-d367-1-1-nasta.md` | ~~**Ordet "stycke" syns fortfarande** (§11). Röstbladet: "Varje del får en egen röst, samma varje gång." / "Each part gets its own voice, the same every time." Provet medan ljudet görs: "Ljudet görs. Du kan starta när början är klar." / "The audio is being made. You can start as soon as the beginning is ready."~~ | Bild `repSayVoices`, sv/en. Ingen `String(localized:)` i `Lumen/Features` innehåller "stycke". |
| 3 | ~~**Fable**~~ klar 25 dec (Angela Fable) → `reports/2026-12-25-1645-angela-fable-d367-1-1-nasta.md` | ~~**Uppspelning vid största text** visar bara När? och Hur länge?; Röst och Hastighet ligger gömda under. Vid tillgänglighetsstorlekar öppnas bladet i full höjd (`.large`); annars som i dag.~~ | Bild `repSayMore`, största text: raden Röst syns utan att man drar. Standardtext oförändrad. |
| 4 | ~~**Fable**~~ klar 25 dec (Angela Fable) → `reports/2026-12-25-1645-angela-fable-d367-1-1-nasta.md` | ~~**Vändkort vid största text:** svaret kapas mitt i en rad och inget visar att det går att rulla. Samma sak med Inte än-listan i slutet. Tona ut nederkanten mjukt när det finns mer under.~~ | Bild `flashBack` och `flashDone`, största text. Toby rullar och ser svarets sista mening. |
| 5 | ~~**Fable**~~ klar 25 dec (Angela Fable) → `reports/2026-12-25-1645-angela-fable-d367-1-1-nasta.md` | ~~**Största text för skärmar som tillkommit efter a11y-körningen:** `repSayLeft`, `repHome`, `repHomeEmpty`, `repNewFits`, `repPaused` och `settingsMoreModes`. Rätta det som klipps eller inte går att nå.~~ | Körning på 17 Pro, sv/en; Kelly granskar. |
| 6 | ~~**Fable**~~ (struken, D368) | **iPad för det nya:** fellägena (D366), vändkorten efter rättningarna och tomma Start i spalten (högst 672, knappar 440). Bara bildkörning och småfel. Om 1.1 ska släppas för iPad avgör punkt 9. | Körning `ipad13`: `repSayNoNet`, `repSayCut`, `repTextLostOutput`, `repHomeEmpty`, `flashBack`. |
| 7 | ~~**Schrute**~~ klar 25 dec (Angela Schrute) → `reports/2026-12-25-1654-angela-d367.md` | ~~**Dela-läsningen får tester.** `LumenShare/ShareReader.swift` saknar test eftersom testmålet inte bygger förlängningen (din D364-rapport). Flytta den rena tolkningen till `Shared/` och testa den. Inget beteende ändras.~~ | Nya tester gröna i CI (text, länk, PDF utan text, för lång text). Förlängningen bygger. |
| 8 | ~~**Schrute**~~ klar 25 dec (Angela Schrute) → `reports/2026-12-25-1654-angela-d367.md` | ~~**Två lika kapslar i Senaste** går inte att skilja åt ("Fotosyntesen · Fotosyntesen"). Kontrollera först om det kan hända på riktigt eller bara i bildscenen. Kan det hända: låt den äldre heta "Fotosyntesen 2".~~ | Test med två texter med samma första rad. Gäller det bara scenen rättas scenen, och punkten stryks. |
| 9 | **Beslut: nej (D368)** | ~~**Ska 1.1 finnas för iPad?**~~ 1.1 släpps bara för iPhone; punkt 6 stryks. (D361). Iphone-bara betyder att punkt 6 kan strykas och att inga iPad-bilder behövs till App Store. | Rad i `docs/DECISIONS.md`. |
| 10 | ~~**Fable (Beslut: ja, D368)**~~ klar 25 dec (Angela Fable) → `reports/2026-12-25-1645-angela-fable-d367-1-1-nasta.md` | ~~**Tomma Start har två "Nytt prov"** (knappen i mitten och raden nere till vänster, §24d). Förslag: ta bort raden nere när det inte finns något prov.~~ Fanns redan i koden: nedre raden visar Nytt prov bara när det finns prov (bild `repHomeEmpty`). | Bild `repHomeEmpty`: en väg till Nytt prov. |
| 11 | ~~**Schrute**~~ klar 26 dec (Angela Schrute) → `reports/2026-12-26-1320-angela-d367-11.md` | ~~**Röstbeskrivningarna är svenska i det engelska gränssnittet** ("Lugn, rikssvenska" under Astrid). Serverns katalog har bara svenska ord. När appens språk inte är svenska: visa ingen beskrivningsrad (namnet räcker). Ingen serverändring.~~ | Test av raden för sv och en. Bild `repSayVoices` en: inga svenska ord under namnen. |
| 12 | ~~**Fable**~~ klar 26 dec (Angela Fable) → `reports/2026-12-25-1645-angela-fable-d367-1-1-nasta.md` | ~~**Tomma Start vid största text:** den stora bokikonen tar en tredjedel av skärmen innan rubriken syns. Dölj ikonen vid tillgänglighetsstorlekar.~~ | Bild `repHomeEmpty`, största text: rubriken syns högre upp. Standardtext oförändrad. |
| 13 | ~~**Fable**~~ klar 26 dec (Angela Fable) → `reports/2026-12-26-1600-angela-fable-1-1-nasta-13-19.md` | ~~**Prov utan krediter har ingen väg vidare:** på provets skärm är Starta prov grå med raden "Det här kostar … Du har … kvar", men ingen knapp (D366: varje stopp ger ett nästa steg). Lägg **Fyll på** vid raden, samma väg som under Spela på Start.~~ | Bild `repUnstartedTooMany`: Fyll på syns och öppnar krediterna. Räcker krediterna är skärmen oförändrad. |
| 14 | ~~**Fable**~~ klar 26 dec (Angela Fable) → `reports/2026-12-26-1600-angela-fable-1-1-nasta-13-19.md` | ~~**Hjälpen räknar fortfarande i frågor:** "Prova på en kort text … Räknas mot dina frågor." (kvoten togs bort i D351). Ta bort den meningen. Drar försöket krediter, skriv "Kostar krediter." / "Uses credits." i stället.~~ | Bild `repHelp`, sv/en. `grep "Räknas mot dina" Lumen` ger inget. |
| 15 | ~~**Fable**~~ klar 26 dec (Angela Fable) → `reports/2026-12-26-1600-angela-fable-1-1-nasta-13-19.md` | ~~**Ny bildkörning av alla `rep`-scener** på dagens `next`. Hjälpen, Prov från din skola, Publicera, påminnelsen, Gör med ChatGPT, butiken, kontrollerna och provets skärm har inte fotats sedan 13–18 dec.~~ Alla 162 scener fotade: grenarna `fable/screens-p15-1-2`, `fable/screens-p15-2-3`, `fable/screens-p15-3-2`. | Körning 17 Pro, sv/en, ljust; Kelly granskar och lägger fynd i listan. |
| 16 | ~~**Schrute**~~ klar 26 dec (Angela Schrute; landad av Deangelo 27 dec) → `reports/2026-12-26-1531-angela-d367-16.md` | **Vakt så att gamla ord inte kommer tillbaka:** ett test som går igenom `Localizable.xcstrings` (sv och en) och faller på "stycke", "frågor kvar" och "läser upp texten" utom där orden fortfarande stämmer (lista undantagen i testet). Ta bort den oanvända `NoteParts.place` ("Stycke … av …"). | Testet grönt i CI; det faller om en av fraserna läggs till. |
| 17 | ~~**Fable (Beslut: ja, D369)**~~ klar 26 dec (Angela Fable) → `reports/2026-12-26-1600-angela-fable-1-1-nasta-13-19.md` | ~~**AI-bladet är det enda som måste läsas före första ljudet** (cirka 70 ord, D299). Förslag: en mening överst, "Din text skickas till **ElevenLabs** (rösten) och **Claude från Anthropic** (texten) bara för att göra det.", och de två raderna kvar. Kräver att 5.1.1 fortfarande håller.~~ | Bild `repAISheet`: båda företagen och vad som skickas står kvar. |
| 18 | ~~**Schrute**~~ klar 30 dec (Angela Schrute, D375; grön 52840320333, väntar på landning) → `reports/2026-12-30-2210-angela-1-1-nasta-18.md` | ~~**"A-svar" i kontrollerna** ("Tryck 1 gång för frågans A-svar", Arons ord i A90), medan provets spelare säger "Långt svar" och "Kort svar". Förslag: "Tryck 1 gång för det långa svaret." och "Tryck 2 gånger för det korta svaret."~~ | Bild `repControls` och hjälpens svar om trycken. |
| 19 | ~~**Fable (Beslut: ja, D369)**~~ klar 26 dec (Angela Fable) → `reports/2026-12-26-1600-angela-fable-1-1-nasta-13-19.md` | ~~**Nytt prov visar sex sätt att lägga in material** (Fota, Bilder, Text, Dokument, Länk, ChatGPT). Förslag som på Start (§19): **Fota sidor** och en rad **Fler sätt** med resten.~~ | Bild `repMaterial`: två rader under Material. |
| 20 | ~~**Fable** (först)~~ klar 27 dec (Angela Fable) → `reports/2026-12-27-1030-angela-fable-1-1-nasta-20-27.md` | ~~**AI-bladet säger inte att foton och dokument skickas** (min mening i punkt 17 var för snäv; fotot går till Claude). Ny mening, sv: "Din text skickas till **ElevenLabs** för rösten. Text, foton och dokument skickas till **Claude från Anthropic**. Bara för att göra ljudet och texten." en: "Your text is sent to **ElevenLabs** for the voice. Text, photos and documents are sent to **Claude from Anthropic**. Only to make the audio and the text."~~ | Bild `repAISheet`, sv/en. Oscar läser mot D299 och 5.1.1. |
| 21 | ~~**Fable**~~ klar 27 dec (Angela Fable) → `reports/2026-12-27-1030-angela-fable-1-1-nasta-20-27.md` | ~~**Första startens Nytt prov går inte att fota:** scenen `repMaterialFirst` finns inte ("Okänd skärm"). Lägg till den.~~ | Bild `repMaterialFirst`, sv/en, visar Fota sidor och Fler sätt. |
| 22 | ~~**Schrute**~~ klar 27 dec (Angela Schrute, grön 52095846472; landad av Deangelo) → `reports/2026-12-27-1004-angela-1-1-nasta-22-26.md` | **Hjälpens underlag beskriver gamla Nytt prov:** `docs/HJALP.md` rad 36–38 säger Välj bilder, Skriv text och Lägg till dokument som egna rader. De ligger nu under **Fler sätt** (punkt 19). Rätta stegen och se över resten av avsnittet. Serverns hjälp får det vid Kevins nästa driftsättning. | Orden i filen stämmer med bilden `repMaterial`. |
| 23 | ~~**Fable**~~ klar 27 dec (Angela Fable) → `reports/2026-12-27-1030-angela-fable-1-1-nasta-20-27.md` | ~~**"Fråga om EarMind" i hjälpens fält** är mycket ljusgrå. Samma gråton som hjälptexterna (`LumenColor.secondaryText`), som i Säg-fältet (§24 punkt 3).~~ | Bild `repHelp`: platshållaren läsbar i ljust och mörkt. |
| 24 | ~~**Fable (Beslut: ja, D370)**~~ klar 27 dec (Angela Fable) → `reports/2026-12-27-1030-angela-fable-1-1-nasta-20-27.md` | ~~**Integritet och samtycke** (Inställningar) visar lyssnarlägenas "Innan du börjar … pluggkompis som lyssnar" även för den som bara får sina anteckningar upplästa. Förslag: rubriken **Lyssnarlägena (beta)** ovanför den delen. Samtyckestexten ändras inte.~~ | Bild `repAIPrivacy`: rubriken skiljer de två delarna. |
| 25 | ~~**Fable**~~ klar 27 dec (Angela Fable) → `reports/2026-12-27-1030-angela-fable-1-1-nasta-20-27.md` | ~~**Prova på en kort text** (från hjälpen): raden säger "Räknas som 3 av dina frågor." och när krediterna är slut finns ingen väg vidare. Säg "Kostar krediter." / "Uses credits." och lägg **Fyll på** vid "Inga krediter kvar.", som i punkt 13. Lägg "av dina frågor" i vakten (punkt 16).~~ | Bild `repHelpTry` och `repHelpTryUsedUp` (med butik), sv/en. |
| 26 | ~~**Schrute**~~ klar 27 dec (Angela Schrute, grön 52095846472; landad av Deangelo) → `reports/2026-12-27-1004-angela-1-1-nasta-22-26.md` | **Veckokortets rad räknar i "tecken"** ("16 200 av 20 000 tecken kvar i veckan") medan resten av appen säger krediter (D351). Byt till "krediter kvar i veckan" / "credits left this week". | Bild `repShopWeekly`, sv/en. |
| 27 | ~~**Fable**~~ klar 27 dec (Angela Fable) → `reports/2026-12-27-1030-angela-fable-1-1-nasta-20-27.md` | ~~**Engelskan blandar stavningar:** "Practise", "practise more", "You've practised" mot "Practice" på andra ställen. Amerikansk stavning överallt (practice, practiced).~~ | Ingen träff på `practis` bland de engelska texterna i `Localizable.xcstrings`. |
| 28 | ~~**Fable**~~ klar 28 dec (Angela Fable) → `reports/2026-12-27-1600-angela-fable-1-1-nasta-28-29.md` | ~~**Bildkörning av det som punkt 15 inte tog:** första starten, Inställningar, vändkort och widgetar, samt `rep`-scenerna i mörkt läge och största text.~~ | 17 Pro, sv/en; Kelly granskar och lägger fynd i listan. |
| 29 | ~~**Fable**~~ klar 27 dec (Angela Fable) → `reports/2026-12-27-1600-angela-fable-1-1-nasta-28-29.md` | ~~**Engelskan säger både "year" och "grade" om årskurs:** exemplet i Skriv åt mig säger "for grade 8", väljaren säger "Which year?" och "Year 8". Säg "year 8" i exemplet ("grade" betyder betyg på andra ställen i appen).~~ | Bild `repSayWriteForMe` och engelska texten i `Localizable.xcstrings`. |
| 30 | ~~**Schrute**~~ klar 28 dec (Angela Schrute; grön 52262581605, landad av Deangelo) → `reports/2026-12-28-1004-angela-1-1-nasta-30-37.md` | ~~**Hjälpen beskriver en gammal startsida** (`docs/HJALP.md`, "Säg i AirPods"): tre val, **Spela nu**, **Lägg till fler**, **Mer** och "stycke". Appen har fältet med **Klistra in / Fota / Skriv åt mig**, **Fler sätt**, **Spela i AirPods**, **Ändra** (bladet Uppspelning) och **Lägg till en text till**. Skriv om avsnittet; kopian `hjalp.ts` (Kevins område) följer med.~~ | Varje knappnamn i avsnittet syns i `repSayStart`, `repSayText`, `repSayMore` och `repSayBand`. |
| 31 | ~~**Schrute**~~ klar 28 dec (Angela Schrute; grön 52262581605, landad av Deangelo) → `reports/2026-12-28-1004-angela-1-1-nasta-30-37.md` | ~~**Hjälpen säger att påminnelser inte finns** ("Det här finns inte … Egna påminnelser om att plugga"), men appen har dem (Inställningar › Påminnelser). **Vändkort** nämns inte alls. Rätta raden och lägg till båda.~~ | Fråga-texten mot `repReminderSettings` och `repFlashRow`. |
| 32 | ~~**Schrute**~~ klar 28 dec (Angela Schrute; grön 52262581605, landad av Deangelo) → `reports/2026-12-28-1004-angela-1-1-nasta-30-37.md` | ~~**Hjälpens Krediter saknar välkomstkrediterna och Bjud in** (2 000 när en kompis spelat sin första text), som butiken visar. Ta siffrorna ur koden/servern, inga gissningar.~~ | Texten mot `repShop` och `repShopWelcome`. |
| 33 | ~~**Schrute**~~ klar 28 dec (Angela Schrute; grön 52262581605, landad av Deangelo) → `reports/2026-12-28-1004-angela-1-1-nasta-30-37.md` | ~~**Vakt för hjälpen:** ett test som faller när ett fetstilt knappnamn i `docs/HJALP.md`, eller det engelska inom parentes, inte finns i `Localizable.xcstrings` (rubriker och undantag listas i testet).~~ | Testet faller på dagens "Spela nu"-avsnitt före punkt 30 och är grönt efter. |
| 34 | ~~**Schrute**~~ klar 28 dec (Angela Schrute; grön 52262581605, landad av Deangelo) → `reports/2026-12-28-1004-angela-1-1-nasta-30-37.md` | ~~**"Ett prov ≈ 6 000 krediter" kan vara för lågt:** appen räknar 800 per fråga som utgångsläge och Nytt prov står på 12 frågor (9 600). Raden "cirka 3 prov" på veckokortet bygger på 6 000. Mät mot serverns riktiga kostnad (utan ElevenLabs) och rätta siffran eller säg hur många frågor den gäller.~~ | Test som binder `creditsPerExam` till samma räkning; underlaget i rapporten. |
| 35 | ~~**Fable**~~ klar 28 dec (Angela Fable) → `reports/2026-12-28-1245-angela-fable-1-1-nasta-35-36.md` | ~~**Största text: ord bryts mitt i** ("Provda-tum", "Chang e", "Lanseringsra-batt") och märket "Bäst värde" trycker ihop paketraden. Vid tillgänglighetsstorlekar: etikett över värde eller märke i Publicera, Skolans prov och butiken.~~ | Bild `repPublish`, `repSchools`, `repShop`, `repShopLaunch` i största text, sv/en; standardtext oförändrad. |
| 36 | ~~**Fable**~~ klar 28 dec (Angela Fable) → `reports/2026-12-28-1245-angela-fable-1-1-nasta-35-36.md` | ~~**Största text: Klart-bladets Öva-knapp hamnar utanför bilden.** Fäst knappen i botten så att listan skrollar ovanför.~~ | Bild `repSummary` i största text: knappen syns. |
| 37 | ~~**Schrute**~~ klar 28 dec (Angela Schrute; grön 52262581605, landad av Deangelo) → `reports/2026-12-28-1004-angela-1-1-nasta-30-37.md` | ~~**Största text klipper widgetarna** ("Biolo…", "Fort-sätt"). Sätt ett tak på textstorleken i widgetarna eller visa färre rader.~~ | Bild `widgetPractice` i största text: provets namn och knappen går att läsa. |
| 38 | ~~**Schrute**~~ klar 28 dec (Angela Schrute; grön 52327227114, landad av Deangelo) → `reports/2026-12-28-1634-angela-1-1-nasta-38-45.md` | ~~**"Data och integritet" nämner inte Säg i AirPods:** bladet säger att frågor och svar går till röstleverantören och material till AI-leverantören för frågorna. Egen text i Säg går också till rösten, och **Skriv åt mig** / **Sammanfatta** till AI:n. Lägg till det, sv/en; stäm av med sidans integritetstext.~~ | Texten täcker de tre vägarna; bild `fsReadMore`. |
| 39 | ~~**Schrute**~~ klar 28 dec (Angela Schrute; grön 52327227114, landad av Deangelo) → `reports/2026-12-28-1634-angela-1-1-nasta-38-45.md` | ~~**Hjälpen talar om "ett nytt konto" och "ditt konto"** (Krediter, Dela), men appen säger "Du behöver inte skapa något konto". Skriv så att en ny elev inte letar efter en inloggning.~~ | `docs/HJALP.md` mot `DataPrivacySheet`; `K33HelpNamesTests` grönt. |
| 40 | ~~**Schrute**~~ klar 28 dec (Angela Schrute; grön 52327227114, landad av Deangelo) → `reports/2026-12-28-1634-angela-1-1-nasta-38-45.md` | ~~**Inställningar bryter ord mitt i vid största text** ("Stan-dard", "upp-läsning"): etikett över värde, som `LabelOverValue`. Scenen `settingsAdvanced` ger samma bild som `settings`: skrolla den till Avancerat.~~ | Bilder `settings`, `settingsAdvanced` i största text. |
| 41 | ~~**Schrute**~~ klar 28 dec (Angela Schrute; grön 52327227114, landad av Deangelo) → `reports/2026-12-28-1634-angela-1-1-nasta-38-45.md` | ~~**Punkt 37 är inte sedd i bild.** Kör `widgetPractice` i största text efter taket.~~ | Bild: "Biologiprovet" och knappen bryts inte; minsta widgeten med. |
| 42 | ~~**Fable**~~ klar 28 dec (Angela Fable) → `reports/2026-12-28-2050-angela-fable-1-1-nasta-42-44.md` | ~~**Starta prov ser avstängd ut** så fort det står text i fältet (tonad knapp). Ge den en tydlig sekundär stil som ser tryckbar ut.~~ | Bild `repSayText`, ljust/mörkt. |
| 43 | ~~**Fable**~~ klar 28 dec (Angela Fable) → `reports/2026-12-28-2050-angela-fable-1-1-nasta-42-44.md` | ~~**"Lägg till en text till" står över Skriv, Spela in och Video** i bandet. Rubrik som stämmer ("Lägg till mer"); hjälpen följer med (vakten faller annars).~~ | Bild `repSayLater`, sv/en; `K33HelpNamesTests`. |
| 44 | ~~**Fable**~~ klar 28 dec (Angela Fable) → `reports/2026-12-28-2050-angela-fable-1-1-nasta-42-44.md` | ~~**Skolans prov delar ord i korten vid största text** ("Biolo-gi" under Kommande prov). Titel över detaljerna, hela bredden.~~ | Bild `repSchools` i största text, skrollad till korten. |
| 45 | ~~**Schrute**~~ klar 28 dec (Angela Schrute; grön 52327227114, landad av Deangelo) → `reports/2026-12-28-1634-angela-1-1-nasta-38-45.md` | ~~**En ny elevs första prov får inte plats som butiken lovar:** 5 000 välkomstkrediter (+1 500 i månaden) är mindre än serverns övre gräns för 12 frågor (7 704), så eleven får förslag om färre; bredvid står "Ett prov ≈ 6 000". Val: färre frågor som förval för nya, annan gräns eller mer i välkomst.~~ | Ett nytt konto får det förval det erbjuds, utan nej-ruta. |
| 46 | ~~**Schrute**~~ klar 29 dec (Angela Schrute; grön 52497441858, landad av Deangelo) → `reports/2026-12-29-1003-angela-1-1-nasta-46-50.md` | ~~**Appen talar fortfarande om konto:** AI-bladet "sparas på ditt konto" (`AIDisclosure.saved`) och dela-raden "De behöver ett gratis EarMind-konto" (`DrillView`). En ny elev har fått veta att inget konto behövs. Skriv om båda.~~ | Bild `repAISheet` och delningen; sv/en. |
| 47 | ~~**Schrute**~~ klar 29 dec (Angela Schrute; grön 52497441858, landad av Deangelo) → `reports/2026-12-29-1003-angela-1-1-nasta-46-50.md` | ~~**Vakt för ordet konto:** ett test som faller när en ny text i appen säger "konto" utanför Apple-konto, Radera konto och en listad undantagsrad.~~ | Testet faller på dagens två rader före 46. |
| 48 | ~~**Schrute**~~ klar 29 dec (Angela Schrute; grön 52497441858, landad av Deangelo) → `reports/2026-12-29-1003-angela-1-1-nasta-46-50.md` | ~~**Hjälpen "Varför det blev färre frågor" nämner inte krediterna:** sedan D371 föreslår appen det antal som ryms i saldot. Skriv det, utan att lova ett visst antal.~~ | `docs/HJALP.md`; `K33HelpNamesTests` grönt. |
| 49 | ~~**Schrute**~~ klar 29 dec (Angela Schrute; grön 52497441858, landad av Deangelo) → `reports/2026-12-29-1003-angela-1-1-nasta-46-50.md` | ~~**Krediter skrivs på två sätt:** "2,0k krediter. Du har 1,5k" i Nytt prov, "1 236" och "120 krediter" på andra håll. Hela tal i meningar; kort form bara där det inte ryms.~~ | Bild `repNewNoRoom` och `repUnstarted`; test på texten. |
| 50 | ~~**Schrute**~~ klar 29 dec (Angela Schrute; grön 52497441858, landad av Deangelo) → `reports/2026-12-29-1003-angela-1-1-nasta-46-50.md` | ~~**Minsta widgeten utan prov klipper rubriken** ("Inget att öva…"), också i vanlig text.~~ | Bild `widgetPractice`: hela rubriken i 148 × 148, sv/en. |
| 51 | ~~**Fable**~~ klar 29 dec (Angela Fable) → `reports/2026-12-29-1135-angela-fable-1-1-nasta-51-52.md` | ~~**Skolans prov utan prov ger ingen väg vidare:** texten säger "Publicera ditt nästa prov", men enda knappen är Hämta igen. Lägg en knapp eller säg var man publicerar.~~ | Bild `repSchoolsEmpty`. |
| 52 | ~~**Fable**~~ klar 29 dec (Angela Fable) → `reports/2026-12-29-1135-angela-fable-1-1-nasta-51-52.md` | ~~**Välj skola säger "Sök på orten" två gånger** när inget hittas (rutan och raden under). Ta bort raden då.~~ | Bild `repSchoolSearchNone`. |
| 53 | ~~**Fable**~~ klar 29 dec (Angela Fable) → `reports/2026-12-29-2120-angela-fable-1-1-nasta-53-61.md` | ~~**Siffran i "3 frågor" är kapad upptill** under provets rubrik medan ljudet görs (också "1 fråga"), redan i vanlig textstorlek.~~ | Bild `repNumbers` och `repSoundMaking`, minsta, vanlig och största text. |
| 54 | ~~**Schrute**~~ klar 29 dec (Angela Schrute; grön 52558992484, landad av Deangelo) → `reports/2026-12-29-1705-angela-1-1-nasta-54-60.md` | ~~**Hjälpen nämner inte "Kolla texten"** efter Fota: prickade rader var svåra att läsa, man rättar och spelar. En ny elevs första foto går den vägen.~~ | `docs/HJALP.md`; `K33HelpNamesTests` grönt. |
| 55 | ~~**Fable**~~ klar 29 dec (Angela Fable) → `reports/2026-12-29-2120-angela-fable-1-1-nasta-53-61.md` | ~~**VoiceOver får inte veta när ljudet är klart:** `DrillView` har ingen annonsering, knappen går tyst från "Gör ljudet …" till Starta prov.~~ | Annonsering när första frågan är klar; test på texten. |
| 56 | ~~**Schrute**~~ klar 29 dec (Angela Schrute; grön 52558992484, landad av Deangelo) → `reports/2026-12-29-1705-angela-1-1-nasta-54-60.md` | ~~**Hjälpen säger inget om VoiceOver:** i spelaren finns åtgärderna Långt svar, Kort svar och Paus. Skriv hur man når dem.~~ | `docs/HJALP.md` mot `RepetitionPlayerView`. |
| 57 | ~~**Fable**~~ klar 29 dec (Angela Fable) → `reports/2026-12-29-2120-angela-fable-1-1-nasta-53-61.md` | ~~**VoiceOver får inte veta hur publicering och skolsökning gick** (`PublishViews` annonserar inget): fel, "Ingen skola heter så" och lyckad publicering.~~ | Annonseringar; test på texterna. |
| 58 | ~~**Schrute**~~ klar 29 dec (Angela Schrute; grön 52558992484, landad av Deangelo) → `reports/2026-12-29-1705-angela-1-1-nasta-54-60.md` | ~~**Hjälpen nämner inte widgetarna** (Fortsätt öva och Säg i AirPods). Vad de gör och hur man lägger till dem.~~ | `docs/HJALP.md` mot `PracticeWidget`. |
| 59 | ~~**Fable**~~ klar 29 dec (Angela Fable) → `reports/2026-12-29-2120-angela-fable-1-1-nasta-53-61.md` | ~~**Läsa upp texten:** foten säger "Tryck på en mening för att börja där", men med VoiceOver är texten ett enda stycke. Ge åtgärder per stycke, eller visa inte raden när VoiceOver är på.~~ | Kod och test: vad VoiceOver får. |
| 60 | ~~**Schrute**~~ klar 29 dec (Angela Schrute; grön 52558992484, landad av Deangelo) → `reports/2026-12-29-1705-angela-1-1-nasta-54-60.md` | ~~**Dela-raden är aldrig sedd i bild** (ligger under kanten i `repList`). Lägg en bildscen som skrollar dit.~~ | Bild sv/en med hela raden. |
| 61 | ~~**Fable**~~ klar 29 dec (Angela Fable) → `reports/2026-12-29-2120-angela-fable-1-1-nasta-53-61.md` | ~~**AI-bladets rad om vad som sparas har en personikon**, som läses som ett konto. Byt till en neutral (t.ex. moln eller låda).~~ | Bild `repAISheet`. |
| 62 | ~~**Schrute**~~ klar 30 dec (Angela Schrute; grön 52729199921, landad av Deangelo) → `reports/2026-12-30-1005-angela-1-1-nasta-62-69.md` | ~~**Kamerafrågan säger emot hjälpen:** "Bilden skickas en gång till EarMinds server … eller texten som läses upp", men Fota i Säg läser texten på telefonen (`NoteScan`). I Nytt prov skickas den. Säg båda, sv/en (`InfoPlist.xcstrings`, `Info.plist`).~~ | Texten mot `NoteViews` och `NewDrillView`; test på båda språken. |
| 63 | ~~**Schrute**~~ klar 30 dec (Angela Schrute; grön 52729199921, landad av Deangelo) → `reports/2026-12-30-1005-angela-1-1-nasta-62-69.md` | ~~**Hjälpen nämner bara en widget:** appen har också Nästa prov (dagar kvar, Förhör mig).~~ | `docs/HJALP.md`; test att varje widget i `LumenControls.swift` står med i hjälpen. |
| 64 | ~~**Schrute**~~ klar 30 dec (Angela Schrute; grön 52729199921, landad av Deangelo) → `reports/2026-12-30-1005-angela-1-1-nasta-62-69.md` | ~~**Kameran stängs tyst vid fel:** `PageScanner` anropar `onCancel` när skanningen misslyckas. Säg vad som hände och vad eleven kan göra.~~ | Test på felvägen; texten sv/en. |
| 65 | ~~**Schrute**~~ klar 30 dec (Angela Schrute; grön 52729199921, landad av Deangelo) → `reports/2026-12-30-1005-angela-1-1-nasta-62-69.md` | ~~**Widgeten Nästa prov är aldrig sedd i bild.** Lägg en scen, minsta och mellan, vanlig och största text; rätta det som klipps.~~ | Bilder sv/en. |
| 66 | ~~**Fable**~~ klar 30 dec (Angela Fable) → `reports/2026-12-30-1020-angela-fable-1-1-nasta-66-67.md` | ~~**Två Fota på samma gång** när en fil saknar text: länken "Fota sidorna" och knappen Fota under. Visa en.~~ | Bild `repSayNoText`. |
| 67 | ~~**Fable**~~ klar 30 dec (Angela Fable) → `reports/2026-12-30-1020-angela-fable-1-1-nasta-66-67.md` | ~~**Dela är grå utan att säga varför** för VoiceOver, och utan nät sägs det inte alls. Ge knappen en ledtråd och en rad utan nät.~~ | Kod och test på texterna; bild utan nät. |
| 68 | ~~**Schrute**~~ klar 30 dec (Angela Schrute; grön 52729199921, landad av Deangelo) → `reports/2026-12-30-1005-angela-1-1-nasta-62-69.md` | ~~**Hjälpens VoiceOver-avsnitt saknar "Börja vid del N"** (punkt 59).~~ | `docs/HJALP.md` mot `DrillView`; `K33HelpNamesTests` grönt. |
| 69 | ~~**Schrute**~~ klar 30 dec (Angela Schrute; grön 52729199921, landad av Deangelo) → `reports/2026-12-30-1005-angela-1-1-nasta-62-69.md` | ~~**`tools/l10n/sync.py` tar bort nyckeln `%@k`** ur `Localizable.xcstrings` vid varje körning (Fables rapport); en som missar att lägga tillbaka den tappar texten.~~ | En körning utan ändringar ger tom diff. |
| 70 | ~~**Schrute**~~ klar 30 dec (Angela Schrute; grön 52807470382, landad av Deangelo) → `reports/2026-12-30-1735-angela-1-1-nasta-70-71-74.md` | ~~**Lång text skriven eller inklistrad i fältet kapas inte:** 40 000-taket gäller fil, delning och Skriv åt mig, men inte fältet, och servern nekar längre text. Skriv testet först; stämmer det: kapa och säg det (`SayText.cutLine`).~~ | Test med 40 001 tecken i fältet: samma rad som för en fil, ingen nej-ruta från servern. |
| 71 | ~~**Schrute**~~ klar 30 dec (Angela Schrute; grön 52807470382, landad av Deangelo) → `reports/2026-12-30-1735-angela-1-1-nasta-70-71-74.md` | ~~**Vakt för butikstexterna:** knappnamnen i `docs/appstore/whats-new.md` "What to Test" sa länge **Spela nu** och "eller fota en sida". Ett test som faller när ett namn där inte finns i appen.~~ | Testet listar namnen; grönt mot dagens text. |
| 72 | ~~**Fable**~~ klar 30 dec (Angela Fable) → `reports/2026-12-30-2200-angela-fable-1-1-nasta-72.md` | ~~**App Store-bilderna visar den gamla appen** (`docs/appstore/sv`, `en`, 10 dec: tre val, Spela nu, mörkt kort). Gör rena bildscener för nio nya: Start, text i fältet, Fota och Kolla texten, spelaren, bandet, Om en timme, frågor, spelat prov, butiken. Engelska scener med engelska prov. Kelly sätter rubrikerna och bygger bilderna.~~ | Scenerna i sv/en utan testdata som inte hör dit. |
| 73 | ~~**Fable**~~ klar 30 dec (Angela Fable) → `reports/2026-12-30-1920-angela-fable-1-1-nasta-73.md` | ~~**Utan nät sägs samma sak två gånger** på provet: rutan överst och raden "Delas när du är uppkopplad." under frågorna. Behåll rutan.~~ | Bild `repExamOffline`, skrollad till raden. |
| 74 | ~~**Schrute**~~ klar 30 dec (Angela Schrute; grön 52807470382, landad av Deangelo) → `reports/2026-12-30-1735-angela-1-1-nasta-70-71-74.md` | ~~**Widgeten Nästa prov hör till Fler lägen:** den ser inte elevens vanliga prov, säger "Har du prov snart?" och **Förhör mig** utan prov startar mikrofonläget (`quizFromShortcut`). Val: dölj den i 1.1, låt den visa vanliga prov, eller behåll.~~ | Beslut i `DECISIONS.md`. |
| 75 | ~~**Schrute**~~ klar 31 dec (Angela Schrute; grön 52940584813, landad av Deangelo) → `reports/2026-12-31-1010-angela-1-1-nasta-75-77-78-79.md` | ~~**Text som kapas utan att det sägs:** "Skriv text" i Nytt prov skickar bara de första 40 000 tecknen, och en delning från en annan app kapas i tillägget. Visa `SayText.cutLine` på båda (ur Schrutes rapport 30 dec).~~ | Test med 40 001 tecken på båda vägarna: raden syns. |
| 76 | ~~**Fable**~~ klar 31 dec (Angela Fable) → `reports/2026-12-31-1100-angela-fable-1-1-nasta-76-80.md` | ~~**Vändkorten vid största text:** räknaren "1 of 3" bryts till en bokstav per rad och "Didn't know" kapas ("Didn't k…"). Räknaren på egen rad; de två knapparna under varandra.~~ | Bild `flipCards` och `flipCardsBack` vid största text, sv/en: inget kapat. |
| 77 | ~~**Schrute**~~ struken 31 dec: går inte att nå i 1.1 (bara bildscenen `first`; första starten är Välkommen → Start, D354) → `reports/2026-12-31-1010-angela-1-1-nasta-75-77-78-79.md` | ~~**Skärmen "Ask anything" (scen `first`) vid största text:** rubriken ligger bakom Fortsätt. Gör sidan skrollbar med knappen underst. Går skärmen inte att nå i 1.1: säg det och stryk.~~ | Bild `first` vid största text: rubrik, text och knapp syns eller går att skrolla till. |
| 78 | ~~**Schrute**~~ klar 31 dec (Angela Schrute; grön 52940584813, landad av Deangelo) → `reports/2026-12-31-1010-angela-1-1-nasta-75-77-78-79.md` | ~~**Inskannad pdf läses på telefonen** (Oscars H1, D377): delad eller via Bifoga fil, via Kolla texten, inte `/exam read`; ger telefonen ingen text sägs det och Fota erbjuds.~~ | Test att `/exam read` inte anropas. |
| 79 | ~~**Schrute**~~ klar 31 dec (Angela Schrute; grön 52940584813, landad av Deangelo) → `reports/2026-12-31-1010-angela-1-1-nasta-75-77-78-79.md` | ~~**`StartQuizIntent` ur Genvägar i 1.1** (Oscars L3, D377), som widgeten (D373).~~ | `isDiscoverable` är falskt. |
| 80 | ~~**Fable**~~ klar 31 dec (Angela Fable, Kelly §46) → `reports/2026-12-31-1100-angela-fable-1-1-nasta-76-80.md` (fel, D377 L6) | **Oscars tre fynd från 25 dec** (`reports/qa/2026-12-25-1048-oscar-d365-d366-vyer.md`): "läses av servern" efter avkortning och Försök igen, gammal stegknapp efter Skriv åt mig, kompakta spelaren. Kontrollera och rätta det som står kvar. | Rapport per fynd: rättat, eller borta redan. |
| 81 | ~~**Schrute**~~ klar 31 dec (Angela Schrute; grön 52978329770, landad av Deangelo) → `reports/2026-12-31-1510-angela-1-1-nasta-81-83.md` | ~~**`AIDisclosureText.body`** blir. Sv: "Texter, frågor och svar läses upp av **ElevenLabs**. Skriv åt mig, Sammanfatta, Komprimera, provfrågor, Mina svar och hjälpchatten görs av **Claude från Anthropic**. Claude får texten, och för provfrågor även foton och dokument du lägger till. Allt skickas bara för att göra det du ber om." En: "Texts, questions and answers are read aloud by **ElevenLabs**. Write it for me, Summarize, Compress, quiz questions, My answers and the help chat are done by **Claude from Anthropic**. Claude gets the text, and for quiz questions also the photos and documents you add. Everything is sent only to do what you ask."~~ | Bild av Inställningar › AI-texten, sv/en; samtyckestesterna gröna. |
| 82 | ~~**Schrute**~~ klar 31 dec (Angela Schrute; grön 52978329770, landad av Deangelo) → `reports/2026-12-31-1510-angela-1-1-nasta-81-83.md` | ~~**Data och integritet namnger företagen** (`DataPrivacySheet`, "Det här skickas"). Byt "vår AI-leverantör" mot "Claude från Anthropic" och "vår röstleverantör" mot "ElevenLabs" (en: "Claude from Anthropic", "ElevenLabs"). Ny rad sv: "Hjälpchatten och Mina svar skickar det du skriver till Claude från Anthropic. Säger du något till Mina svar skriver telefonen ut det, och bara texten skickas." En: "The help chat and My answers send what you write to Claude from Anthropic. If you say something to My answers, your phone turns it into text, and only the text is sent." Stämmer någon mening inte med koden: säg det, ändra inte på känn.~~ | Bild av bladet, sv/en; inga "leverantör" kvar. |
| 83 | ~~**Schrute**~~ klar 31 dec (Angela Schrute; grön 52978329770, landad av Deangelo) → `reports/2026-12-31-1510-angela-1-1-nasta-81-83.md` | ~~**Kontrollerna vid största text:** den snurrande symbolen går in över texten på första raden (ur Schrutes rapport för punkt 18, sett i bild).~~ | Bild `repControls` vid största text: inget överlapp. |
| 84 | ~~**Schrute**~~ klar 31 dec med egen rad ("Filen har för många sidor. EarMind läser de första 40."), Kelly granskar ordet → `reports/2026-12-31-1510-angela-1-1-nasta-81-83.md` (fel, Deangelos ja 31 dec) | **Skannad pdf över 40 sidor:** resten läses inte, utan att det sägs. Rad i Kolla texten, sv: "Pdf:en har fler än 40 sidor. EarMind tar med de första 40." En: "The PDF has more than 40 pages. EarMind keeps the first 40." | Test med 41 sidor: raden syns. |

**Väntar, tas inte ur listan:** första ljudets fördröjning (Schrute bygger först om Toby mäter över 5 s efter Kevins
driftsättning), rubrikens kapade "V" i bandet (kräver Xcode) och alla telefonprov.

---

**Målet (D335):** en elev lägger in sina anteckningar och lyssnar på dem i örat inom 30 sekunder, utan att läsa något.

**Underlag:**
- Bildkörningar från `next` (commit e16f9376), sv och en, ljust och mörkt. Det är simulatorbilder, ingen telefon.
  - iPhone 17 Pro, 42 skärmar: körning 49113197638, grenen `kelly/screens-d335-17pro`.
  - iPhone SE, 7 skärmar: körning 49113199588, grenen `kelly/screens-d335-se`.
- Skisser: `bilder/genomgang/<id>.png` (ljust | mörkt). Källan är `_src/genomgang.html` + `genomgang.js`, rendera med
  `node docs/design/_src/genomgang-render.js`. **Skisser, inget byggt.**

Allt följer SYSTEM.md §0 (Apple-stil: en fylld knapp, systemets delar, inga tonade rutor) och sag-enkelt.md (inga
tekniska ord). Där den här filen säger något annat än sag-enkelt.md och lasa.md gäller den här filen.

**Vem gör vad:**
- **Angela Fable** gör Säg-skärmen och spelaren (punkt 2–6), och sedan resten i ordning.
- **Angela Schrute** gör det som är kärna: en gemensam spelare för all uppläsning (punkt 5) och första starten (punkt 1).
- **Deangelo/Aron** beslutar det som är märkt **Beslut**.

---

## 0. Rättas på main före 1.0 (D313, en rad)
I `WelcomeView.swift` rad 76 står "Starta prov och Säg i AirPods använder aldrig mikrofonen". Det är samma fel som
Oscars S3 i App Store-texten: Säg har Spela in. Byt till:
- sv: "Fotona och texten skickas en gång för att göra frågorna och sparas inte. Starta prov använder aldrig
  mikrofonen. Säg i AirPods använder den bara när du trycker Spela in. Att fråga högt gör det, när du har sagt ja på
  nästa skärm."
- en: "The photos and the text are sent once to make the questions and aren't saved. Start quiz never uses the
  microphone. Say in AirPods uses it only when you tap Record. Asking out loud does, after you say yes on the next
  screen."

I 1.1 ersätts raden av punkt 1. **Angela Schrute gör punkt 0** (filen är hennes, 13 dec 15:06).

---

## Prioritetsordningen

Varje punkt säger **vad**, **varför** (vad eleven slipper läsa eller trycka), **exakt hur** och **orden sv/en**.

### 1. Första starten: en skärm, sedan Start (`valkommen.png`) – **Beslut** (ändrar A166)
**I dag:**
- Välkommen har tre rader om provfrågor och om att fråga högt.
- Sedan kommer **"Innan du börjar"**: lyssnarlägenas samtycke, cirka 140 ord om ElevenLabs, Claude och mikrofonen.
- Först därefter kommer man till Start. En ny elev måste läsa två skärmar innan något låter.

**Förslaget:**
- Bara **Välkommen → Start**. Lyssnarlägenas samtycke kommer när ett lyssnande läge startas första gången, som A94
  sa ("aldrig i första starten").
- Bladet om tredjeparts-AI (D299) visas som i dag före första uppläsningen med AI-röst. Det krävs (5.1.1) och ändras inte.
- Välkommen:
  - Appikonen 92 × 92 och rubriken "Välkommen till EarMind" (`.largeTitle.bold()`, centrerad).
  - Tre rader med symbol (30 pt, accentfärg) och **bara en fetstilt rad**, utan meningar under.
  - Fotnoten och **Fortsätt** som i dag.

| Rad | Symbol | Svenska | English |
|---|---|---|---|
| 1 | `doc.on.clipboard` | Klistra in eller fota dina anteckningar | Paste or snap your notes |
| 2 | `waveform` | Lyssna på dem i dina AirPods | Listen to them in your AirPods |
| 3 | `checkmark.circle` | Gör ett prov av dem och bli förhörd | Turn them into a quiz and get tested |
| Fotnot | – | Foton sparas inte. Mikrofonen används bara när du spelar in. Läs mer | Photos aren't saved. The microphone is only used when you record. Read more |

"Läs mer" öppnar samma text som i dag (integritet). Fotnoten är sann både för Spela in och för proven.

### 2. Start: fältet för anteckningarna ligger öppet (`start-tom.png`)
**I dag:**
- Rubriken följs av Arons mening i grått (3 rader).
- Sedan kommer tre stora kort med två raders förklaring var.
- Fältet syns först efter ett tryck på "Skriv eller klistra in". Fota ligger som en liten länk inne i kortet.

**Förslaget:**
- **Ta bort den grå meningen under rubriken.** Rubriken "Vad vill du höra i örat?" står kvar (stor titel).
- **Fältet ligger öppet direkt under rubriken**, i ett kort med systemets kortfärg (`secondarySystemGroupedBackground`)
  och hörnradien 22.
  - Platshållaren är "Skriv eller klistra in dina anteckningar". Fältet är minst 104 pt högt.
  - Ett tryck i fältet tar fram tangentbordet.
- **Tre tonade knappar under fältet** (`.bordered`, `.capsule`, höjd 36, `.subheadline.weight(.semibold)`, symbol
  17 pt), i den här ordningen:
  1. **Klistra in**: systemets `PasteButton`. Den frågar inte om lov att klistra in, så ett tryck räcker.
  2. **Fota**: dokumentskannern, och sedan Kolla texten som i dag (punkt 8).
  3. **Skriv åt mig**: bladet som i dag. Den byts mot **Sammanfatta** när texten är minst 160 tecken.
- **Spela in** och **Bifoga en video** blir två vanliga rader i en lista under kortet, med symbolen i en ruta med
  accentfärg och en rad undertext.
- **Senaste** (chips) och proven ligger kvar under, som i dag.
- **Krediterna syns inte på Start** (kapseln "1,2k krediter kvar" tas bort). Kostnaden står vid knappen (punkt 3).
  Kapseln kommer tillbaka bara när krediterna inte räcker till texten i fältet, och då i orange text: "Krediterna räcker
  inte · Fyll på".
- **Nedre verktygsraden** (Nytt prov): "Öppna länk" flyttas in i en ⋯-meny uppe till vänster. Hela raden göms medan
  fältet har text eller tangentbordet är uppe. I dag ligger den över kortets nedre del (se SE-bilden `repSayMore`).

| Ställe | Svenska | English |
|---|---|---|
| Platshållare | Skriv eller klistra in dina anteckningar | Type or paste your notes |
| Knappar | Klistra in · Fota · Skriv åt mig · Sammanfatta | Paste · Snap · Write it for me · Summarize |
| Rad 1 | Spela in · Din egen röst, gratis. | Record · Your own voice, free. |
| Rad 2 | Bifoga en video · Ljudet spelas i dina AirPods. | Attach a video · The sound plays in your AirPods. |
| Kapseln när det inte räcker | Krediterna räcker inte · Fyll på | Not enough credits · Top up |
| Menyn | Öppna länk | Open link |

### 3. Med text: en knapp och en rad (`start-text.png`)
**I dag:**
- Kortet är **svart även i ljust läge**, och texten står i **skrivmaskinsstil** (monospace). Båda är svårare att läsa än
  appens vanliga text, och de skiljer sig från resten av appen.
- Under texten står "När?" med tre val och "Hur länge?" med fem val, alltså åtta knappar innan man når Spela nu.
- SE-bilden visar redan den kortare formen "Nu · En gång · Ändra". **Den ska gälla på alla storlekar.**

**Förslaget:**
- **Kortet följer systemet:** vitt i ljust läge, #1C1C1E i mörkt. Inget eget svart kort.
- **Texten i SF Pro `.body`** (17), inte monospace. Fältet visar högst 6 rader och tonar ut med "…". Ett tryck öppnar
  hela texten. Uppe till höger finns ✕ för att rensa (24 pt, `xmark.circle.fill`, `.secondary`).
- **Huvudknappen:** "▶ Spela i AirPods", full bredd, höjd 56, `.borderedProminent`, `.title3.weight(.semibold)`.
  Det är skärmens enda fyllda knapp.
- **En rad under knappen** (`.subheadline`, `.secondary`, centrerad): vad som händer och vad det kostar, och sist
  **Ändra** i accentfärg. Ändra öppnar bladet i punkt 4.
  - Förval: "Nu, en gång · Astrid · 120 krediter · Ändra". **Rösten står alltid i raden** (Fable 13 dec): man ser
    vem som läser utan att leta, och Ändra leder dit. Ett tryck på röstnamnet öppnar röstlistan direkt.
  - Med telefonens röst: "Nu, en gång · Gratis · Ändra".
  - Med ändrade val: "Om en timme, i en kvart · Gustav · 120 krediter · Ändra".
- **Har texten en sparad plats** (Schrute 13 dec, kärnan har `resumePoint`) heter knappen **▶ Fortsätt** och raden
  "Mening 7 av 12 · Börja om". Börja om är en textknapp i accentfärg. Spela skriver aldrig över platsen utan att man
  valt Börja om.
- **Knappens text följer valen** (Ke99/Ke103): "Spela i AirPods" (nu), "Spela om en timme", "Spela 07:00",
  "Spela i morgon 07:00".
- **+ Lägg till fler** blir en textknapp under raden (`.subheadline`), som i dag.
- Raden ovanför tangentbordet ("Spela nu · 120 krediter" och Klar) står kvar som i dag. Den fungerar.

| Ställe | Svenska | English |
|---|---|---|
| Knappen | Spela i AirPods · Spela om en timme · Spela 07:00 · Spela i morgon 07:00 | Play in AirPods · Play in an hour · Play at 7:00 AM · Play tomorrow at 7:00 AM |
| Raden | Nu, en gång · 120 krediter · Ändra | Now, once · 120 credits · Change |
| … gratis | Nu, en gång · Gratis · Ändra | Now, once · Free · Change |
| … ändrad | Om en timme, i en kvart · Gustav · 120 krediter · Ändra | In an hour, for 15 minutes · Gustav · 120 credits · Change |

### 4. Ändra: allt annat i ett blad (`andra.png`)
Ett halvblad (`.presentationDetents([.medium, .large])`) med rubriken **Uppspelning** och **Klar** uppe till höger:
- **När?:** segment Nu · Om en timme · Välj tid… (hjulet som i dag).
- **Hur länge?:** en rad med en `Menu`: En gång, I en kvart, I en timme, Tills jag stoppar, Välj längd… Fem knappar
  blir en rad.
- **Röst:** en rad som öppnar röstlistan (som i dag `repSayVoices`).
- **Hastighet:** en rad med en `Menu`: 0,75× · 1,0× · 1,25× · 1,5×.
- **Fotnot:** "Upprepningar kostar inget. En ny röst blir nytt ljud."
- "Hur ska det låta?", Stycken och Egna kommandon (Mer i dag) ligger under en sektion **Mer** längst ner i bladet.

| Svenska | English |
|---|---|
| Uppspelning · Klar | Playback · Done |
| När? · Nu · Om en timme · Välj tid… | When? · Now · In an hour · Pick a time… |
| Hur länge? · En gång · I en kvart · I en timme · Tills jag stoppar · Välj längd… | How long? · Once · For 15 minutes · For an hour · Until I stop · Pick a length… |
| Röst · Hastighet | Voice · Speed |
| Upprepningar kostar inget. En ny röst blir nytt ljud. | Repeats are free. A new voice makes new sound. |

### 5. En spelare för all uppläsning (`spelare.png`, `spelare-paus.png`, `slut.png`) – Fable vyn, Schrute kärnan
**I dag finns två olika spelare för samma sak:**
- **Säg-spelaren:**
  - Överst Avsluta, en titel och en pil.
  - Raden "● Spelar i AirPods · Varv 3 · 6:57 kvar av 10 min" och en tjock svart linje.
  - Texten i grå skrivmaskinsstil.
- **Läs upp texten-spelaren:**
  - Överst Avsluta och provets namn.
  - "Mening 6 av 11" och rubriken, en tunnare linje.
  - Texten i SF Pro med den lästa meningen markerad. **Den här är bättre.**

**Förslaget är en enda spelare.** Den används för Säg, Läs upp texten och fotade anteckningar. Uppifrån:
1. **Greppet** (blad i full höjd) och en rad i tre delar (64 · fyllnad · 64):
   - Vänster: `chevron.down` (26 pt). Den gömmer spelaren och ljudet fortsätter. VoiceOver: "Göm spelaren".
   - Mitten: titeln (`.headline`, en rad) och under den läget (`.footnote`, `.secondary`): "Spelar i AirPods" /
     "Pausad" / "Klart".
   - Höger: **Stoppa** (textknapp, accentfärg). Ordet är detsamma som på spelkortet. Proven behåller Avsluta (D142).
2. **En tunn linje**, 4 pt, i accentfärg på `fill`, 24 pt från kanterna.
   - Under den, `.footnote` `.secondary` med siffror i fast bredd: vänster "Mening 3 av 4" (med band: "Klipp 2 av 3",
     med upprepning: "Varv 3"), höger "0:21 kvar".
3. **Texten:**
   - SF Pro `.title3` (20), radavstånd 1,4, 24 pt marginal. Rubriker `.title3.bold()`.
   - Lästa meningar har `.primary` med 55 % opacitet. Kommande har `.secondary`.
   - **Meningen som läses** är `.primary` och halvfet, på accentfärgen med 12 % opacitet (hörn 6).
   - Texten rullar själv så att meningen som läses står ungefär en tredjedel ned. Ett tryck på en mening börjar där.
   - **Ingen monospace någonstans.**
4. **Knapparna:** ◀◀ 34 · ❚❚/▶ 64 · ▶▶ 34 pt, 46 pt mellan.
   - VoiceOver: "Förra meningen", "Pausa"/"Fortsätt", "Nästa mening".
5. **Trycken** (`.footnote`, `.secondary`): "● Paus  ●● Nästa  ●●● Förra". Pausad: "● Fortsätt".
6. **Pausad:** markeringen blir grå (`fill`), och raden "Fortsätter från början av meningen." står ovanför knapparna.
7. **Slut:**
   - Symbolen, "Slut på texten" (`.title2.bold()`) och "Du har lyssnat på hela {titel}."
   - Längst ner den fyllda knappen **Börja om** och textknappen **Klar**.
   - Med I en kvart / Tills jag stoppar börjar texten om av sig själv som i dag, och slutskärmen visas inte förrän tiden är slut.
8. **Låsskärmen** (som i dag, D139): titel = titeln, artist = "EarMind · Mening 3 av 4", bild = appikonen.

| Ställe | Svenska | English |
|---|---|---|
| Läge | Spelar i AirPods · Pausad · Klart | Playing in AirPods · Paused · Done |
| Knapp | Stoppa | Stop |
| Rad | Mening 3 av 4 · Klipp 2 av 3 · Varv 3 · 0:21 kvar | Sentence 3 of 4 · Clip 2 of 3 · Round 3 · 0:21 left |
| Tryck | Paus · Nästa · Förra · Fortsätt | Pause · Next · Back · Resume |
| Pausad | Fortsätter från början av meningen. | Resumes from the start of the sentence. |
| Slut | Slut på texten · Du har lyssnat på hela {titel}. · Börja om · Klar | End of the text · You've listened to all of {title}. · Start over · Done |
| VoiceOver | Göm spelaren · Förra meningen · Pausa · Fortsätt · Nästa mening | Hide player · Previous sentence · Pause · Resume · Next sentence |

### 6. Spelkortet på Start (`spelkort.png`)
**I dag:** "● Spelar i AirPods · Stycke 2 av 2", tre rader av texten i skrivmaskinsstil och "⏸ 7:03 kvar · Stoppa"
i ett svart kort.

**Förslaget:**
- Ett kort i systemets kortfärg **överst på Start**, ovanför fältet. Höjden är 68.
- Till vänster en rund paus/spela-knapp (44 pt, fylld accentfärg).
- Sedan titeln (`.subheadline.weight(.semibold)`) med en liten `chevron.up` (13 pt, `.secondary`) efter, som visar att
  kortet öppnas. Under titeln står raden "Mening 4 av 12 · 0:21 kvar" (`.footnote`, `.secondary`), och under den en
  linje på 3 pt (Fable 13 dec: kortet ska visa var man är).
- Till höger **Stoppa**. Ett tryck på kortet öppnar spelaren.
- **Inga ord som "Stycke"** (sag-enkelt.md: inga tekniska ord). Texten visas inte i kortet, den finns i spelaren.
- Väntar ljudet: "Gör ljudet …" i stället för tiden, och en `ProgressView` i stället för pausknappen. Tar det längre
  tid än vanligt läggs "Det tar längre tid än vanligt." till som i dag.

### 7. En valuta: krediter
I `repSayText` står kapseln "12 frågor kvar", i `repUnstarted` "Räknas som 2 av dina 12 frågor kvar" och i
`repTextConfirm` "Texten räknas som 1 fråga". Resten av appen räknar i krediter (D213). **Alla rader om kvoten blir
krediter**, och "frågor kvar" tas bort ur appen.
- Prov: "Kostar 1 900 krediter." eller kort "1,9k" enligt D222.
- Text: "120 krediter".
- Gäller det fasta prov som ser ut så här bara i testscenen, är det scenen som ska rättas.

### 8. Fota: Kolla texten med en tydlig knapp
**I dag** heter knappen Klar och ligger uppe till höger, och den förklarande raden är grå.

**Förslaget:**
- En fylld knapp nederst: **▶ Spela i AirPods** (`safeAreaInset`). Den spelar direkt med valen i raden på Start
  (Schrute 13 dec: fotot ska gå rakt till ljud).
- Under den en textknapp: **Ändra texten först**. Den lägger texten i fältet på Start utan att spela.
- **Fota en sida till** blir en `.bordered`-knapp bredvid sidräknaren.
- Raden överst blir "Bilden sparas inte. Prickade ord var svåra att läsa."

| Svenska | English |
|---|---|
| Kolla texten · Spela i AirPods · Ändra texten först · Fota en sida till · 1 sida | Check the text · Play in AirPods · Edit the text first · Snap another page · 1 page |
| Bilden sparas inte. Prickade ord var svåra att läsa. | The photo isn't saved. Dotted words were hard to read. |

### 9. Nytt prov: bara frågor – **Beslut** (ändrar D185)
I dag kan man läsa upp en text på två sätt:
- **Säg i AirPods:** snabbt, inga steg.
- **Nytt prov → Läs upp texten:** sammanfattning, "Stämmer det här?", rösterna "Röst A/B/C" som inte går att byta
  efteråt, och kostnaden i "frågor".

**Förslaget:**
- **Läs upp texten tas bort ur Nytt prov.** All uppläsning går via fältet på Start (med Fota och Lägg till dokument).
- Nytt prov blir bara frågor, och segmentet "Gör" försvinner.
- Texter som redan gjorts som "prov" ligger kvar och spelas i den gemensamma spelaren (punkt 5).
- **Om Deangelo vill behålla vägen:** rösterna i "Stämmer det här?" ska heta som i Säg (Astrid, Gustav …), inte Röst A/B/C.

### 10. Resten, i ordning
| # | Skärm | Vad | Varför |
|---|---|---|---|
| 10a | Inställningar | Ordningen blir Röst för uppläsning, Hastighet, Krediter, Påminnelser, Historik … Lyssnarlägenas rader (Aktiveringsord, "Läs upp svaren", Röst för svaren) flyttas under en sektion **Fler lägen (beta)** längst ned. | I dag är Aktiveringsord ("…så aktiveras vår AI") det andra man ser. Det gäller inte uppläsningen. |
| 10b | Styr med dina AirPods | Står kvar, men visas först efter den första uppläsningen och inte före. Bara för uppläsning: "Tryck en gång på AirPods för att pausa" som en rad i spelaren de första tre gångerna. | Testet före start är en skärm till att läsa innan något låter. |
| 10c | Provets spelare | Samma tunna linje och samma rad överst som i spelaren (punkt 5). "Fråga 2 av 5 · Varv 2" till vänster och tid kvar till höger. Avsluta står kvar (D142). | Samma känsla i båda spelarna. |
| 10d | Start, proven | "3 dagar i rad" med flamsymbolen tas bort, eller flyttas till provets skärm (SYSTEM §0.5: emblem som inte förklarar sig). | Mindre att läsa. |
| 10e | Röstlistan | "Att provlyssna" och Hindi m.fl. ligger under rösterna. Byt rubrik till "Fler röster" och visa dem först efter ett tryck. | Kortare lista. |
| 10f | iPad-bredden | Väntar (D335). `vandkort-ipad.md` del 2 gäller när den tas upp. | – |

---

### 11. Svar på Fables och Schrutes frågor (13 dec 16:00)
- **Trycken i all uppläsning:** 1 = paus/fortsätt, **2 = nästa mening, 3 = förra meningen**, oavsett hur många stycken
  texten har (Schrutes f och g). Det gäller AirPods, låsskärmen och spelarens ◀◀ ▶▶. "Säg det där igen" blir då billigt,
  och spelarens rad "Paus · Nästa · Förra" stämmer alltid. Ersätter Ke98 §5 (3 tryck = styckets början).
  Låsskärmen säger "EarMind · Mening 3 av 4" (med band "Klipp 2 av 3"), aldrig "Stycke". Ersätter A172:s steg per stycke.
  - **Band (Schrute 15:10):**
    - I ett textklipp stegar trycken per mening och går över klippgränsen (nästa mening efter klippets sista är nästa
      klipps första).
    - Inspelning och video saknar meningar. Där är 2 = nästa klipp och 3 = klippets början.
    - Låsskärmen säger "EarMind · Klipp 2 av 3" och har klippets namn som titel.
  - **Kommandot "igen"** läser om meningen som just lästes, och i inspelning och video klippet från början.
  - **Siris genvägar** "Nästa klipp" och "Spela klippet igen" (A181) stegar per klipp också i textklipp, eftersom de
    heter så (Schrute 15:27, godkänt).
  - **Orden i vyerna (Fable):** "Stycke 2 av 3" byts mot "Mening 2 av 12" och "Stycken · 6" i Mer mot "Delar · 6"
    (en: "Parts · 6"). "Upprepa stycket" blir "Upprepa varje del" / "Repeat each part".
  - **Hjälpraden:** "Tryck 2 gånger för nästa mening, 3 för förra." / "Press twice for the next sentence, three times for
    the previous one."
- **Fortsätt vid meningen** (Schrutes 1 och 2) är godkänt. Raden heter "Fortsätt där du slutade" / "Pick up where you
  left off". "Fortsätt vid stycke 3" byts mot samma rad, eftersom ordet stycke inte ska stå i gränssnittet.
- **Hastighet** finns i bladet Uppspelning (punkt 4) och gäller också den stora läsaren (Schrutes g).
- **När ljudet inte kommer med låst skärm** (Schrutes e) – **Beslut**, mitt förslag:
  1. Kan servern inte göra ljudet, läser telefonens egen röst texten (K124), och spelaren säger "Telefonens röst".
  2. Går inte det heller, säger telefonens röst en enda rad i örat: "Ljudet gick inte att göra. Öppna EarMind." /
     "The sound couldn't be made. Open EarMind."
  - Ingen ElevenLabs, ingen ton.
- **Dela till EarMind** från Anteckningar, Safari och Filer (Schrutes d) – **Beslut** (ny del). Om ja: i delningsbladet
  står "Spela i EarMind" / "Play in EarMind", och texten hamnar i fältet på Start med knappen Spela i AirPods. Inget mer
  att välja i delningsbladet.
- **Fables rättelser a–c** (spelarens topp och botten i spalten på iPad, spelarens tysta text i `LumenColor.secondaryText`,
  provsidans rubrik i spalten) är godkända. **iPadens navigeringsfält** får vara systemets (Fables 5).

### 12. Granskning av Säg på Start i `next` (17 dec 09:00, Fables D344)
Underlag: Fables bildkörning 49123001378 (`next` bccc67c), grenarna `fable/screens-13-start-17pro`, `-se`, `-stor` och
`-ipad`, bara svenska, ljust och mörkt. *(verifierat i bild, simulator)*

**Godkänt:** fältet, de tre knapparna, en fylld knapp med raden under, Kolla texten (punkt 8), spelkortet (punkt 6),
Skriv åt mig. Det ser ut som skisserna.

**Fables tre frågor:**
1. **Tre knappar på en rad (17 Pro):** prova en rad först, annars två rader som nu (`ViewThatFits`). På en rad: 10 pt
   luft i sidled i varje kapsel och 6 pt mellan dem (sparar 28 pt, det räcker för "Sammanfatta"). Höjden är kvar, 36 pt.
   SE och största text får två rader som i dag.
2. **Bladet Uppspelning:** ja, tät bakgrund, `.presentationBackground(Color(.systemGroupedBackground))`. Den blå knappen
   bakom rubriken gör "Uppspelning" svår att läsa, och i ljust läge syns provets rubrik bakom Hastighet.
3. **När? vid största text:** från den första tillgänglighetsstorleken (AX1) blir När? en rad med en `Menu`, likadan som
   Hur länge?: "När?  Nu ⌃" med Nu, Om en timme och Välj tid…. Under AX1 är det segmenten som nu.

**Fables nio val i D344:** ja till 1–8. **Nej till 9:** bandet får samma knapp, rad och blad som en text ("▶ Spela i
AirPods", raden "Nu, en gång · Astrid · 240 krediter · Ändra", bladet Uppspelning). Klipplistan och Lägg till fler står
kvar. I dag har bandet de åtta knapparna kvar (`repSayBand`), och det är just det punkt 3 tar bort. Gör det efter spelaren.

**Rättas, i ordning:**
1. **Rösten står inte i raden** när den inte är ändrad: `repSaySimple` säger "Nu, en gång · 120 krediter · Ändra". Den ska
   alltid stå där: "Nu, en gång · Astrid · 120 krediter · Ändra" / "Now, once · Astrid · 120 credits · Change", och ett
   tryck på namnet öppnar röstlistan (punkt 3). **Raden Röst** saknas också i bladet (`repSayMore`); den ska alltid stå
   mellan Hur länge? och Hastighet, som i `repSayPicked`.
2. **Krediterna sägs tre gånger** när de inte räcker (`repShopShort`): kapseln "Krediterna räcker inte · Fyll på" uppe,
   den grå knappen och raden "120 krediter · du har 88 · Fyll på". Ta bort kapseln på Start; raden under knappen räcker,
   eftersom den står där man ska trycka. Krediterna nås ändå i menyn ⋯ (ditt val 4).
3. **Spelkortet säger "Mening 2 av 2 · 7:04 kvar"** (`repSayOnCard`). Sju minuter kvar av två meningar ser fel ut. Är
   det tiden kvar av "Hur länge?", skriv varvet också: "Mening 2 av 2 · Varv 3 · 7:04 kvar" / "Sentence 2 of 2 · Round 3 ·
   7:04 left", som i spelaren (punkt 5).
4. **`repSayKeyboard`:** bladet Uppspelning står bakom tangentbordet, med två Klar. Med tangentbordet uppe ska bladet inte
   synas; raden ovanför tangentbordet är "▶ Spela nu · 120 krediter" och Klar (punkt 3). Är det en bild från ett läge som
   inte går att nå, säg till.
5. **Engelska:** körningen hade bara svenska. Ta med `languages: "sv en"` i nästa körning (spelaren), så att jag kan läsa
   raderna på engelska.

### 13. Granskning av spelaren och bandet i `next` (17 dec 10:15, Fables D345)
Underlag: Fables bilder från iPhone 17 Pro, ljust och mörkt, på grenarna `fable/screens-17-spelare-17pro` (svenska) och
`fable/screens-17-band-17pro` (svenska och engelska). *(verifierat i bild, simulator)*

**Godkänt:**
- Spelaren (punkt 5): toppen, linjen, meningen på plattan, knapparna och förklaringen under dem, pausläget och slutskärmen.
- Spelkortet med varvet (punkt 6).
- Bandet med samma knapp, rad och blad som en text.
- Start efter §12: tre kapslar på en rad, rösten i raden, raden Röst i bladet och kapseln borta.

**Fables elva val i D345:** ja till alla.

**Rättas, i ordning:**
1. **Säg-spelaren med upprepning** säger bara "Varv 3" till vänster (`repSayPlay`). Meningen ska stå först, som i punkt 5:
   "Mening 2 av 2 · Varv 3" / "Sentence 2 of 2 · Round 3". Till höger står "7:02 kvar" som nu.
2. **Röstens namn kapas på engelska:** "Now, once · Astr… · 120 credits · Change" (`en-repSaySimple`). Namnet får aldrig
   kapas. Låt raden gå på två rader (`.lineLimit(2)`, centrerad), och bryt helst före "120 credits".
3. **Sammanfattningen efter ett prov** (`repSummary`) har samma genomskinliga blad som Uppspelning hade. En suddig blå
   knapp syns ovanför "Öva de 3 igen". Den får också tät bakgrund (`systemGroupedBackground`).
4. **Provets pausläge** (`repPaused`) säger "Fortsätter från början av meningen" över en fråga. I ett prov ska det stå
   "Fortsätter från början av frågan" / "Continues from the start of the question".
5. **Att veta, inget att göra nu:** en text som lagts in med Läs upp texten i Nytt prov har knappen "Starta prov"
   (`repTextMaking`). Det hänger på beslutet i punkt 9. Blir svaret att vägen finns kvar, ska knappen heta "▶ Spela i
   AirPods" när provet bara är en text.

Kvar att granska: största text, iPad och SE.

### 14. Dela-vyn, iPad och största text (17 dec 11:20, Fables D348)
Underlag: Fables bilder på grenarna `fable/screens-17-dela-ipad` (iPad, efter §13) och `fable/screens-17-band-stor`
(17 Pro med största text, tagna före §13). *(verifierat i bild, simulator)*

**Godkänt:**
- Dela-vyn (`repSayShared`).
- iPad: spelaren i spalten, sammanfattningens täta blad och Start.
- Största text: Start, bandet, spelkortet och slutskärmen.

**Fables två val i delningen:** ja till båda.
1. Det finns två rader:
   - "Din förra text ligger i Senaste · Ångra" när den förra texten har spelats.
   - "Delningen ersatte din förra text · Ångra" / "The share replaced your earlier text · Undo" när den bara var skriven.
   - Raden står kvar tills eleven skriver eller spelar.
2. Raden står under texten, ovanför kapslarna.

**§13 punkt 4:** ja.
- "Fortsätter från början av svaret" / "Continues from the start of the answer" när ett svar läses.
- "frågan" när en fråga läses.
- "meningen" bara i uppläsningen av en text.

**Rättas:**
1. **Förklaringen under knapparna i spelaren ("● Paus ●● Nästa ●●● Förra") saknas vid största text** (`repSayPlay`, `repTextPlay` i `-stor`). Den ska stå kvar, eftersom det är det enda stället där trycken förklaras. Den får gå på tre rader under knapparna; texten ovanför rullar.
2. **Rubriken i spelaren vid största text:** Fable har redan rättat att "Spelar i AirPods" låg över "Stoppa". Jag granskar det i nästa bild.

Kvar att granska: SE (`fable/screens-17-dela-se`) och största text efter §13.

### 15. SE och största text efter §14 (17 dec 12:40)
Underlag: Fables bilder på grenarna `fable/screens-17-dela-se` (SE, 1fae322) och `fable/screens-17-kelly14-stor` (17 Pro
med största text, 2151009). Bara svenska, ljust läge. *(verifierat i bild, simulator)*

**Godkänt:**
- SE: delningsraden, Start, båda spelarna, "Mening 2 av 2 · Varv 3" och sammanfattningen med tät bakgrund.
- Största text: förklaringen står på tre rader under knapparna (§14), och "Spelar i AirPods" ligger inte längre över
  Stoppa.

**Rättas (låg):**
1. **Klistra in saknas** i `repSayShared` vid största text: bara Fota och Skriv åt mig syns. I `repSayOnCard` finns den.
   Knappen ska alltid finnas, även när den är grå.
2. **Spelarens rubrik vid största text** visar "Spelar i AirPods" i stället för textens namn. Visa namnet på en rad
   (kapat med …). Att det spelar syns redan på pausknappen.

Med det är Säg, spelaren, bandet och Dela-vyn klara för min del.

**Efter Fables D349 (17 dec 13:20):**
- Båda sakerna ovan är rättade. Jag har sett det i bilderna på `fable/screens-17-kelly15-stor` och `-kelly14-17pro`, på
  svenska och engelska.
- Punkt 10d var redan gjord i D345.
- **Ja till Fables avvikelse:** pausen säger "svaret" när svaret är en enda mening. I ett längre svar säger den
  "meningen", eftersom ljudet fortsätter från meningens början (D164).

### 16. Tobys två fynd på Start (17 dec 14:45, Fables förslag)
1. **Kolla texten → Spela i AirPods när fältet redan har en text:** ja till Fables förslag.
   - Har fältets text redan spelats, spelas den fotade sidan ensam. Den förra texten ligger under Senaste.
   - Har texten bara skrivits och aldrig spelats, läggs sidan efter den som i dag.
   - **Tillägg:** när sidan ersätter fältets text visas samma rad som efter en delning, "Din förra text ligger i Senaste ·
     Ångra" / "Your earlier text is in Recent · Undo", på samma plats. Det är inget nytt ord, och eleven ser vart texten
     tog vägen.
2. **Fil och länk med tomt fält:** ja, en tredje rad i kortet under Spela in och Bifoga en video. Raden syns bara när
   fältet är tomt.
   - Ikon `doc` i samma blå ruta som de andra raderna.
   - Rubrik "Fil eller länk" / "File or link".
   - Underrad "Pdf, Word, bilder eller en webbsida." / "PDF, Word, pictures or a web page." Bilder står med, eftersom
     menyn har Välj bilder.
   - Ett tryck öppnar systemets meny med Välj bilder, Lägg till fil och Klistra in länk.
   - Öppna länk står kvar i menyn ⋯.

**Byggt (Fables D350, 17 dec 16:20), godkänt i bild:**
- Raden "Fil eller länk" / "File or link" står sist i kortet med systemets pilar för en meny, i ljust och mörkt läge och
  på svenska och engelska. Den syns inte med text i fältet.
- Raden efter en fotad sida är samma som efter en delning och står i 6 sekunder medan Start är framme.
- Underlag: `fable/screens-17-t78-17pro`. *(verifierat i bild, simulator)*
- **SE och största text (17 dec 18:20): godkända.**
  - På SE bryts underraden på två rader. Det är bättre än att korta den.
  - Vid största text slutar raderna växa vid AX2, och symbolen står kvar i sin ruta (Fables rättning d167fbc).
  - Underlag: `fable/screens-17-t78-se` och `fable/screens-17-rader-stor`. *(verifierat i bild, simulator)*

### 17. D354: Välkommen och Nytt prov i `next` (18 dec 19:00)
Underlag: Fables bilder `fable/screens-d354-17pro` och `fable/screens-d354-se` (`fsWelcome`, `repMaterial`,
`repQuotaUsedUp`), ljust och mörkt, sv och en. *(verifierat i bild, simulator)*

**Godkänt:**
- **Välkommen** (punkt 1): ikonen, de tre fetstilta raderna, fotnoten, Läs mer och Fortsätt, på 17 Pro och SE, ljust och
  mörkt, sv och en.
- **Nytt prov** (punkt 9): inget segment "Gör" och ingen "Läs upp texten". Bara namn, Spela in själv och Material.

**En liten sak (låg):** `repQuotaUsedUp` säger samma sak två gånger: kortet överst ("Du har inga krediter kvar. Nya krediter
kommer den 1 januari.") och raden under knappen ("Inga krediter kvar."). Behåll kortet överst och ta bort raden under
knappen; den förklarar inget nytt.

Bilder vid största text och iPad granskas om Fable skickar dem.

### 18. D353 (a) och (c) i `next` (18 dec 21:00)
Underlag: Fables bilder `fable/screens-d353-17pro` och `-se` (`repHomeUnplayed`, `repAISettingsOn`, `repQuotaUsedUp`), ljust och
mörkt, sv och en. *(verifierat i bild, simulator)*

**Godkänt:**
- **Pricken i Senaste:** en liten blå prick före den ospelade textens namn, ljust och mörkt, på 17 Pro och SE.
- **Integritetsraden** "Delat till EarMind / Shared to EarMind" i kortet "Så görs ljudet och texten" i Inställningar: orden
  är mina, och ingen rad lovar att något stannar på telefonen.
- **Nytt prov utan nedre kreditrad** (§17): rättat.

**Inte sett i bild:** hjälpraden om servern under fältet (ingen scen) och VoiceOver-texten "inte spelad än".

### 19. Genomgång 2: en ny och en återkommande elev (19 dec 11:00, D335)
**Underlag:** Fables bilder av `next` (98ef04b, D344–D355): `fable/screens-d354-17pro` (Välkommen), `-d353-17pro`, `-17-t78-17pro`,
`-17-spelare-17pro`, `-17-band-17pro` och `-17-dela-ipad`. Det är simulatorbilder, ingen telefon. Jag har inte sett
Fortsätt-raden i den nya designen (ingen bild finns), och D355–D356 är bara läst i texten. *(verifierat i bild, simulator)*
Inga nya funktioner (D313): allt nedan tar bort, flyttar eller byter ord.

**Den nya elevens väg (Välkommen → Start → Spela → första ljudet):** fyra steg och ett val: Fortsätt, trycka i fältet och
klistra in, Spela i AirPods, "Jag förstår, fortsätt" i AI-bladet (D299, krävs). Det är kort. Det som är svårt ligger på Start.

**Beslut** (ändrar något som är beslutat):
1. **Beslut: tre sätt att lägga in blir ett ställe (ändrar Ke99/N-raderna "Spela in" och "Bifoga en video" på Start).** Med
   ett tomt fält står sex vägar in: tre kapslar (Klistra in, Fota, Skriv åt mig) och tre rader (Spela in, Bifoga en
   video, Fil eller länk). En ny elev ska göra en sak: klistra in. Behåll kapslarna och **en** rad under dem:
   **"Fler sätt"** / **"More ways"** med underraden "Fil, länk, inspelning eller video." / "File, link, recording or video."
   Ett tryck öppnar systemets meny med Lägg till fil, Klistra in länk, Välj bilder, Spela in och Bifoga en video. Menyn finns
   redan för Fil eller länk. Spela in och Bifoga en video har kvar sina flöden; bara ingången flyttas. Det tar bort två rader
   och ger mer luft mellan fältet och Senaste. Stöder genomgångens mål (30 sekunder, inget att läsa).

**Direkt till Angela Fables kö** (inget beslut ändras):
2. **"Lägg till fler" och "Fler sätt" är samma ord för två saker.** "Lägg till fler" under raden med Spela i AirPods lägger till
   en text till i bandet. Med punkt 1 finns "Fler sätt" också. Byt bandets rad till **"Lägg till en text till"** / **"Add
   another text"**.
3. **Kapslarna i Senaste visar meningar.** "Fotosyntesen. Växter gö…" och "Fotosyntes: kolo…" ser nästan lika ut, och
   "HISTORIA – 1880–…" är ett provnamn i versaler. Visa **bara första raden** (titeln), högst cirka 18 tecken före …, och
   inte hela första meningen när raden är en rubrik.
4. **Spelaren förklarar paus två gånger.** Raden "Tryck en gång på AirPods för att pausa." och förklaringen "● Paus ●● Nästa
   ●●● Förra" står samtidigt. Visa bara förklaringen med prickar; den säger redan Paus. Raden under den är överflödig.
5. **Tre räknare på en gång.** Spelarens topp har "Varv 3" och "7:02 kvar", spelkortet på Start har "Mening 2 av 2 · Varv 3 ·
   7:00 kvar", och spelarens sidrad "Mening 6 av 11 · 0:20 kvar" kommer med en text. Behåll **tid kvar** (det eleven vill
   veta) och meningen; **ta bort "Varv 3"** från spelkortet och spelarens topp när "Hur länge?" är En gång. "Varv" visas bara
   när något upprepas (I en kvart, I en timme, Tills jag stoppar).
6. **Bladet Uppspelning visar för mycket för den som bara vill höra.** Efter När?, Hur länge?, Röst och Hastighet kommer
   en fotnot och sedan "Mer" med "Hur ska det låta?" och en rad kapslar. Fotnoten "Upprepningar kostar inget. En ny röst
   blir nytt ljud." ska stå kvar, men **"Mer" fälls ihop** (en rad "Mer" med pil) tills man trycker på den. Fabels
   hastighetsval i D344 står kvar.
7. **Sammanfattningen efter ett prov har fyra block** (Bra jobbad, antal frågor och dagar i rad, "Du bad om svaret på 3
   frågor" med tre frågor, Öva de 3 igen). Frågorna är bra när man bad om svar, men listan är lång. Visa **högst de två
   första** frågorna och "+1 till" / "+1 more" på tredje raden.
8. **Spelkortet och fältet står på samma skärm med tom ruta.** När en text spelar står kortet överst och fältet under det är
   tomt, med kapslarna Klistra in/Fota/Skriv åt mig. Det ser ut som att man ska lägga in något nytt medan det spelar. Fäll
   ihop fältet till en rad ("Lägg in något nytt") medan något spelar, och öppna det vid tryck.

**Den återkommande eleven (Fortsätt, Senaste, Dela):**
9. **Fortsätt:** jag har inte sett raden i den nya designen. Visa den i nästa bildkörning (`repHome` med sparad plats), så
   granskar jag att den är den enda fyllda knappen och att "Mening 7 av 12 · Börja om" står under.
10. **Dela:** raden "Delningen ersatte din förra text · Ångra" är liten (cirka 12 pt) och står i 6 sekunder. Gör den
    `.footnote` och låt den stå i **10 sekunder**, eftersom den är det enda sättet att ångra. Den blå pricken i Senaste
    (ospelad) är bra och ska stå kvar.
11. **Starta prov-kortet** under fältet är fylld blå när fältet är tomt och tonad med text. Det är rätt. Se bara till att
    en elev med ett prov och en text i fältet inte ser två fyllda knappar (jag såg inte det fallet i bild).

**Vad som är bra och ska stå kvar:** rubriken, Välkommen med tre rader, en fylld knapp, raden "Nu, en gång · Astrid · 120
krediter · Ändra", pausförklaringen med prickar, pricken i Senaste, "Fil eller länk" som meny.

**Prioritet:** 1 (Beslut), sedan 5, 3 och 4 (små), sedan 6, 7 och 8, sist 10.

### 20. D357 "Fler sätt" i `next` (19 dec 16:00, svar på §19 punkt 1)
Underlag: Fables bilder `fable/screens-d357-17pro`, `-se` och `-ax` (största text, 17 Pro), sv och en, ljust och mörkt
(`repHomeNew`, `repHome`, `repSayText`, `repSayOnCard`, `repHomeSaid`). Menyn öppen finns inte i bild. *(verifierat i bild, simulator)*

**Godkänt:**
- Raden "Fler sätt" / "More ways" med underraden "Fil, länk, inspelning eller video." / "File, link, recording or video."
  står under de tre kapslarna, med systemets pilar. Den ersätter tre rader. Start är lugnare och Nästa prov syns högre upp.
- Den syns bara när fältet är tomt (med text är den borta, som i §16).
- SE: raden ryms. Största text: underraden går på tre rader och raden växer, inget kapas.
- Spelkortet har "Lägg in något nytt" (punkt 8) och "Lägg till en text till" (punkt 2). Båda är på plats.

**Fynd (direkt till Angela Fables kö):**
1. **Låg: ikonen.** En blå ruta med tre prickar ser ut som menyknappen uppe till vänster (⋯). Två olika menyer med samma
   tecken. Byt rutans symbol till `plus` (raden lägger in material). Samma blå ruta.
2. **Fråga: raden under Spela i AirPods saknar rösten.** I `repSayText` står "Nu, en gång · Ändra" (SE och 17 Pro). §3 säger
   "Nu, en gång · Astrid · 120 krediter · Ändra" så att rösten alltid syns. Är det för att kvoten inte hämtats (D356), eller
   visas rösten bara när den är ändrad? Rösten ska stå där oavsett kvot; bara krediterna får vänta.
3. **Att veta, inget att göra:** menyn öppen (Lägg till fil, Klistra in länk, Välj bilder, Spela in, Bifoga en video) har
   jag inte sett. Skicka en bild när du kan, helst 17 Pro ljust, så granskar jag ordningen.

**Efter Fables k20 (19 dec 17:00): godkänt.** Plus-symbolen i rutan och rösten i raden ("Nu, en gång · Astrid · Ändra" /
"Now, once · Astrid · Change") syns i bilderna `fable/screens-k20-17pro` (`repHome`, `repSayText`, sv/en). Menyn öppen kan
inte tas i bildflödet; Toby tar den i sitt UI-test. *(verifierat i bild, simulator)*

## Så går 30 sekunder (gången med punkt 1–3 gjorda)
| Steg | Tid | Läsa? |
|---|---|---|
| Öppna appen, Välkommen → Fortsätt | 3 s | Nej (tre fetstilta rader, valfritt) |
| Start: **Klistra in** (fältet ligger öppet) | 2 s | Nej |
| **Spela i AirPods** | 1 s | Nej |
| Första gången: bladet om AI → "Jag förstår, fortsätt" | 4 s | Ja, det enda (krävs, D299) |
| Första ljudet i örat | mål under 10 s (Kevin, D335) | – |
| **Totalt** | **cirka 20 s** | |
- **Med Fota** tillkommer skannern och Använd texten: cirka 15 s till.
- **I dag** tar samma väg 2 skärmar till (Innan du börjar), 1 tryck till (öppna kortet) och 8 val i synfältet.

## Vad som inte ändras
- Färgerna: accent #2346C8 / #7F9BFF, mörk text på fyllda knappar i mörkt läge (A95). Typsnittet är SF Pro.
- Ljuden, trycken (1/2/3) och ord som redan godkänts (sag-enkelt.md §8 och §11, D297).
- Inga nya modellanrop, inget ljud görs om (D330). Kostnaden står alltid före Spela.

## Påståenden
- Allt om hur appen ser ut i dag gäller bilderna från `next` e16f9376 i simulatorn. *(verifierat i bild)*
- Att `PasteButton` inte visar systemets fråga om att klistra in. *(untested assumption: så beskriver Apple knappen,
  men jag har inte läst dokumentationen i den här sessionen och det är inte provat i appen)*
- Tiderna i "Så går 30 sekunder" är uppskattade. *(untested assumption)*

---

### 21. 10f iPad-bredden (Fable, next aec1b96, granskad 22 dec)
Granskat i bild: iPad Air 13" (standard och största text) och 11", ljust/mörkt, sv/en. Godkänd.
- Spalten i mitten, knapparna högst 440 och centrerade (Spela i AirPods, Starta prov, Lägg till i bandet, Öva de N igen). Bandkortet, Fler sätt-raden, Senaste och spelaren (text, ◀◀ ▶▶, tryckraden) ligger i samma spalt. Sammanfattningen är ett formulärblad med knapp 440. Största text: spalten växer, knapparna stannar på 440, tryckraden i tre rader. Inget klipps.
- **Fynd 1 (liten):** i största text på iPad är fältets platshållare "Skriv här" men i standardtext "Skriv eller klistra in dina anteckningar". Om det är avsiktligt (kortare vid stor text), skriv det i svaret. Annars samma text i båda.
- **Fynd 2 (liten):** "Nytt prov" nere till vänster och de två rundlarna överst ligger i skärmens hörn medan allt annat står i spalten. Det är systemets verktygsrad och godtas i 1.1 (1.0 är iPhone). Skriv i DECISIONS att raden medvetet följer fönstret på iPad.
- **Fynd 3:** rubrikens kapade "V" i bandet (Fables egen rad, `fable/next-rubrik`) syns även här; granskas när den landat.
- Raden ovanför tangentbordet på iPad är inte fotad (untested assumption, som Fable skriver). Toby prövar liggande och delad skärm.

---

### 22. 10a Inställningar (Schrute, next c30458c3, granskad 23 dec)
Granskat i bild (`angela/screens-d360`, 17 Pro, sv/en, ljust/mörkt): ordningen Språk, Röst för uppläsning, Hastighet, Krediter, Påminnelser är rätt. Godkänd med fyra fynd.
- **Svar på Schrutes två frågor:** (a) **Språk står kvar först** (D253). Det är en engångsinställning men den som fått fel språk måste kunna byta utan att leta. D360 behöver inte gå före D253. (b) **Hastighets fotnot** ska inte säga "Gäller nästa gång du startar ett prov" om värdet nu styr även uppläsning av egen text. Gör det det: "Hur fort EarMind läser upp. Gäller nästa uppspelning." (en: "How fast EarMind reads aloud. Applies to the next playback."). Gör det bara proven: kalla raden "Hastighet i proven" och flytta ned den till Påminnelser-sidan, inte under Röst för uppläsning.
- **Fynd 1:** raden **Röst för uppläsning** har varken värde eller pil i bilden. Den ser inaktiv ut. Lägg pil (chevron) och den valda rösten som värde, som Hastighet har sitt värde.
- **Fynd 2:** **Studieplan i Fler lägen** ligger under Påminnelser och syns för alla, fast Fler lägen visas först efter första texten (D355). Flytta raden (och dess Tid) in under **Fler lägen (beta)** längst ned.
- **Fynd 3:** sektionen **Fler lägen (beta)** syns inte i någon bild. Lägg en scen `settingsMoreModes` (rullad ned) i sv/en så den kan granskas, och samma för Toby.
- Ej provat på telefon (rad 9ap).

### 22b. Schrutes rättningar av §22 (bilder `angela/screens-d360b`, granskade 23 dec)
Godkänd i bild (sv/en, ljust/mörkt): Röst för uppläsning har värde ("Standard") och pil; Hastighets fotnot "Hur fort EarMind läser upp. Gäller nästa uppspelning."; Fler lägen (beta) längst ned med Aktiveringsord, Läs upp svaren, Röst för svaren och Studieplan; Felsökning sist. Inga nya fynd. Ej provat på telefon (rad 9ap).

### 23. Vändkorten (N6, D362; Fable, next 67ebd4c, granskad 23 dec)
Granskat i bild: 17 Pro och iPad Air 13", sv/en, ljust/mörkt (`fable/screens-vandkort-17pro`, `-ipad13`): raden i provet, framsida, baksida, utan svar, slutet med och utan Inte än, tomt läge. Största text väntar (`-ax`). **Godkänd** med fem små fynd.
- Bra: raden "Vändkort · Öva utan ljud, ett kort i taget." före Frågor; första meningen halvfet på baksidan; "Du kan 14 av 20." med Inte än-listan och "Öva på de 6 igen"; kortet och knapparna smala och centrerade på iPad.
- **Fynd 1:** provet har "5 frågor" men korten säger "1 av 20". Kontrollera att räknaren i riktiga flödet följer provets antal (om 20 bara är demodata, skriv det i rapporten och använd samma tal i scenen).
- **Fynd 2:** **Inte än** är ljusblå på ljusblå (ljust) och mörkt på mörkt, så den ser avstängd ut bredvid **Kan**. Gör den till en tydlig, läsbar andraknapp (kontur eller grå fyllning med full textfärg), samma höjd.
- **Fynd 3:** tomt läge har en liten knapp "Stäng"; övriga slut har "Klar". Använd "Klar" i samma stil.
- **Fynd 4:** baksidans etikett "Svar" följs av frågan i liten text; bra. Men fråga- och svarsraderna har nästan samma grå; ge frågan LumenColor.secondaryText med kontrast ≥ 4,5:1 i mörkt.
- **Fynd 5:** engelska skärmar har svenskt kortinnehåll (användarens, förväntat). Rubriken heter "Flashcards" på en och "Vändkort" på sv: bra.
- Väntar: största text, liggande, tryckflödet (Toby).

### 23b. Vändkorten i största text (`fable/screens-vandkort-ax`, 17 Pro, granskad 23 dec)
Framsidan och knapparna (Visa svar, Kan över Inte än i en kolumn) fungerar. Tre fynd som måste rättas innan 1.1:
- **Fynd A (allvarligt):** **baksidan klipps**. Svaret "Ljus, koldioxid och vatten. Klorofyllet …" syns bara som "Ljus," och sedan kortets tryck-rad; resten av svaret går inte att nå. Kortet ska rulla (ScrollView i kortet) eller växa, och vid största text kan den upprepade frågan på baksidan kortas till en rad eller gömmas, så svaret får plats. Det som läses är svaret.
- **Fynd B (allvarligt):** **slutet** ("Du kan 14 av 20."): knapparna "Öva på de 6 igen" och "Klar" ligger över Inte än-listan och "Klar" skriver över "Fråga 6 om …". Listan ska ha nedre marginal lika hög som knapparna eller knapparna ligga i listans flöde (längst ned efter sista raden) vid stor text.
- **Fynd C:** i raden "Vändkort" i provet är ikonen ihoptryckt till en liten blå fläck längst till vänster. Ge ikonen fast eller skalad ram (min bredd = bredden vid vanlig text) så den inte krymper när texten bryts på tre rader.
- Ej sett i `-ax`: tomt läge, "Utan svar" och Du kan alla 20 (scenerna finns inte i den körningen).

---

### 24. Genomgång 3 av hela 1.1 (23 dec 17:00, D364)
**Underlag:** `next` efter D362–D364 (cc51569e). Bilder jag har sett: Välkommen (`d354`), Start/Säg/Uppspelning/spelaren (`k20`, `17-band`), Fler sätt (`d357`), iPad (`ipad13`), Inställningar (`d360b`) och vändkorten (`vandkort-17pro/-ax`). Fortsätt-raden och de nya standardbilderna (`a11y-std`, `vandkort-k23`) har jag inte sett. Simulatorbilder, ingen telefon. Inga nya funktioner (D313).

**Vad som är rätt nu:** §19 punkt 1 (Fler sätt), 2 (Lägg till en text till), 3 (Senaste visar titel), 4 (pausförklaringen med prickar), 7 (sammanfattningen visar två frågor + "+1 till") och 8 (fältet fälls ihop till "Lägg in något nytt" när något spelar) syns i bild. Välkommen, en fylld knapp, Säg med en rad under, AI-bladet och spelaren är en rak väg: **fyra tryck från Välkommen till första ljudet**. Inställningarna följer elevens ordning.

**Den nya eleven (Välkommen → Start → första ljudet)**
1. **Beslut: "Spela in" betyder tre olika saker.** (a) Fler sätt → "Spela in" (egen röst som text), (b) raden **Spela in själv · Helt gratis** på Start ("Skriv frågor och svar och läs in dem med din röst") och (c) "Spela in" bland Skriv/Spela in/Video på bandkortet. En elev som vill höra sina anteckningar ser alltså "Spela in själv" mitt på Start och tror att det är vägen. Förslag: **ta bort raden "Spela in själv" från Start** (ändrar D263/A165 så att den ligger kvar i Nytt prov, där frågor och svar hör hemma) och döp bandkortets och Fler sätts ingång lika: **"Spela in"**. Stöder 1.1-fokuset (läsa upp, D335) och gör Start en rad kortare.
2. **"Läs mer" på Välkommen** är liten (cirka 12 pt) och ligger under en lång mening. Gör den `.footnote` med tryckyta minst 44 pt. Den är vägen till integritetstexten och ska gå att träffa.
3. **Platshållaren** "Skriv eller klistra in dina anteckningar" är mellangrå på vitt, kring 3:1. Använd samma gråton som övriga hjälptexter (`LumenColor.secondaryText`, ≥ 4,5:1) och kontrollera i mörkt. *(untested assumption: värdet mäts inte i bild)*
4. **Uppspelning-bladet:** "Mer" med "Hur ska det låta?" ska vara hopfälld (§19 punkt 6). I bilden jag har står "Mer" öppet med innehåll under; visa en ny bild av bladet så jag ser att det är hopfällt. 

**Den återkommande eleven (Fortsätt, Senaste, Dela, Vändkort)**
5. **Fortsätt** (§19 punkt 9) har jag inte sett i bild ännu. Lägg `repHome` med sparad plats i nästa körning (17 Pro, sv/en, ljust/mörkt, SE).
6. **Vändkort finns bara inne i provet** ("Vändkort" före Frågor). Det är rätt (D313, ingen ny ingång), men Start säger inget om det. Låt provkortets underrad på Start vara oförändrad; lägg **inte** till en ingång. Notera att eleven hittar dem via Nästa prov → Frågor och svar.
7. **Dela:** ångra-raden ska vara `.footnote` och stå 10 sekunder (§19 punkt 10). Kontrollera i koden att det är gjort och lägg en bild (`repSayShared`).
8. **Inställningar, ny elev:** Fler lägen (beta) syns först när en text har startats (D355). Kontrollera att även Studieplan ligger under den raden för en ny elev, och att en ny elev inte ser "Studieplan" någonstans före dess.

**Prioritet:** 1 (Beslut), sedan 2, 3 och 4, sist 5–8 (bildkörning).
Punkt 6 är en notering utan åtgärd. Punkt 1 går till Deangelo; 2–5 och 7–8 till Fables kö.

### 24b. Fables nya bilder (a11y-std, a11y-ax, g3-17pro; granskade 23 dec 22:00)
**Vändkorten (§23/§23b): godkända.** Standard: Inte än är nu en vit knapp med full textfärg bredvid blå Kan (mörkt: mörk grå mot ljusblå, läsbar); tomt läge har blå "Klar" nederst. Största text: baksidans svar ryms och rullar i kortet (tryck-raden dölj), slutets knappar har grund under sig och listan rullar bakom, ikonen är borta i raden så orden bär den. Scenerna "Utan svar", "Du kan alla 20" och tomt är nu med i ax-körningen. Kvar att se: att svaret rullar (bild kan inte rulla).
**§24:** punkt 4 (Uppspelning: "Mer" hopfälld med pil) och punkt 5 (Fortsätt: enda fyllda knappen, "Mening 4 av 7 · Börja om · Ändra" under) är **gjorda i bild**. Punkt 7: Dela-raden "Din förra text ligger i Senaste · Ångra" är fortfarande liten; kontrollera storlek och 10 s i koden. Punkt 2, 3 och 8 syns inte i bilderna än. Slutrubriken i spelaren ("Slut på texten") radbryts nu och är hel vid största text.

### 24c. Fables svar på §24 (next ea86e06f, granskat 23 dec)
Punkt 2, 4, 7, 8 fanns redan i koden (A95, `moreStartsOpen`, `rowSecondsInRecent = 10`); punkt 3 ändrad (platshållaren i `LumenColor.secondaryText`); punkt 5 har scenen `repSayLeft`. **Godtaget.** Rättelse jag tar: **Fler lägen (beta) visas alltid i Inställningar**; D355 gäller Start, inte Inställningar, så punkt 8 var fel formulerad. Kvar: Beslut punkt 1 (Deangelo). Ny 17 Pro-körning 51435225509 (utan de kvarglömda prickarna) har jag inte sett.

### 24d. D365 "Spela in själv" bort från Start (Fable, next 8f719da2, granskad 24 dec)
Granskat i bild (`fable/screens-d365-3`, 17 Pro, ljust/mörkt, sv/en): Start har nu Fler sätt direkt under fältet och inget mer som säger "Spela in"; raden "Spela in själv · Helt gratis" ligger kvar i Nytt prov med förklaringen. Tomma Start (Kom förberedd till provet) är ren. **Godkänd.** Små noteringar utan krav: (a) på tomma Start står "Nytt prov" både som knapp i mitten och som verktygsrad nere till vänster, två ingångar till samma sak; låt den vara tills D313 släpper. (b) Tobys E2E ska gå via Nytt prov (`newDrill.ownDecks`), Fable har lagt raden i hans kö.

---

### 25. D366 fellägena (Fable, `fable/screens-d366-3`, 17 Pro, sv/en, granskad 24 dec)
Sju fellägen i bild: inget nät vid Spela (`repSayNoNet`), PDF utan text (`repSayNoText`), kameran nekad (`repSayCamera`), för lång text (`repSayCut`), länk utan nät (`repSayLinkOffline`), servern säger nej (`repSayServerNo`) och nätet försvinner mitt i uppläsningen (`repTextOffline`). **Godkänd.** Det som är rätt: varje fel säger vad som hände och vad man gör (Försök igen, Fota sidorna, Öppna Inställningar), texten ligger kvar i fältet, huvudknappen byts till **Försök igen** när det går att försöka, och mitt i uppläsningen står en lugn rad ovanför knapparna ("Resten av texten kommer när du är uppkopplad"). Två olika fel har olika ord ("Kolla nätet" mot "Försök igen om en stund"). Engelskan följer.
Små fynd (till Fables kö):
1. **40 000 bryts mitt i talet** ("…de första 40 / 000 tecknen.", sv; "40,000 / characters" en). Använd hårt mellanrum: `40\u{00A0}000` (sv) och håll "40,000 characters" ihop.
2. **Felraden är liten** (cirka 12 pt, ljusgrå på vitt). Kontrollera att den är minst `.footnote` och i `secondaryText`/`label` med ≥ 4,5:1 och visa den vid största text och på SE (en bild per läge räcker: `repSayNoNet`, `repSayCut`, `repSayNoText`).
3. **VoiceOver:** felraden ska läsas upp när den dyker upp (`UIAccessibility.post(.announcement …)`), eftersom fokus står kvar på fältet. Gäller även "Resten av texten kommer …" i spelaren.
4. Noteringar utan krav: "Biologi.pdf" i bilden är demonamn; ”Gör ljudet …” med mellanrum före ellipsen följer appens stil.

### 25b. D366 andra delen: AirPods försvann, Ljudet gick inte, delningen (Fable, next acf981a0, granskad 24 dec)
Bilder: `fable/screens-d366-new-8` (17 Pro) och `-ax-3` (SE, största text). §25-fynden är rättade: hårt mellanrum ("40 000 tecknen." hålls ihop), felraden `.footnote` i dim, och SE vid största text visar fel och Försök igen hela. **Godkänd** med ordval som jag bestämmer (Fable bad om det):
- **Läsningen, AirPods försvann:** sv **"Ljudet till dina AirPods försvann. Tryck på spela när de är tillbaka."** behålls (säger vad eleven hör, inte "kopplades ifrån"). en: byt **"The sound to your AirPods went away."** (låter översatt) till **"Audio to your AirPods stopped. Tap play when they're back."**
- **Provet, AirPods försvann:** "Tryck på AirPods för att fortsätta" under "Ljudet till dina AirPods försvann." säger att man ska trycka på det som försvann. Byt undertexten till sv **"Sätt tillbaka dem och tryck en gång för att fortsätta."**, en **"Put them back in and press once to continue."** Huvudraden i provet behålls ("Ljudet till dina AirPods försvann." / "Audio to your AirPods stopped.").
- **Ljudet gick inte att göra** (`repTextNoSound`): "Ljudet gick inte att göra" låter fel. sv **"Ljudet kunde inte göras. Tryck på spela för att försöka igen."**, en **"The audio couldn't be made. Tap play to try again."** (samma mönster som "Ljudet kunde inte hämtas").
- **Delningen gick inte att läsa:** "Det du delade gick inte att läsa. Dela det igen, eller klistra in texten." är bra, oförändrad.
- Noteringar: raden över spelarens knappar är cirka 12 pt; vid standard godtas den (`.footnote`), vid största text växer den. Att iOS ger signalen när en AirPod tas ur är *untested assumption* (telefonprov, Fables rad).

### 25c. §25b-orden i bild (Fable, next 74ea2d2a, `fable/screens-d366-k-1`, granskad 24 dec)
**Godkänd** i bild (17 Pro, sv/en): läsningen "Audio to your AirPods stopped. Tap play when they're back.", provets "Ljudet till dina AirPods försvann. / Sätt tillbaka dem och tryck en gång för att fortsätta." (en: "Put them back in and press once to continue.") och "Ljudet kunde inte göras. Tryck på spela för att försöka igen." / "The audio couldn't be made. Tap play to try again."
**Örats egen rad (Schrute):** "Ljudet gick inte att göra. Öppna EarMind." har samma sneda ord. Förslag: sv **"Ljudet kunde inte göras. Öppna EarMind."**, en **"The audio couldn't be made. Open EarMind."** (kort, talat, samma ord som på skärmen).

---

### 26. "1.1 nästa" punkt 1–5 och 10 i bild (Fable, `next` c532283c; granskad 25 dec)
Bilder: `fable/screens-d367-3` (standard), `-ax-4` och `-ax-5` (största text), 17 Pro, simulator, ingen telefon.
**Godkända:** tomma Starts nya text (sv/en) med en väg till Nytt prov, röstbladet utan "stycke", Uppspelning i full höjd
med Röst och Hastighet synliga, toningen på vändkortens baksida och Inte än-listan. `settingsMoreModes`: rubriken som
rullat upp under statusraden är systemets egen och **godtas**. Att svaret går att rulla syns inte i bild (Tobys prov).
Nya fynd står i listan som punkt 11 och 12.

---

### 27. Punkt 12 i bild (Fable, `next` df25bcaa; granskad 26 dec)
**Godkänd** (`fable/screens-p12-ax-3` och `-p12-1`, 17 Pro, simulator): vid största text är bokikonen borta och rubriken
står kvar i fetstil, sv/en och mörkt; i standardtext är skärmen oförändrad. Inga nya fynd.

---

### 28. Punkt 11, 13, 14, 17 och 19 i bild (granskad 26 dec)
Bilder: `angela/screens-d367-11` och `fable/screens-b4-3`, 17 Pro, simulator, ingen telefon.
- **11 godkänd:** på engelska står bara röstens namn.
- **13 godkänd:** Fyll på under kostnadsraden i `repUnstartedTooMany`. `repUnstarted` saknar knappen i bild för att
  scenen saknar butik; i koden visas den när det finns en butik.
- **14 godkänd.** **19 godkänd**, också orden "Bilder, text, dokument, länk eller ChatGPT."
- **17 inte godkänd som den är:** meningen nämner bara text. Se punkt 20. Felet var i mitt förslag.

---

### 29. Punkt 15: alla rep-scener (Fables körning på `next` f3bb81eb; granskad 26 dec)
`fable/screens-p15-1-2`, `-p15-2-3`, `-p15-3-2`: 162 scener, sv och en, ljust, standardtext, 17 Pro, simulator.
Jag har sett alla 324 i kontaktark (nedskalade, så småfel i bokstäver kan ha undgått mig). Mörkt läge, stor text och
telefon är inte med. Nya fynd: punkt 25–27. Punkt 20 syns ännu (den gamla meningen i `repAISheet`).

**Inte appfel:** "Välj skola" och publiceringsfelet på svenska i engelska bilder är fast text i scenen (appen använder
översatta strängar). Kreditvägran på svenska i `repSayRefused` är serverns mening, som servern översätter.
**Ingen punkt:** den halvt dolda översta raden i engelska uppläsningen är rullningen till aktuell mening; ämnet som inte
gissas på engelska i `repPublish` är scenens provnamn.

---

### 30. Punkt 16, 20, 21, 23, 24, 25 och 27 (granskad 27 dec)
`fable/screens-p20-1`, 17 Pro, sv/en, ljust och valda mörka bilder, simulator, ingen telefon.
**Godkända i bild:** 20 (båda företagen; foton och dokument nämns), 21, 23, 24 (rubriken, även "Listening modes (beta)"),
25 (Kostar krediter, Fyll på), 27. **16** är ett test utan bild; grönt i CI enligt Schrutes rapport.
Inga nya fel i de bilderna. 5.1.1-läsningen av 20 och 24 är Oscars.

---

### 31. Påfyllning 27 dec (30–34)
Verifierat i koden och i `docs/HJALP.md` på `next` 5b6233dd; skärmarna ur punkt 15:s bilder. Inte verifierat: telefon,
och vad ett prov kostar i verkligheten (34). 28–29 har inte landat.

**29 godkänd** (27 dec): "for year 8" står i `Localizable.xcstrings` och `en.json` (verifierat i koden, ingen bild sedd).

---

### 32. Punkt 28: mörkt läge och största text (granskad 28 dec)
`fable/screens-p28-*` (simulator). Jag har tittat på ett urval: tolv av skärmarna i Fables fyndlista, i största text på
svenska. Mörkt läge har jag inte sett själv; Fable rapporterar inga fel. Nya punkter: 35–37.
**Ingen punkt:** `first` ("Fråga vad som helst") och `firstConsent` visas inte längre för någon (D354). Skärmar som bara
behöver skrollas i största text räknas inte som fel. Inställningars ordbrytning ligger i Schrutes fil: tas med i 37:s omgång
om den går med samma medel.

---

### 33. Punkt 30–37 granskade, påfyllning 38–45 (28 dec)
- **30–33 godkända:** avsnittet Säg i AirPods stämmer med fältet i bild, påminnelser, vändkort, välkomstkrediter och
  Bjud in står med, och `K33HelpNamesTests` binder knappnamnen (den fångar inte "Spela nu"). Beteendet bakom varje mening
  har jag inte provat.
- **34 godkänd** med gränsfallet i 45. **35–36 godkända** i bild (`fable/screens-p35-ax*`, sv/en).
- **37 inte verifierad:** ingen bild (41).
- Välkomstkrediterna kräver att serverns App ID är satt (Schrutes rapport): för Kevin före släpp, ingen punkt här.

---

### 34. Punkt 38–41 och 45 granskade, nya 46–52 (28 dec)
- **38, 40, 41 godkända** i bild (`fable/screens-p40-41-ax-a1`, `p38-45-a1`, simulator, sv i bild).
- **39 godkänd** för hjälpen; appens egna två "konto"-rader togs inte med (mitt förbiseende i 39): punkt 46.
- **45 godkänd** på tabellen, testerna och `repNewFits`; inte provad med ett riktigt nytt konto.
- Tre Fable-punkter efter 44 är bara två (51, 52): jag hittade inte fler som håller.

---

### 35. Punkt 42–44 granskade (28 dec)
**42, 43 och 44 godkända** i bild (`fable/screens-p42-def-c3`, `p42-ax*-c2`, simulator, sv/en): Starta prov har kant och
ser tryckbar ut, bandet säger "Lägg till mer", och korten i Skolans prov delar inga ord i största text. Inget nytt fynd.

---

### 36. Punkt 46–52 granskade, nya 53–61 (29 dec)
- **46–52 godkända.** Sett i bild (`fable/screens-p46-50-a1`, `p50-ax-a1`, `p42-s51-c2`, simulator): AI-bladet, hela tal,
  hela widgetrubriken, Skolans prov och Välj skola. 47 och 48 på testerna i CI enligt Schrute. Dela-raden inte sedd (60).
- Supportsidans "sparas på ditt konto … ny telefon" (min fil) är rättad, sv/en. Inte driftsatt av mig.
- VoiceOver-punkterna (55, 57, 59) kommer ur koden. Ingen VoiceOver-körning på telefon.
- Inga Beslut-punkter.

---

### 37. Punkt 54, 56, 58, 60 granskade, nya 62–67 (29 dec)
- **54 och 56 godkända** (texten läst; VoiceOver-svepen inte provade på telefon). **58 godkänd** för Fortsätt öva;
  den andra widgeten saknas (63). **60 godkänd** i bild (`fable/screens-p60-a1`, sv/en), och därmed delningsraden i 46.
- 62, 64 och 67 kommer ur koden, inte ur bild eller telefon. Inga Beslut-punkter.

---

### 38. Punkt 53, 55, 57, 59, 61 granskade (29 dec)
- **53 och 61 godkända** i bild (`fable/screens-p42-s53d-c3`, `-s53x-c1`, `-s53a-c2`, simulator).
- **55, 57, 59 godkända** på testet `P55To59VoiceOverTests` och bygget; VoiceOver inte körd på telefon.
- Nya: 68–69 (Schrute).

---

### 39. Punkt 62–69 granskade; läget för 1.1 (30 dec)
- **62–69 godkända.** Sett i bild (simulator): 65 (`fable/screens-p65-a2`, `-ax-a2`), 66 och banderollen utan nät
  (`p42-s66-c1`). 63 och 68 lästa; 62, 64, 67 och 69 på test och CI. Kamera och VoiceOver inte provade på telefon.
- **Designen i appen är i stort sett färdig.** Mina senaste fynd är småsaker (73). Därför fem punkter och inte 8–10;
  jag fyller inte på med påhittat. Det som står kvar finns i rapporten.

### 40. Punkt 73 granskad (30 dec)
- **Godkänd** (simulatorbild `fable/screens-p42-s73-c3`, sv/en): utan nät står ingen andra rad om nätet under frågorna. 70–72 och 74 inte landade.

### 41. Punkt 70, 71 och 74 godkända; orden för punkt 18 (D375, 30 dec)
- **70, 71, 74 godkända** på rapport, test och grönt bygge (52807470382). Ingen bild av den nya raden för många rader.
- **Orden för 18**, sv: "Tryck 1 gång för svaret på A-nivå." / "Tryck 2 gånger för ett kort svar på A-nivå, en till två meningar."
  En: "Press once for the long answer." / "Press twice for the short answer, one to two sentences." **Inte "A-level"** på
  engelska: det är namnet på en brittisk examen. Hjälpen (även rad 90–91) och `HelpService` följer med.

### 42. Punkt 72 godkänd; App Store-bilderna byggda (31 dec)
- **Godkänd** (simulator, sv/en): rätt språk, inga fel- eller väntrader. Nio bilder × två språk i `docs/appstore/sv` och `en`
  med nya rubriker (`docs/appstore/README.md` §1). Inget uppladdat.

### 43. Taken för största text (Fables fråga, 31 dec)
- **Behåll taken (AX1/AX2) i 1.1**; rätta bara text som klipps (D374). Kostnaden: den med större text än så får inte
  större text på de skärmarna, så SYSTEM.md §10 uppfylls inte helt. Lyfts i versionen efter 1.1, skärm för skärm.

### 44. Spelarkortet godkänt; två fel vid största text (31 dec)
- **Spelarkortet godkänt** (`fable/screens-p42-sax2-c1`, SE, sv/en): knapparna på egen rad, tiden syns hel.
- **Fel, sett i Tobys bilder** (`toby/d374-en-largest`): punkt 76 och 77.

### 45. Punkt 18 godkänd (31 dec)
- **Godkänd** (`fable/screens-p18-a2`, sv/en, vanlig text): "svaret på A-nivå" och "the long answer" står hela.
  Vid största text (`-p18-ax-a1`) syns bara början av listan; överlappet med symbolen är punkt 83.
- 78–80 enligt D377; 81–82 är Oscars L1 och L2 med mina ord; 83 ur Schrutes rapport.

### 46. Punkt 76 och 80 godkända (31 dec)
- **76 godkänd** (`fable/screens-p42-s76b-c1`, SE, sv/en): räknaren på egen rad, "Didn't know" helt.
- **80 godkänd** på rapport och grönt bygge (52946695907). Serverraden och stegknappen inte sedda i bild.

### 47. Punkt 75, 77, 78 och 79 (31 dec)
- **75, 78, 79 godkända** på Schrutes rapport och grönt bygge (52940584813); inte sedda i bild. **77 struken** med rätta:
  skärmen går inte att nå i 1.1.
- 40-sidorsraden är punkt 84.

### 48. Punkt 81–84 (31 dec)
- **81 och 82 godkända** (`fable/screens-p81-a1`, sv/en): båda företagen namngivna, inget "leverantör" kvar i det som syns.
- **83 godkänd** (`fable/screens-p83-ax-a1`): symbolen går inte in över orden.
- **84: Schrutes ord står kvar** ("Filen har för många sidor. EarMind läser de första 40." och raden för Nytt prov). "Filen"
  är lättare än mitt "Pdf:en". Ingen ny felrad. Läst i koden och `en.json`; raden är inte sedd i bild.
- Inget kvar att granska. 1.1 är klar i designen (D374).
