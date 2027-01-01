# Rättelser efter D374 (Angela Schrute, moln)

Gren `claude/happy-bell-t31vl5`, kod i 949e7b1c. Bara rättelser, ingen ny design (D374).

## Gjort
**1. Apples audit och största text (Fable 31 dec 02:00, Toby 31 dec 07:10)**
- Språk i Inställningar: valet ligger i en lista under rubriken vid tillgänglighetsstorlekar, så inget kapas.
- Första starten: mikrofonraden följer med i rullningen och ligger inte längre bakom Continue.
- Sömn: texterna är hela och sidan går att rulla. Knapparna i `interview` radbryts. Lägesnamnen krymper i stället för att kapas.
- Vändkorten var redan rättade av Angela Fable (punkt 76).

**2. Svenska på engelska sidor (Toby 31 dec 02:05)**
- Det hände i appen, inte bara i bildscenerna: texterna byggdes utan översättning.
- Rättat i `canDo`/`canDoIntro`, `addExam` (datumväljaren var låst till sv_SE), `interview`, `readiness`, `sleepReport`, `myRecording` och `listeningProv`/`practice`.
- `readiness` bygger nu sin förklaring i appen, eftersom servern bara skriver svenska.
- `tools/l10n/check.py` har en ny regel som hittar svensk text som skickas in som vanlig sträng. Körd mot de två gamla filerna hittade den "Stoppa" och "Roll eller jobbannons".

**3. Tobys D374-körning**
- **Stycken under Ändra › Mer:** `say.more` satt på hela gruppen. Den sitter nu på radens etikett, så `say.parts` behåller sitt namn. Bekräftat i t64: testet når raden och ser tre delar i listan.
- **Dela efter avbrott:** utan omstart öppnas Dela när nätet är tillbaka. Två brister rättade: en uppdatering som pågår spärrar inte nästa nätändring, och nätändringar kommer i rätt ordning.
- Ett prov som sparas som nytt efter 404 (nytt konto) behåller sitt lokala ljud.

## Tekniskt
- `Drill.from(_:merging:)` matchar på frågetext när provet saknar server-id.
- `RepetitionModel.watchNetwork` tar emot strömmen utifrån, så den kan testas.
- `View.wrapsInButton()` i Theme, taket är AX2.
- 22 nya textnycklar. De engelska är markerade `needs_review`.

## Test
Allt i simulator. Inget är prövat på telefon eller AirPods. Inga modell- eller ElevenLabs-anrop (D180, D323).

| Vad | Körning | Utfall |
|---|---|---|
| iOS build och enhetstester, med nya `D374FindingsTests` | 53129774024 | grönt |
| Bilder, engelska, iPhone SE, största text | 53129773242 | grönt, granskade |
| Bilder, engelska | 53129775790 | grönt, granskade |
| Apples audit i Inställningar, SE, största text | 53129777897 | `dynamicType` borta; två `textClipped` utan namngivet element kvar, inget kapat syns i bilden |
| Utan nät (`OfflineFlowTests`) | 53129780321 | grönt |
| t64 del B (`NotesE2ETests`) | 53129780321 | grönt |
| t64 del A (`NotesFlowTests`) | 53129780321 | **rött**, av testets egna förväntningar, se nedan |
| `check.py`, `sync.py --check` | lokalt | 0 fel, 0 ändringar |

## Kända begränsningar
- Citerade röstkommandon är fortfarande svenska på den engelska sidan (tidigare beslut i `skip.json`).
- "Standard mode" blir mindre än "Quiz mode" vid största text, men är helt.

## t64 del A, det som är rött
- **"3 stycken":** raden finns och säger "Delar, 3 delar · ett varv ca 1 min". Testet väntar sig det gamla ordet "3 stycken". Appen har rätt ord ("stycke" heter "del" sedan D367 punkt 16), så testet behöver ändras. Testet stannar där, så uppspelning från del 2 och Stoppa är **fortfarande oprövade** i del A.
- **Passet `vision`, "Ingen text hittades":** bara information, gör inte körningen röd. Samma läsare (`VisionNoteReader`) hittar texten i en bild i enhetstestet `applesReaderFindsTheWordsOfAScan`, som är grönt i 53129774024. Appens läsning fungerar alltså i simulatorn. Troligen väljer testet fel bild: loggen säger "the grid's first cell, not in the tree". Inte bekräftat.

## Kvar
- Toby: ändra "3 stycken" till "3 delar" (och rubriken "Stycken · 3") i `NotesFlowTests` och kör om t64.
- Kelly ser över de engelska texterna.
- Kameran och läsning av en riktig sida på telefon (telefonsteg 18 och 18b).

## Nästa session
Inget kvar i appen från D374. Landa grenen och vänta på nya fel.
