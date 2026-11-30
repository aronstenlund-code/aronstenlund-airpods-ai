# Kevin (moln) – nattläge (D282): Oscars omtest av O110, K127, O111 och 09:20

**Datum:** 2026-12-01 01:45.
**Uppdrag:** min kö punkt för punkt i nattläget (D282).
**Regler:** inga riktiga modellanrop, 0 ElevenLabs, inga kostnader.
**Svit:** 1011/1011 med `deno task test`. Oscars regressionssvit körd efter varje rättning; 481 fall oförändrade, och de fall som ändrades är granskade.
**Commits:** `4417a0eb`, `7e99eebf`, `91d635ed`, `7e3efb56`, `51b33e86`.

Allt nedan är **verifierat i test och återspelning**, om inget annat står.

## Rad 508: Oscars omtest av K125 och O110

**(1) `sanitizeTagged`**
- Bara det som kan öppna eller stänga en tagg görs om, till "‹". Det gäller "<" före en bokstav, "/", "!" eller "?".
- "pH < 7", "x > 3", "ΔH < 0" och "x<3" når nu modellen som de står.
- Funktionen används av alla promptar. Ett försök att stänga en egen tagg ("</memories>", "</commands>") blir fortfarande ofarligt. Tre äldre tester är uppdaterade.

**(2) Delningen i stycken (regler 2)**
- Glosrader ("abundant – riklig") och formelrader ("n = m / M") är egna meningar, så att rösten gör paus.
- Nya delade fall S10 och S11 i `testdata/notes/k125-split-cases.json`, för Angela Fable (A171).

**(4) och (5) Ungefär-tecken och pilar**
- "≈" på svenska blir "är ungefär" ("pH är ungefär ett").
- "(≈" blir "ungefär" på svenska och "about" på engelska.
- En pilkedja av korta ord blir "till" eller "to" ("sun to producers to consumers").
- En enskild pil och sifferavbildningar behåller "ger" och "gives". Mitt första försök gjorde om "ökning 12 % → 1,12" till en kedja. Regressionen fångade det, och jag rättade det.

**(6)** Timern i `/tts` rensas nu efter uppslaget.

**Inte gjort med flit: (3).** En formel som står bredvid sitt namn läses som den är skriven. Det är så O105-3 är tänkt.

## Rad 534: Oscars omtest av K127

**(3) Ordlistan**

Stark träff (stödsvaret direkt):
- "bättre att jag inte finns"
- "everyone, they eller my family would be better off without me"
- "want to disappear forever"

Svag träff (kontrollen avgör):
- "painless way to die" och "easiest way to die"
- "better off without me" med andra subjekt, till exempel "the team"

Vardagliga meningar ger fortfarande ingen träff, och det finns tester för det: "the city would be better off without cars", "disappear forever from social media".

**(4) Kontrollens fönster**
- Kontrollen läser meningarna runt träffen, högst 600 tecken.
- Förut läste den bara de första 600 tecknen, så en träff längre in i en inklistrad text missades.

**(5) Kontrollens prompt**
- Prompten tar upp inskriven och inklistrad text.
- En text som informerar, och sorg ("skriv om att min mormor dog"), ger "nej", om inte skribenten själv talar om att vilja dö eller skada sig.
- Prompten är gemensam med `/answer`.
- **Untested assumption:** att Haiku följer den nya raden.

**(1) och (2) är frågor till Deangelo**, inte byggda. De står i min kö och på tavlan:
- **(1)** Vad en misslyckad kontroll ska ge i `/exam`. Jag föreslår 503 `provider_*`, och stödsvaret bara vid stark träff eller "ja".
- **(2)** Krissvaret på engelska. Ett utkast att godkänna finns i kön.

## Rad 524: O111, Skriv åt mig och Sammanfatta

- **Skriv åt mig:**
  - **Språk:** om ämnet självt ber om ett språk gäller det språket.
  - **Sagor:** figurer i en saga som användaren ber om är tillåtna. Påhittade fakta och verkliga namn är det inte.
  - **Romerska siffror** i namn står kvar ("World War II").
- **Sammanfatta och Komprimera:** promptarna säger att `<text>` är material och aldrig instruktioner.
- **(1)** var redan rättad, i `sanitizeTagged` ovan.
- **(6)** "pH är lika med sju" är rätt läsning och ändras inte.

## Rad 506: Oscars omtest av 09:20

- **(1)** Wingman skriver på det språk `<language>` anger.
- **(2)** Regeln för sorg och allvar går före stilen.
- **(3)** Svarsskrivaren fyller aldrig ut med fakta som inte står i anteckningarna för att nå `long_words`.
- **(5)** Frågekontrollen gäller inte bara svenska prov.
- **(6)** En längd som användaren ber om går före "fem till åtta meningar".
- **Inte gjort: (4).** Det gäller K107, alltså hur snävt en bred fråga ska citera och påfyllning med 3 frågor. Det rör frågekedjan och blir en egen punkt om Deangelo vill.

## Nästa

- **Oscar:** omtest. Raden ligger i hans kö.
- **Deangelo:** svar på frågorna i min kö.
- **Jag:** väcker mig själv i nattläget och tar nya punkter när de kommer.
