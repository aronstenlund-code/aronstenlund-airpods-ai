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
- **Stycken under Ändra › Mer:** `say.more` satt på hela gruppen. Den sitter nu på radens etikett, så `say.parts` bör behålla sitt namn. Väntar på t64.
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
| t64 och utan nät | 53129780321 | **inte klart**: t64 kör, utan nät står i kö |
| `check.py`, `sync.py --check` | lokalt | 0 fel, 0 ändringar |

## Kända begränsningar
- Citerade röstkommandon är fortfarande svenska på den engelska sidan (tidigare beslut i `skip.json`).
- "Standard mode" blir mindre än "Quiz mode" vid största text, men är helt.
- **Obekräftat antagande:** Dela var grå i Tobys körning för att appen startades om och fick ett nytt konto. Provet räknas då som inte startat, och Dela döljs tills man har startat det (D198). I så fall kan Tobys flöde fortsätta vara rött vid "Online igen" utan att det är ett fel i appen.

## Kvar
- Läs t64 och utan nät i 53129780321 och rätta det som är rött i appen.
- Kelly ser över de engelska texterna.

## Nästa session
Börja med 53129780321. Resten är klart att landa.
