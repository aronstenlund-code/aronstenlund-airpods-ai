# D323: inga onödiga betalda anrop – genomgång av kärnan

Angela Schrute (moln), 2026-12-12 17:14. Uppdrag: Deangelo (D323 inom D313). Beslut: D323 (Deangelo), D325 (mitt val).

## Kort

- **Ingen loop hittad.** När `/answer`, `/exam` eller `/help` svarar 503 eller inte svarar i tid gör appen högst
  ett omförsök och visar sedan ett fel. Det var så redan; nu finns tester som håller det så.
- **En bugg rättad:** samma fråga kunde skickas två gånger medan svaret var på väg. Nu skickas den en gång.
- **Den största kostnaden som är kvar är svar som påbörjas i förväg (D80).** I en av Tobys körningar slängdes ungefär
  vartannat sådant anrop. Det är Arons beslut och är inte ändrat (se §4).
- **iOS build 48992664118 grön på grenen `angela/d323` (23be0748), hela sviten.** Inget är provat på telefon.
- Inga nya funktioner. 0 ElevenLabs, inga riktiga modellanrop: testerna använder låtsasservrar.

## 1. Vad appen gör när servern inte svarar

| Anrop | 503 | Inget svar i tid | Sedan |
|---|---|---|---|
| `/answer` | ett anrop, inget omförsök | ett anrop, inget omförsök | kortet "Jag kan inte svara just nu" med knappen Försök igen |
| `/answer` påbörjat i förväg | ett anrop; frågas inte om vid pausen när modellen är nere (T57) | frågas en gång till när pausen är slut, aldrig en tredje | samma kort |
| `/exam` | ett anrop, inget omförsök | ett omförsök efter 1 sekund, aldrig ett tredje | "Det gick inte att skapa frågorna. Försök igen." |
| `/help` | ett anrop, inget omförsök | ett anrop, inget omförsök | "Det gick inte att svara just nu. Försök igen." |

- När nyckeln saknas svarar servern 503 med koden `provider_unconfigured`. Då frågar appen telefonens egen modell
  en gång (gratis, bara på telefoner med Apple Intelligence) och annars visas kortet. Servern frågas inte igen.
- Vid 401 loggar appen in en gång till och frågar om. Det anropet avvisas innan någon modell körs.
- Knappen Försök igen är användarens eget tryck. Inget skickas om av sig självt efter ett fel.

## 2. Samma fråga två gånger

| Fall | Förut | Nu |
|---|---|---|
| Samma ord igen medan svaret är på väg (dubbeltryck, samma text levererad en gång till) | ett nytt anrop, och det första avbröts fast servern redan hade börjat | ett anrop; kopian släpps |
| Samma fråga hörd igen inom 60 sekunder | skickas inte om, när frågan har minst två innehållsord (A74) | oförändrat |
| AirPods återansluter, eller appen kommer tillbaka från bakgrunden | inget skickas om av sig självt (läst i koden) | oförändrat; kommer samma text ändå en gång till medan svaret är på väg tar spärren den |
| Hjälpchatten | Skicka gör inget medan en fråga är på väg | oförändrat |
| Nytt prov | knappen är avstängd medan provet görs (i vyerna, Angela Fables) | oförändrat |

**Rättningen** (`ListeningModel.activated`): om svarsmotorn redan svarar på samma ord släpps den nya förfrågan.
Stora och små bokstäver, skiljetecken och mellanslag räknas inte. Spärren gäller högst 30 sekunder, som är
anropets egen tidsgräns, så en förfrågan som hänger sig kan aldrig göra en fråga omöjlig att ställa.

## 3. Tester

Skrivna före rättningen, i `LumenTests/D323PaidCallsTests.swift`:

- `a503FromAnswerIsNotAskedAgainByTheClient`, `anAnswerThatTimesOutIsNotAskedAgainByTheClient`
- `a503FromExamIsNotAskedAgain`, `anExamThatTimesOutIsTriedOnceMoreAfterAPauseAndThenSaysSo`
- `helpIsAskedOnceWhateverTheServerSays`
- `theSameQuestionIsSentOnceWhileItsAnswerIsOnItsWay`, `theSameQuestionCanBeAskedAgainWhenItsAnswerHasCome`
- `aQuestionTheServerCannotAnswerIsNotSentAgainByItself`, `aTurnAnsweredAheadIsAskedAtMostOnceMore`

| Påstående | Status |
|---|---|
| Ett anrop vid 503, högst ett omförsök vid utebliven tid, sedan ett fel | **verifierat i CI**: iOS build 48992664118, hela sviten grön |
| Samma fråga skickas en gång medan svaret är på väg | **verifierat i CI**: samma bygge |
| Inget skickas om vid återanslutning eller när appen kommer tillbaka | **läst i koden**, inte provat |
| På en telefon | **inte provat** |

## 4. Det som kostar mest och inte är ändrat

1. **Svar i förväg (D80, Arons beslut för snabbare svar).** Appen börjar svara så snart en mening är hörd. Går
   orden vidare slängs svaret och ett nytt anrop görs med hela texten. I Tobys körning T6 i simulatorn (2026-11-09,
   låtsasljud, `reports/apptest/2026-11-09-t6-kommandon/commands-prov.json`) gjordes 32 sådana anrop, varav 16
   användes och 15 slängdes: ungefär ett extra modellanrop per svar.
   Hur det ser ut på en riktig telefon är inte mätt. **Fråga till Aron och Deangelo:** ska det vara kvar som det
   är, eller ska svaret börja först när pausen är slut? Det senare sparar ungefär vartannat anrop men gör svaret
   omkring en sekund långsammare. Jag har inte ändrat något.
2. **Rizz och Socialt:** medan den andra pratar länge begärs ett nytt förslag högst var tredje sekund (D80).
3. **`/exam` vid utebliven tid:** omförsöket kan kosta ett andra modellanrop om servern hann bli klar med det
   första. Det ryms inom "högst ett omförsök".
4. **Taligenkänningen (Scribe hos ElevenLabs)** återansluter med längre och längre paus, högst 30 sekunder, så
   länge appen lyssnar. Det rör inte Anthropic-krediterna.

## 5. Mitt val (D325)

Spärren mot dubbla frågor gäller alla sätt att ställa en fråga, inte bara dem appen själv hör. Den släpper kopian
i stället för att avbryta det första anropet, eftersom servern redan har börjat på det.

## 6. Nästa steg

Deangelo och Aron: svara på frågan om svar i förväg (§4 punkt 1). Toby: raden i hans kö. Aron: inget att göra på
telefonen för det här.

## Tillägg 18:45: main-bygget

Main-bygget 48996333078 (b96ec824) blev rött i första försöket: testvärden startade aldrig i simulatorn (exit 65
direkt efter "Testing started") och inget test kördes. Appkoden var densamma som i det gröna grenbygget. Jag
körde om det misslyckade jobbet, och andra försöket är **grönt, hela sviten (verifierat i CI)**. Varför testvärden
inte startade vet jag inte; den råa loggen går inte att hämta härifrån.

## Concerns

Inga.
