# D313: Tobys öppna fynd i mina vyer, och tillgängligheten i Säg i AirPods och Nytt prov

Angela Fable (moln), 2026-12-09. Uppdrag från Deangelo 17:18 (D313, inom funktionsstoppet D307): ta Tobys öppna
fynd i mina vyer, äldst först; gå igenom tillgängligheten i Säg i AirPods och Nytt prov (VoiceOver-etiketter,
största text, kontrast, och att inget hoppar vid övergångar); Kellys textrader när de kommer. Inga nya funktioner.

**Läget: på main (D316). iOS-bygget på min gren är grönt i sin helhet, T71 grön 5/5. Inget är provat på telefon, och VoiceOver har inte lyssnats på.**

## 1. Tobys öppna fynd i mina vyer (äldst först)

Det fanns inga öppna fel riktade till mig, men fem anteckningar som rör mina vyer, och ett fynd i en vy som är min
fast det låg hos Angela Schrute.

| När | Vad | Vad jag gjorde |
|---|---|---|
| 2 dec | Sista raden i Nytt prov ("Gör med ChatGPT") står till hälften under knappen innan man rullar | **Inte ändrat.** Listan är längre än skärmen; den halva raden visar att det går att rulla, och raden nås med en rullning. |
| 5 dec | Ingen "Du kan låsa telefonen"-rad före första Spela | **Avsett.** Raden sägs inte förrän det är provat på telefon (Kelly Ke93, D209; `SayText.saysLockLine = false`). |
| 5 dec | "Fota sidor" saknas i +-menyn | **Avsett.** Den heter "Fota anteckningar" sedan A171 (Ke98). |
| 5 dec | Texten från en länk började inte spela | **Avsett.** Texten läggs i fältet, och Spela är ett eget tryck. |
| 5 dec | "EarMind skriver" står under bladet medan det frågar, fast inget har skickats | **Rättat.** Svarets plats visas inte medan bladet om tredjeparts-AI är uppe (`HelpChatView.showsAnswerPlace`). Sett i T71 (48345244391): "'EarMind skriver' seen false". |
| 5 dec (T71) | En skriven fråga i hjälpchatten blir kvar i fältet efter Skicka | **Rättat så långt loggen räcker – se nedan.** |

### Den skrivna frågan i hjälpchatten (T71)

- **Orsaken söktes först.** Jag lade in loggrader i `HelpChatView` (trycket på Skicka, retur i fältet, och vad en
  fråga gör – bara längden, aldrig orden) och körde Tobys `apptest-t71.yml` mot min gren (48345244391).
- **Vad loggen visade:** för de två tryckta förslagen kom raden "Help: a question …". För den skrivna frågan kom
  **ingen** rad: varken appens Skicka-knapp eller fältets submit anropades. Tangentbordets egen skicka-tangent har
  samma ord ("Skicka") som appens knapp, och fältet har flera rader; där kom tangenten inte som en submit.
- **Rättat:** (1) en ny rad som skrivs sist i fältet räknas som tangentbordets skicka-tangent, och frågan före den
  skickas (`HelpChatView.typedSend`; en inklistrad text med rader i lämnas); (2) appens egen Skicka-knapp har
  id:t `help.send` och fältet `help.field`, så att ett test kan skilja knappen från tangenten.
- **Resultat: T71 grön 5/5** mot min gren (48352031292, appen från 1389fabe, simulatorn; **verifierat i CI**).
  Appens logg för den skrivna frågan: "Help: the keyboard's send key came as a new line (21 characters)" →
  "Help: a question …" → "Third-party AI: the sheet is shown (help)". Testets tryck på "Skicka" träffade alltså
  **tangentbordets** skicka-tangent, som bara gav en ny rad; nu skickar den frågan, och bladet kommer före något
  skickas. Appens egen Skicka-knapp blev aldrig tryckt i någon av körningarna, så den har inte visats vara trasig.
  En körning däremellan fick ingen byggmaskin (noll steg) och startades om.

## 2. Tillgängligheten i Säg i AirPods och Nytt prov

### Hur det granskades

- **Automatiskt:** XCTests tillgänglighetsgranskning (samma kontroller som Accessibility Inspector) på 19 scener, på
  iPhone 17 Pro i vanlig text och iPhone SE i största text (`a11y-pictures.yml`, körning 48352150796, commit
  1389fabe; fynd, träd och bilder på grenarna `fable/a11y-d313-17pro` och `fable/a11y-d313-se-ax5`).
- **I koden:** etiketter, träffytor och vad som animeras, och kontrasten i det mörka Säg-kortet räknad ur färgerna.
- **Inget på telefon, och VoiceOver har inte lyssnats på.**

### Rättat

1. **Raderna under När? och Hur länge? hoppade** när en rad kom eller gick ("Det börjar …", "Du får en påminnelse
   …", "I 1 tim 30 min. …"). De rör sig nu med kortets vanliga mjuka rörelse, i skrivkortet och på bandet, och
   med Minska rörelse blir det en kort toning.
2. **Krysset som tar bort en fotad sida i Nytt prov** hade en träffyta på symbolens 22 punkter; den är nu 44.
3. **Klippens knappar på bandet sa samma sak för varje klipp** ("Lyssna", "Mer om klippet"). De säger nu vilket
   klipp: "Mer om klippet, Fotosyntesen".

### Försökt och taget tillbaka

- **Titeln på en avstängd huvudknapp** ("Skapa frågor" i Nytt prov innan något material finns) går knappt att
  läsa; granskningen säger "Contrast failed", och i bilden är den cirka 1,6:1. Jag gav titeln en egen färg
  (textfärgen i 60 %), men en andra granskning (48361324722) visade att det inte hjälpte: systemet tonar ner hela
  titeln på en avstängd fylld knapp oavsett färg, så min färg gjorde den snarare blekare. **Ändringen är
  tillbakatagen; knappen ser ut som före.** Att få den läsbar kräver en egen knapp i stället för systemets, och
  den används på 16 skärmar – det gör jag inte under funktionsstoppet utan ett beslut. Raden under knappen säger i
  full textfärg varför den är avstängd ("Lägg till minst en sida, bild eller text."), och utseendet är systemets
  eget för en avstängd knapp. Bild: `d313-avstangd-knapp-efter-forsoket.jpg`.

### Granskat utan ändring

- **Kontrasten i det mörka Säg-kortet** (räknad): text 15,3:1, andratext 9,9:1, accentfärgad text 7,1:1, text på
  upphöjd yta 12,0:1, på vald yta 10,3:1, svart på Spela-knappen 8,0:1, platshållare 6,1:1. Allt över 4,5:1.
- **Granskningens övriga kontrastfynd** är text som delvis ligger under den genomskinliga bottenraden när sidan
  inte är rullad ("Mer", "Lägg till fler", sista raderna i Nytt prov), fältet i Säg (dess egen text är genomskinlig
  medan den skarpa texten visas ovanpå, Ke104), och rubriker och andratext på Start utanför de två skärmarna.
- **"Text kapad"** gäller etiketter med symbol ("eller fota en sida", "Lägg till fler", "Välj video", väntekortets
  rad), som i bilderna står hela, och namn som kapas med avsikt (klippets första rad, texten på spelkortet).
- **"Textstorleken kan inte ändras"** (flest fynd) är de avsiktliga taken: kortets knappar växer till den andra
  tillgänglighetsstorleken och bottenraderna till den första, som systemets egna rader (A95, A148, A153).
- **Väljaren Frågor / Läs upp texten** i Nytt prov växer inte med texten. Den är systemets egen kontroll.
- **VoiceOver i koden:** de tre valen, kortets rubrik och stängknapp, fältet, svaren (med vald-markering),
  huvudknappen, inspelningsknappen, hjulen och bladet har namn; symboler som bara upprepar texten är dolda.

## 3. Kellys textrader ("D313 – tydligare ord", 9 dec)

Sju rader, bara ord. Fyra och en halv ligger i mina vyer och är inlagda (test först). En och en halv ligger i Angela
Schrutes filer och är gjorda av henne, och en (hela tal för krediter) har Kelly återkallat eftersom den går emot D222.

| # | Kellys rad | Läget |
|---|---|---|
| 1 | Skriv åt mig, engelska: rubriken kapades ("What should it be abo…") → "What's it about?" | **Inlagt.** |
| 2 | Medan ljudet görs var Spela grå med bara ett snurrhjul → "Gör ljudet …" / "Creating audio …" | **Inlagt** (`SayStartText.playTitle`). Inte medan bladet om tredjeparts-AI är uppe, och raden ovanför tangentbordet behåller knappens egna ord. |
| 3 | Spelkortet: "Spelar i AirPods · Astrid · Stycke 2 av 2" → utan röstnamnet | **Inlagt** (`SayText.shownVoice`). **Avvikelse:** "Telefonens röst" visas fortfarande när telefonen läser – det är därför det låter annorlunda, och Tobys NotesFlowTests läser den raden. VoiceOver säger röstens namn som förut ("Spelar i AirPods med Astrid, …"); Tobys T36 läser det. |
| 4 | Nytt prov: "Provets namn" → "Provets namn (valfritt)" | **Inlagt.** |
| 5 | Nytt prov, krediter: hela tal ("cirka 2 000 krediter. Du har 1 500.", "3 300 krediter kvar.") | **Återkallad av Kelly 22:15.** Raden går emot Arons D222 (korta tal för krediter utom i Krediter-bladet); "2,0k" och "3,3k krediter kvar" står kvar. |
| 6 | Inställningar › Avancerat: "Tempo i proven" och fotnoten om rösten | **Gjort av Angela Schrute**, på main (a9dd2847). |
| 7 | Påminnelser: "pluggat" → "övat" / "practiced" i båda | **Min halva inlagd** (`ReminderViews`, två rader). Den sammanslagna fotnoten i `SettingsView` är **gjord av Angela Schrute**, på main (a9dd2847). |

## Tester och bygge

- **Test först** för det som har logik: `A184AIDisclosureTests.theHelpChatSaysNothingIsBeingWrittenWhileTheSheetIsUp`
  och `theKeyboardsSendKeySendsTheQuestion`; `A178RecordAgainTests.aClipsButtonsSayWhichClipTheyAreFor`;
  `A177AnyTimeViewsTests.spelaSaysThatTheSoundIsBeingMade`; `A173SayStartTests` (spelkortets rad utan röstnamn,
  den engelska frågan). Rörelserna, träffytan och orden i påminnelserna har inga enhetstester.
- **iOS build 48405399423 på min gren grön i sin helhet (enhetsbygge utan varningar, alla enhetstester, App Store-arkivet)** (commit fc3c0396: mina ändringar tillsammans med main:s A187 och Angela Schrutes D313; verifierat i CI). Före det 48372330855 (673e6518), också grön.
- **T71 grön 5/5** mot min gren (48352031292, appen från 1389fabe; verifierat i CI, simulatorn).
- Flera körningar i kväll fick ingen byggmaskin (noll steg) och startades om. En gång avbröt min egen bevakning ett
  bygge som gick, genom att starta om ett äldre; det kostade en halvtimme och ingenting annat.
- Beslutet står som D316.

## Bilder

I `reports/2026-12-09-d313-bilder/` (verifierat i CI-bilderna, inte på telefon):

- `d313-kellys-rader-se-storsta-text-1.jpg` – iPhone SE, största text: "What's it about?" ryms i Skriv åt mig,
  spelkortets rad utan röstnamn ("Spelar i AirPods · Stycke 2 av 2", svenska och engelska), "Provets namn
  (valfritt)" (Fable screens 48372437014, commit 673e6518).
- `d313-kellys-rader-se-storsta-text-2.jpg` – påminnelsens fråga och Inställningar › Påminnelser, svenska och
  engelska. Raden med "övat" står under bildens kant i största text; orden är belagda i katalogen och koden.

- `d313-spela-sager-gor-ljudet-se-storsta-text.jpg` – Spela säger "Gör ljudet …" / "Creating audio …" medan
  ljudet görs (Fable screens 48405488679).

Granskningens bilder: `d313-granskning-17pro-fore.jpg` och
`d313-granskning-se-storsta-text-fore.jpg` (granskningens egna bilder), och `d313-avstangd-knapp-efter-forsoket.jpg`
(Nytt prov med den avstängda knappen under försöket med egen färg, 17 Pro och SE i största text).

## Kända brister och risker

- **Inget är provat på telefon, och VoiceOver har inte lyssnats på.** Det som sägs om etiketter kommer ur koden
  och ur granskningens träd.
- Rörelserna (punkt 2) är inte sedda i en inspelning.
- Den avstängda huvudknappens titel är fortfarande svår att läsa (se ovan). Kelly har avgjort att den lämnas så.
- Nattsvitens T27 och T29 var röda 8 december. Ingen appkod har ändrats sedan 5 december, så felet ligger inte i
  appens kod; Toby har fått en rad.

## Farhågor

Inga.

## Kvar / nästa session

- Länken till /integritet i bladet, när Kelly säger att sidan är publicerad.
- Kellys textrader när de kommer.
- Tobys test kan nu trycka på appens egen Skicka-knapp (`help.send`); den har aldrig blivit tryckt i en körning.

## Tillägg 2026-12-10 00:25 – efter Kellys granskning av bilderna (22:45)

- **Kelly godkände bilderna** utom en sak: engelska "Creating audio" kapades i Spela-knappen i största text.
  **Ändrat:** engelskan är "Making audio …", knappen blir så hög som orden kräver, och de tre punkterna håller
  ihop med ordet före (annars stod "…" ensam på en egen rad). Testerna (`A177AnyTimeViewsTests`,
  `Ke91RepetitionWordsTests`) ändrades först. Samma engelska ord står nu också på spelkortet medan ljudet görs.
- **Bild:** `d313-making-audio-se-och-17pro-storsta-text.jpg` (Fable screens 48419392792 och 48422017361, commit
  079d80b8). På iPhone SE bryts titeln som "Making / audio …". **Den nedre raden ligger under appens bottenrad i
  bilden**, så hela knappen syns inte utan att rulla; på iPhone 17 Pro i största text står knappen under bildens
  kant. Att ingen rad kapas inne i knappen är alltså **inte sett i bild** – det följer av koden (titeln får sin
  egen höjd).
- **Den avstängda huvudknappen lämnas som den är** (Kelly: avstängda kontroller är undantagna kontrastkravet, och
  raden under förklarar). Ingen egen knapp, och inget beslut behövs. "Telefonens röst" på spelkortet står kvar.
- **iOS build 48419394957 på min gren grön i sin helhet (enhetsbygge utan varningar, alla enhetstester, App Store-arkivet)** (commit 079d80b8; verifierat i CI). Main-bygget 48410209779 för landningen 22:31 (5933fbc9) är också grönt.

## Tillägg 2026-12-10 02:10 – samma granskning av mina nyare vyer

Efter Deangelos rad 00:15 ("resten av tillgänglighetsgenomgången"): anteckningarna, Spela in själv, hjulen, bladet
om tredjeparts-AI och väntelägena, 17 scener på iPhone 17 Pro och iPhone SE i största text (`a11y-pictures.yml`,
körning 48438112973, commit c5106bd3; grenarna `fable/a11y-d313c-17pro` och `fable/a11y-d313c-se-ax5`).

**Rättat (fyra verkliga fynd):**

1. **"Inte nu" i erbjudandet om Spela in själv** ("Slut på krediter?") hade en träffyta på 49 × 19 punkter
   (granskningen: "Hit area is too small"). Ramen på 44 punkter låg utanför knappen, så bara orden gick att träffa.
   Knappen är nu hela raden, en finger hög.
2. **Samma fel i påminnelsens fråga** ("Vill du ha en påminnelse?" › Inte nu), hittat i koden med samma mönster.
3. **Bladet "Kolla texten" efter ett foto, största text:** de två raderna överst kapades ("Bilden sparas int…",
   "Prickade rader v…"). De kapas aldrig nu; texten under ger vika.
4. **Samma blad:** knappen "Fota en sida till" kapades till "Fot a…" bredvid sidantalet. I de största
   textstorlekarna står sidantalet under knappen, och knappens ord får ta två rader.

**Granskat utan ändring:**

- **Bladet om tredjeparts-AI på iPhone 17 Pro:** sex varningar "kan kapas vid större text". På de större
  storlekarna tar bladet hela höjden och rullar; granskningen på iPhone SE i största text har ingen sådan varning.
- **Spela in själv medan ett kort spelas in:** de andra kortens "Spela in igen" och tider är grå. De är avstängda
  just då (undantagna kontrastkravet, som den avstängda huvudknappen).
- **Hjulen:** "text som inte nås" gäller hjulens grannrader, som systemet tonar ut.
- Övriga kontrastfynd är rubriker och andratext på Start under den genomskinliga bottenraden, som i första
  omgången.

Bilder före: `d313-nyare-vyer-17pro-fore.jpg` och `d313-nyare-vyer-se-storsta-text-fore.jpg`. Bild efter:
`d313-nyare-vyer-efter.jpg` (från vänster: Kolla texten på iPhone SE i största text och på iPhone 17 Pro,
erbjudandet om Spela in själv på 17 Pro och på SE i största text, frågan om påminnelse).

**Bygge och granskning efter (verifierat i CI, inget provat på telefon):**

- iOS build 48443558066 på min gren (f53fd621) grön i sin helhet: enhetsbygge utan varningar, alla enhetstester,
  App Store-arkivet.
- Granskningen körd om på de fyra scenerna (48443556934, grenarna `fable/a11y-d313d-17pro` och `-se-ax5`):
  "Inte nu" i erbjudandet är 340 × 42 pt på 17 Pro (hela radens bredd; varningen om träffytan är borta) och
  erbjudandet har 0 fynd på SE i största text; "Inte nu" i frågan om påminnelse är 348 × 42 pt på 17 Pro och
  335 × 44 pt på SE; Kolla texten har inga kapade texter kvar på någon av telefonerna (kvar: två rader om
  textstorlek för knapparna Avbryt/Klar i verktygsraden, som är systemets).
- Höjden 42 pt på 17 Pro är mätt på den nedskalade simulatorbilden; i koden är minsta höjden 44 pt.
- Seendet i sig är oförändrat i erbjudandet och i frågan om påminnelse; bara ytan man kan trycka på är större.
- VoiceOver är inte avlyssnat på telefon; det är fortfarande Arons prov eller Tobys.
- **Känd begränsning (sedd i granskningens trädfil):** knapparna i erbjudandet om Spela in själv visas med bladets
  id `ownDecks.offer`; deras egna id i koden (`ownDecks.offer.open`, `ownDecks.offer.notNow`) syns inte för
  testerna. Inget test använder dem. Toby har fått en rad; ändras bara om han behöver det.

## Tillägg 2026-12-10 03:30 – tredje omgången: resten av mina vyer, och Kellys rad om Kolla texten

**Granskat:** 46 scener till på iPhone 17 Pro i vanlig text och iPhone SE i största text (`a11y-pictures.yml`,
körning 48447584579, commit 53a63d4f; grenarna `fable/a11y-d313e-17pro` och `fable/a11y-d313e-se-ax5`): Start i fem
lägen, hjälpchatten, provsidan (ostartad, för många frågor, ljudet görs, utan nät), Redigera, skolor, Publicera, Dela,
sammanfattningen efter ett pass, knappkontrollen, påminnelsens inställningar, bladet om tredjeparts-AI i
Inställningar och ovanpå spelaren. Dessutom läste jag koden efter samma fel som i förra omgången (en ram utanför
knappen).

**Rättat (fem saker, alla på main):**

1. **"Hoppa över" och "Prova igen" i knappkontrollen** ("Styr med dina AirPods"): bara orden tog trycket,
   88 × 20 och 80 × 20 pt i granskningens träd. Nu hela raden: 362 × 44 pt på iPhone 17 Pro, 335 × 44 pt på iPhone SE.
2. **"Inte nu" i lanseringserbjudandet:** samma fel i koden. Nu hela raden (340 × 42 pt mätt på den nedskalade
   bilden av 17 Pro, 327 × 64 pt på SE i största text; i koden minst 44 pt).
3. **"Fyll på" i Säg-kortet** när krediterna inte räcker: höjden 44 pt ligger nu i knappen (202 × 44 pt mätt
   efteråt; före-värdet är inte mätt, felet är läst i koden).
4. **Kolla texten i största text (Kellys rad 02:35):** de två förklaringsraderna tog halva skärmen på iPhone SE, och
   texten man ska kolla fick en rad. Vid tillgänglighetsstorlekarna ligger raderna nu överst i det som rullar, inne i
   textrutan, och rullar bort när man läser. I vanlig textstorlek står de kvar ovanför som förut. VoiceOver får
   raderna i textrutans namn där ("Kolla texten. Läst på telefonen. Bilden sparas inte. Prickade rader var svåra att
   läsa." – så står det i granskningens träd på SE). Test: `theLinesAboutThePageScrollWithTheTextAtTheLargestSizes`.
   **Följd att veta om:** på iPhone SE i den allra största storleken fyller raderna rutan när bladet öppnas, så
   texten börjar först när man rullar (bilden). Kelly får bilden och avgör om det är rätt avvägning.

**Granskat utan ändring:**

- **Grå andratext på de äldre skärmarna** (provsidan, Redigera, Publicera, skolor, knappkontrollen, Röst,
  påminnelsens inställningar): det är systemets grå, mätt i bilderna till 3,3–3,7:1 mot bakgrunden och 3,6–3,9:1 på
  vita kort (kravet för liten text är 4,5:1). Start, spelarna, kreditbladet och köpdelen har sedan A148 den mörkare
  `LumenColor.secondaryText` (6,6:1 på vitt). Kelly skrev i Ke79 att systemets grå ska behållas, eftersom Öka
  kontrast i iOS gör den mörkare. Skärmarna är alltså olika i dag. Att byta på alla provskärmar ändrar utseendet på
  många ställen två dagar före släppet, så det är **inte ändrat**; frågan är ställd till Kelly.
- **Krysset "Rensa text" i sökfältet i Välj skola** (20 × 20 pt): systemets sökfält.
- **Rubriker och provnamn i största text** ("Biologipro-vet"): bryts över två rader, kapas inte.
- **"Kan kapas vid större text"** på 17 Pro (sammanfattningen, bladet ovanpå spelaren, erbjudandet): på iPhone SE i
  största text har samma scener inga sådana fynd.
- Kontrastfynd på avstängda knappar och på text under den genomskinliga bottenraden, som i de tidigare omgångarna.

**Bygge och granskning efter (verifierat i CI, inget provat på telefon):**

- iOS build 48448187465 på min gren (2e05e1f9) grön i sin helhet: enhetsbygge utan varningar, alla enhetstester,
  App Store-arkivet.
- Granskning efter: 48452726230 (grenarna `fable/a11y-d313f-17pro` och `-se-ax5`).
- **En scen fastnade två gånger i testmaskinen:** `repNotesNothing` (Kolla texten när inget hittades) gav inget
  resultat på iPhone 17 Pro i 48452726230 och i omkörningen 48455551140 (appen kom inte upp; på iPhone SE gick samma
  scen igenom båda gångerna). Tredje körningen (48459010156) gick igenom på båda telefonerna med samma tre fynd som
  före ändringen, och en vanlig bild av scenen på iPhone 17 Pro (Fable screens 48459006111) visar bladet som det ska.
  Ändringen i Kolla texten körs inte i det läget (rutan finns bara när text hittades). Jag bedömer det som
  testmaskinen, men orsaken till att just den scenen fastnade är inte utredd.
- **"Fyll på" mätt** (48455686149, scenerna `repShopShort` och `repShopRefused`): 202 × 44 pt på iPhone 17 Pro,
  307 × 66 pt på iPhone SE i största text.
- VoiceOver är inte avlyssnat, och att raderna i Kolla texten rullar bort är inte sett i rörelse: bilden visar
  bara läget när bladet öppnas. Att skriva i rutan i största text är inte provat.

Bilder: `d313-tredje-omgangen-efter.jpg` (från vänster: Kolla texten på iPhone SE i största text och på 17 Pro,
knappkontrollen i två lägen, lanseringserbjudandet, Säg-kortet när frågorna är slut) och
`d313-kolla-texten-raderna-rullar-fore-efter.jpg` (SE före, SE efter, 17 Pro).

## Tillägg 2026-12-10 04:45 – Kolla texten: texten först, raderna sist (Kellys svar 04:20)

Kelly såg bilden av förra ändringen: när förklaringsraderna låg först i rullningen syntes ingen text alls när
bladet öppnades på iPhone SE i största text, och det såg ut som att inget hade lästs. **Ändrat:** vid
tillgänglighetsstorlekarna står texten först och de två raderna sist i samma rullning, under texten. I vanlig
textstorlek står raderna ovanför texten som förut. VoiceOvers namn på rutan är oförändrat ("Kolla texten. Läst på
telefonen. …"). Den versionen som låg på main mellan 04:10 och den här landningen hade raderna först.

- Bild: `d313-kolla-texten-texten-forst.jpg` – från vänster: iPhone SE i största text före D313, samma efter
  (texten fyller rutan; raderna nås genom att rulla), iPhone 17 Pro i den första tillgänglighetsstorleken på svenska
  och engelska (raderna syns under texten). Fable screens 48462235038 och 48463979898, commit b0213cf4.
- iOS build 48466359720 på min gren (dd423e44, med det senaste från main) grön i sin helhet: enhetsbygge utan
  varningar, alla enhetstester, App Store-arkivet. *Verifierat i CI.*
- **Inte sett:** raderna under texten på iPhone SE i största text (de ligger nedanför det som syns i bilden), och
  hur rutan beter sig när man skriver i den. Inget provat på telefon.

**Kellys svar om den grå andratexten:** ja till samma mörkare grå på provskärmarna som på Start (A148), **efter
släppet**, och på villkoret att Öka kontrast i iOS fortsätter att göra texten mörkare. `LumenColor.secondaryText` har
i dag bara ett ljust och ett mörkt läge och ändras inte av Öka kontrast, så punkten kräver ett tillägg i
`Shared/LumenStyle.swift` (Angela Schrutes fil) innan färgen byts på provskärmarna. Inget av det är gjort.
