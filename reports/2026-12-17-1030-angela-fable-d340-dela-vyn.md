# D340: vyn för Dela till EarMind, Kellys fem punkter om spelaren och spelaren vid största text

Angela Fable (moln), 2026-12-17. Uppdrag: Deangelo D340 (vyn, efter Kellys `docs/design/dela-till-earmind.md` del 3)
och Kellys granskning av spelaren och bandet (`docs/design/genomgang-1-1.md` §13). Allt ligger på `next` (D334),
inte på main. Mina val står i D348. Kärnan för delningen är Angela Schrutes (D347) och är orörd.

## Kort

- **Det som delas till EarMind läggs i fältet på Start.** Text i fältet, en länk läses in som en sida, pdf och Word
  går som Lägg till fil, och bilder går till Kolla texten.
- **Inget spelas av sig självt.** Eleven trycker på Spela i AirPods; kostnaden står i raden som vanligt.
- **Det delade väntar tills eleven är på Start** och inget ligger över (ett prov, ett blad, en öppnad provsida).
- **Stod en text i fältet ersätts den.** En rad under fältet ger tillbaka den med Ångra.
- **Kellys §13 är rättad:** meningen före varvet i spelaren, röstens namn kapas inte, sammanfattningen har hel
  bakgrund, och provets paus säger "frågan".
- **Spelaren vid största text är rättad:** läget krockade med Stoppa, och tiden kvar får en egen rad när platsen är
  lång.
- **Inget är provat på telefon.** Delningen är inte provad från delningsbladet alls: bara reglerna (i tester) och en
  bild där en delning väntar i simulatorn.
- Inga nya modellanrop. 0 ElevenLabs och 0 modellanrop i testerna.

RESULTAT_PLATS

## 1. Vad som är byggt

### Dela till EarMind (Kellys del 3)

| Kellys punkt | Vad som är gjort |
|---|---|
| Text och länk hamnar i fältet | Texten sätts i fältet. Länken går samma väg som Öppna länk (servern läser sidan) |
| Start visas uppifrån, tangentbordet nere | Fältet släpper tangentbordet, och Start rullar till fältet |
| VoiceOver går till Spela i AirPods | Fokus flyttas dit, och "Texten från delningen ligger i fältet." sägs |
| Ingenting spelas av sig självt | Ingen kod startar något. Eleven trycker |
| Pdf och Word | Samma väg som Lägg till fil |
| Bilder | Kolla texten öppnas med sidorna, som efter Fota |
| Fältet hade redan en text | Den ersätts. Raden "Din förra text ligger i Senaste · Ångra" står i sex sekunder; Ångra lägger tillbaka den |
| Något spelar | Spelkortet står kvar och ljudet fortsätter; fältet får det delade |
| Ett prov pågår eller ett blad är öppet | Det delade väntar (`sharedWaits`) och tas när Start är framme |
| Krediterna räcker inte | Samma rad som på Start i dag |

**Två avvikelser från Kellys text, att säga ja eller nej till:**

1. **"Din förra text ligger i Senaste" sägs bara när det är sant.** Under Senaste ligger bara texter som har
   spelats. En text som bara var skriven finns ingen annanstans. Då säger raden "Delningen ersatte din förra text ·
   Ångra", och den står kvar tills eleven skriver i fältet eller spelar, inte i sex sekunder. Annars vore texten
   borta efter sex sekunder.
2. **Raden står under fältet, över de tre kapslarna**, inte i kapselns plats (där Ångra efter ✕ står). Den har egna
   ord, och kapseln behövs för Sammanfatta.

### Kellys §13

| Punkt | Vad som är gjort |
|---|---|
| 1. Säg-spelaren med upprepning | "Mening 2 av 2 · Varv 3" till vänster, tid kvar till höger |
| 2. Röstens namn kapas | Namnet tar alltid sin bredd. Får raden inte plats går den på två rader, med krediterna på den andra |
| 3. Sammanfattningen efter ett prov | Hel bakgrund, som bladet Uppspelning |
| 4. Provets pausläge | "Fortsätter från början av frågan" när frågan läses. I ett svar står "meningen" kvar, eftersom ljudet fortsätter från meningens början och ett svar kan ha flera meningar |
| 5. "Starta prov" på en ren text | Inget gjort; väntar på beslutet om punkt 9 |

### Spelaren vid största text (eget fynd i bilderna)

- Överst låg läget ("Spelar i AirPods") över "Stoppa". Nu står pilen, läget och Stoppa på en rad bredvid varandra.
- "Mening 2 av 2 · Varv 3" och "7:00 kvar" får inte plats på en rad. Då står tiden under platsen.

## 2. Mina val (D348)

| | Val | Varför |
|---|---|---|
| 1 | Raden säger "Senaste" bara när texten har spelats | Se ovan |
| 2 | En oskriven text som ersattes har Ångra kvar tills eleven skriver eller spelar | Den finns ingen annanstans |
| 3 | En delad länk eller fil ersätter också fältets text | En delning är en ny sak att höra, inte ett tillägg |
| 4 | Fältet tar det delade först när inget alls visas över Start (också andras blad, till exempel Inställningar) | Inget ska dyka upp bakom ett blad |
| 5 | Provets paus säger "meningen" i ett svar | Det är vad som händer |

## 3. Teknik

- `Lumen/Core/Repetition/SayShare.swift` (ny): reglerna utan vyer (`takesNow`, `fieldText`, `replaced`,
  `rowSeconds`) och orden.
- `Lumen/Features/Repetition/SayViews.swift`: fältet väntar på `model.sharedWaits`, tittar två gånger i sekunden om
  Start är framme (bara medan något väntar) och tar då delningen med `model.takeShared()`. `SayShareScreen` frågar
  fönstret om något visas över. Delningens bevakning ligger i en egen del (`watchingShares`), eftersom kompilatorn
  inte hann typkontrollera fältets långa rad av modifierare med sex till.
- `RepetitionHomeSection.swift`: Start rullar till fältet när en delning har kommit (`SayStage.shareArrivals`) och
  säger till när en av dess egna sidor ligger över (`startIsCovered`).
- `PlayerLook.swift` (`place`, `examPauseNamesTheQuestion`), `ReadingViews.swift` (spelarens topp och rad),
  `RepetitionPlayerView.swift` (pausens rad), `PracticeSummaryViews.swift` (bakgrunden).
- Bildscenen `repSayShared`: en delning väntar och en text står i fältet.
- Kärnan (Angela Schrutes `ShareInbox`, `sharedWaits`, `takeShared`) är orörd.

## 4. Tester

TEST_PLATS

## 5. Kända brister och risker

- **Delningen är inte provad på telefon, och inte från delningsbladet.** Att prova: dela en text från Anteckningar,
  en länk från Safari, en pdf från Filer och två bilder från Bilder; med appen stängd, öppen på Start, mitt i ett
  prov och med ett blad öppet.
- **Om något visas över Start avgörs av fönstrets egen uppgift** (`presentedViewController`). Det är en otestad
  förmodan att den stämmer för alla appens blad; den är bara sedd i simulatorns bild utan blad.
- VoiceOver-flytten och orden är inte hörda.
- Stilen ("Hur ska det låta?") hör till texten och följer inte med tillbaka vid Ångra.
- Tobys tester behöver följa med (hans kö).

## 6. Kvar

- Bilder på iPhone SE.
- Kellys granskning av största text, iPad och delningen.

## 7. Nästa steg

Kön: det Kelly svarar. Annars är min kö tom utom det som väntar på andra (vändkorten, länken till /integritet).

## Till Deangelo

- **Raderna i "frågor"** (min fråga i förra rapporten) väntar fortfarande på svar: kan servern fortfarande svara i
  frågor i stället för krediter?
- **Delningen behöver provas på Arons telefon** innan den räknas som klar. Den går inte att prova i simulatorn från
  ett riktigt delningsblad i mina körningar.
