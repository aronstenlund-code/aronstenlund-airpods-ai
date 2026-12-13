# Vändkort (N6) och läsbar bredd på iPad – design för 1.1 (Kelly (moln), Ke110, D334, 2026-12-13)

Gäller grenen `next` (1.1). Allt följer SYSTEM.md §0 (Apple-stil) och repetition.md §4. **Skisser, inget byggt, inget
provat på telefon.** Bilder: `bilder/vandkort/` (ljust | mörkt), källa `_src/vandkort.html` + `_src/vandkort.js`,
rendera med `node docs/design/_src/vandkort-render.js`. Exempelprovet är påhittat.

Vem bygger: **Angela Schrute** gör kärnan i vändkorten (kortleken, vad som sparas, vägen in från provets skärm och
själva skärmen). **Angela Fable** gör iPad-bredden i alla vyer och kontrollerar att vändkorten följer den. Hon
granskar också vändkorten mot den här filen.

---

## Del 1. Vändkort

### 1.1 Vad det är
Provets frågor som kort att trycka igenom, **utan ljud** (i biblioteket, på bussen, när AirPods inte är med).
Framsidan har frågan och baksidan svaret. Du säger själv om du kan svaret. Inga AirPods, inget ljud, inga anrop
till servern och inga krediter (D334, D323). Allt sparas bara på telefonen.

Den gamla A46-vyn (`Features/Listening/FlipCardsView.swift`) hör till lyssnarlägenas studiekort. Den här
designen gäller provens frågor i upprepningsflödet (Nytt prov, delade och publicerade prov). Delar av
A46-koden går säkert att använda igen (vändningen, kortleken), men utseendet och orden kommer härifrån.

### 1.2 Vägen in (`ingang.png`, `ingang-kvar.png`)
- På provets skärm (`DrillView`) kommer en ny rad **överst i listan, ovanför Frågor**. Den har symbolen
  `rectangle.on.rectangle` i en ruta med accentfärg, rubriken **Vändkort** och en undertext. Raden öppnar
  vändkorten som `fullScreenCover`.
- Undertexten är "Öva utan ljud, ett kort i taget." Om det finns kort som inte satt förra gången står det i
  stället "6 kort att öva mer på" (1: "1 kort att öva mer på").
- **Starta prov** är fortfarande den enda fyllda knappen. Ingenting läggs i Mer-menyn eller på Start.
- Raden finns bara när provet har minst en fråga. Den finns också när ljudet inte är klart, eftersom korten inte
  behöver ljud.
- Spela in själv-lekar (egna inspelningar) får inga vändkort i 1.1. De har ofta ingen text.

### 1.3 Framsidan (`framsida.png`)
- **Överst:** till vänster krysset (Stäng, `xmark`). I mitten står rubriken "Vändkort" och under den provets namn
  (`.navigationSubtitle`). Till höger står "7 av 20". Under det finns en tunn `ProgressView` i accentfärg.
- **Kortet** har kortfärgen `secondarySystemGroupedBackground` mot `systemGroupedBackground` och hörnradien 20.
  Det har ingen skugga och ingen ram (SYSTEM §0.5).
  - Överst står etiketten "Fråga" (`.footnote`, `LumenColor.secondaryText`), och under den frågan i `.title.bold()`.
  - Längst ner på kortet står "Tryck på kortet för att vända det" (`.footnote`, `LumenColor.secondaryText`).
- **Hela kortet är en knapp.** Under kortet ligger den fyllda knappen **Visa svar**, fast nederst
  (`safeAreaInset`). Den gör samma sak som ett tryck på kortet, för den som inte ser att kortet går att trycka på.
- Krysset stänger direkt, utan "Är du säker?". Platsen sparas (1.6).

### 1.4 Baksidan (`baksida.png`)
- Etiketten "Svar", och under den frågan i liten text (`.subheadline`, `LumenColor.secondaryText`), så att man minns vad som
  frågades.
- **Svaret i `.title3`.** Första meningen, alltså det korta svaret (D145), är halvfet och resten vanlig, som i
  spelaren. Långa svar rullar inuti kortet. Knapparna stannar nederst.
- Längst ner på kortet står "Tryck på kortet för att se frågan". Ett tryck vänder tillbaka.
- Två knappar i bredd: **Inte än** (`.bordered`) till vänster och **Kan** (`.borderedProminent`) till höger.
  Båda tar fram nästa kort med framsidan upp.
- **Utan svar** (en fråga användaren har lagt till men inte skrivit svar på): kortet visar "Inget svar än." i
  `LumenColor.secondaryText`, och under det "Skriv svaret i frågelistan.". Kan och Inte än finns kvar.

### 1.5 Vändningen och känslan
- Kortet vänder sig runt den lodräta axeln på cirka 0,3 s (halva varvet in, ytan byts, halva varvet ut). Det är
  samma rörelse som i A46.
- Med **Minska rörelse** tonar ytan över i stället (0,15 s).
- Nästa kort tonar in. Det glider inte, och det finns ingen svepgest i 1.1: knapparna räcker, och ett svep
  kan blandas ihop med "tillbaka".
- Ingen haptik på Kan eller Inte än (SYSTEM §0.6: haptik bara när något hände utanför skärmen).
- Inga ljud. Spelar ett prov redan i AirPods när vändkorten öppnas, fortsätter det. Vändkorten rör inte spelaren.

### 1.6 Ordning, vad som sparas, hur man slutar
- **Ordningen** är provets egen ordning (D143), men de kort som var **Inte än** förra gången kommer först.
- **Sparas på telefonen per prov:** vilka frågor som senast fick Inte än, och var man var i varvet (kort 7 av 20).
  Kan på ett kort tar bort det ur Inte än. Ingenting skickas till servern och ingenting räknas som ett
  provsvar någon annanstans.
- **Avbryter man mitt i** med krysset, öppnas samma kort nästa gång (inget blad som frågar, SYSTEM §0.5).
  Ändras provets frågor under tiden (tas bort, läggs till, får ny ordning), börjar varvet om från början.
- **Ett varv är slut** efter sista kortet. Då visas sammanfattningen (1.7). Nästa öppning börjar ett nytt varv.

### 1.7 Slut på korten (`klart.png`, `klart-alla.png`)
- Rubriken i `.title.bold()`: "Du kan 14 av 20."
- **Några satt inte:**
  - Raden under rubriken: "De 6 du inte kan än kommer först nästa gång."
  - Sektionen "Inte än" listar frågorna. Listan rullar om de är många.
  - Den fyllda knappen **Öva på de 6 igen** startar ett varv med bara dem. Under den finns textknappen **Klar**.
- **Alla satt:**
  - Rubriken är "Du kan alla 20."
  - Raden under rubriken: "Nästa gång börjar korten från fråga 1."
  - Den enda knappen är **Klar** (fylld).
- Varvet med bara de som inte satt slutar likadant ("Du kan 4 av 6."). Det räknar bara de korten.

### 1.8 Tomt läge (`tomt.png`)
Om provet inte har några frågor när korten öppnas (de togs bort, eller ett delat prov är tomt):
`ContentUnavailableView` med symbolen `rectangle.on.rectangle`, rubriken "Inga frågor än", texten "Lägg till
frågor i provet, så blir de vändkort." och knappen **Stäng**. Raden på provets skärm visas inte när provet saknar
frågor, så det här är ett skydd och inte det vanliga.

### 1.9 Största text, VoiceOver, mörkt läge (`storsta.png`)
- **Från `.accessibility1` och uppåt:**
  - Knapparna staplas lodrätt (`ViewThatFits`), med **Kan** överst.
  - Rubriken uppe blir bara "7 av 20".
  - Kortet rullar inuti, och inga ord kapas mitt i (SYSTEM §10).
- **VoiceOver:**
  - Kortet är en knapp. Etiketten är "Fråga: …" eller "Svar: …" och tipset är "Visar svaret" eller "Visar frågan".
  - När kortet vänds flyttas fokus till svaret.
  - Positionen läses som "Kort 7 av 20".
  - Kan och Inte än har sina egna ord som etikett.
- **Mörkt läge** använder systemfärgerna. Fyllda knappar har mörk text på #7F9BFF (A95).

**Grå text på kortet (Fable 13 dec):** etiketterna, tipsen och den lilla frågan på baksidan har appens grå
`LumenColor.secondaryText`, inte systemets `.secondary` (3,8:1 på vitt). Det är samma grå som på de äldre provskärmarna
efter D334: 5,9:1 på grå grund och 6,6:1 på vitt, med Öka kontrast #45454B / #C7C7CE.

### 1.10 Orden (sv → en)
| Svenska | English |
|---|---|
| Vändkort | Flashcards |
| Öva utan ljud, ett kort i taget. | Practise without sound, one card at a time. |
| %d kort att öva mer på | %d cards to practise more (1: 1 card to practise more) |
| Fråga / Svar | Question / Answer |
| Tryck på kortet för att vända det | Tap the card to turn it |
| Tryck på kortet för att se frågan | Tap the card to see the question |
| Visa svar | Show answer |
| Kan | I know it |
| Inte än | Not yet |
| 7 av 20 (VoiceOver: Kort 7 av 20) | 7 of 20 (VoiceOver: Card 7 of 20) |
| Inget svar än. Skriv svaret i frågelistan. | No answer yet. Write the answer in the question list. |
| Du kan 14 av 20. | You know 14 of 20. |
| De 6 du inte kan än kommer först nästa gång. | The 6 you don't know yet come first next time. |
| Inte än (sektion) | Not yet |
| Öva på de 6 igen (1: Öva på den igen) | Practise those 6 again (1: Practise it again) |
| Du kan alla 20. | You know all 20. |
| Nästa gång börjar korten från fråga 1. | Next time the cards start from question 1. |
| Inga frågor än / Lägg till frågor i provet, så blir de vändkort. | No questions yet / Add questions to the quiz and they become flashcards. |
| Stäng / Klar | Close / Done |

Den engelska strängen "Vändkort" är i dag "Flip cards" (A46, Inställningar). I 1.1 blir den **Flashcards**, eftersom
det är ordet engelsktalande elever söker på. Inställningsraden följer med.

---

## Del 2. Läsbar bredd på iPad

### 2.1 Varför
Appen är i dag bara för iPhone (`TARGETED_DEVICE_FAMILY: "1"`), men på iPad-simulatorn fyllde den ändå hela bredden
(Fables D313-rapport §5). På 820–1180 punkter blir raderna i listor och texter för långa att läsa (över 120 tecken
per rad). Om 1.1 ska finnas för iPad (`"1,2"`) är det **Deangelos och Arons beslut**. Designen gäller i båda fallen.

### 2.2 Regeln (`ipad-prov-*.png`)
- **Allt innehåll ligger i en spalt i mitten, högst 672 punkter bred.** Det är systemets läsbara bredd vid
  standardtext. Spalten växer med Dynamic Type (`@ScaledMetric`, bas 672 vid `.large`), och bakgrunden går ut till
  kanterna.
  - Det gäller listor och formulär (`.contentMargins(.horizontal, …, for: .scrollContent)`, så att listan själv
    rullar ända ut till kanten), texter (Säg-kortet, uppläsningen, svaren) och spelaren.
  - Ett ställe i `Shared/` sköter det, till exempel `.readableColumn()`. Det räknar ut marginalen från bredden.
    Ingen skärm får egna siffror.
- **Huvudknappen nederst** följer spalten men blir högst 440 punkter bred och centreras. Det gäller också två
  knappar bredvid varandra.
- **Smalare än 672 + 2 × 20 punkter** (iPhone, delad skärm, Slide Over, Stage Manager med smalt fönster) ser allt ut
  precis som i dag. Regeln bygger bara på bredden, inte på `horizontalSizeClass` eller enhetstyp.
- **Stående och liggande** följer samma regel. Liggande blir det mer luft på sidorna, inget mer. Inga två spalter
  och ingen sidopanel i 1.1.
- **Blad (`sheet`)** blir på iPad systemets formulärblad (`.presentationSizing(.form)`). Halvblad (detents) ser ut
  som systemet visar dem. Inget eget.
- **Kamera, dokumentskanner och bildväljare** är systemets egna och lämnas som de är.

### 2.3 Skärmar som behöver något mer
| Skärm | Vad |
|---|---|
| Spelaren | Frågan (`.largeTitle`) i spalten, centrerad. Ringen har samma storlek. Avsluta är högst 440 punkter. Liggande på iPad: frågan högst 3 rader, sedan rullar den. |
| Säg i AirPods | Textfältet och raden ovanför tangentbordet ligger i spalten. Raden ovanför tangentbordet följer spalten, inte hela bredden. |
| Uppläsningen | Texten i spalten, så att raderna blir cirka 60–70 tecken. |
| Vändkort (`ipad-vandkort-*.png`) | Kortet är högst 560 punkter brett och centreras lodrätt på skärmen. Knapparna är högst 440. Liggande rullar kortet om svaret är långt. |
| Start | Listan i spalten. Verktygsraden nederst (Nytt prov) är systemets egen och lämnas. |
| Butiken, krediterna | I spalten. Prisknapparna behåller sin storlek. |

### 2.4 Vad som inte ändras
Inga nya färger, typsnitt eller ord. Ingen iPad-ikon i den här punkten. Ikonstorlekarna i Assets kommer om iPad
blir ett mål (Kelly tar fram dem då). Butiksbilder för 13 tum behövs bara om iPad blir ett mål (docs/appstore).

### 2.5 Så prövas det
- Fables bildkörning på iPad (A16) stående, och Tobys XCUITest som vrider till liggande (T76/T77).
- Varje skärm i 2.3 ska fotas i ljust och mörkt, och en gång med största text.
- Spaltens kanter ska ligga lika på alla skärmar. Sidorna lagda ovanpå varandra ska visa samma marginal.
