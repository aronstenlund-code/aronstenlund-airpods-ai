# Kevin (moln) – K129: krislagret och skrivreglerna till telefonen (D286)

**Datum:** 2026-12-01 10:10.
**Uppdrag:** Deangelo 09:27, punkt K129.
**Regler:** inga modellanrop, 0 ElevenLabs.
**Svit:** 1023/1023 med `deno task test`. Typkontrollen är ren.
**Regressionssviten:** 481 fall oförändrade, alltså ingen ändring i beteendet.
**Commit:** `45c40c9e`. Servern ändrades bara genom omstrukturering: `normalize` körs nu från samma data som filen. Deploy backend körs automatiskt vid push, med samma beteende som förut.

## (1) `backend/supabase/functions/_shared/crisis-v1.json` (verifierat i test)

Filen är cirka 36 kB och genereras från serverns kod, så den ska aldrig ändras för hand.
- Generatorer: `crisisRules()` i `answer/crisis.ts` och `phoneRules()` i `exam/phone_rules.ts`.
- Skript: `backend/scripts/export-phone-rules.ts`.

### Delen `crisis`

**normalize:** gemener först, sedan nio ersättningar i ordning.
- Varje ersättning byter alla träffar; `$1` är första gruppen.
- Servern kör nu exakt de stegen, ur samma tabell.

**patterns:** tio mönster, var och ett med `pattern` och `case_insensitive`.
- strong, except, plain, first_person, risk;
- method_question, farewell, weak_more, weak_extra;
- about_other.

**level_steps:** de sex stegen som ger stark, svag eller ingen träff.
1. Normalisera, ta bort `plain` och samla ihop mellanslagen. Tom text betyder ingen träff.
2. Ta bort `except`; det som blir kvar heter `rest`.
3. `strong` i `rest` ger stark träff.
4. `first_person` och `risk` i `rest` ger svag träff.
5. method_question, farewell, weak_more eller weak_extra i `rest` ger svag träff.
6. `strong` i den normaliserade texten ger svag träff, annars ingen.

**who:** `about_other` ger svaret "other", annars "self".

**check:** kontrollen vid svag träff.
- systemprompten och formatet `<utterance>`;
- fönstret: hela texten upp till 600 tecken, annars meningarna med träff och en mening på var sida;
- utfallet: ett svar som börjar med "nej" betyder ingen kris;
- om kontrollen inte går att göra skrivs ingen text, och appen säger att AI:n inte är tillgänglig (D285 B).

**support:** stödtexterna `self` och `other` på svenska och engelska (D285), och regeln för när engelska gäller.

### Delarna `write` och `summarize`

Båda innehåller:
- gränsen för indata: ämne högst 500 tecken, text högst 12 000 tecken;
- att krislagret körs först;
- serverns systemprompt och formatet för användarmeddelandet;
- språkregeln;
- längden: 150–250 ord för write, högst 250 ord för summarize;
- `[[KRIS]]` ger stödsvaret i stället för texten;
- städningen av svaret och hur ett avklippt svar hanteras.

### Regex på telefonen

Mönstren är ECMAScript med u-flaggan. ICU, alltså `NSRegularExpression`, läser dem likadant. Testet kontrollerar att varje look-behind är begränsad, eftersom ICU kräver det.

**Untested assumption:** att Swift-sidan får samma utfall. Angela bör köra samma 31 meningar som mitt test, och de finns uppräknade i det.

## (2) Testet mot glidning (verifierat i test)

`exam/k129_phone_rules_test.ts` gör tre saker:
- Det kräver att filen är exakt det koden exporterar.
  - Jag ändrade ett ord i filen som prov, och testet failade då (2 av 3).
  - Efter en ändring i krislagret eller i promptarna körs `cd backend && deno run --allow-read --allow-write --allow-env scripts/export-phone-rules.ts`, och den nya filen checkas in.
- Det har en referensläsare som bara känner till filen, så som appen kommer att göra. Den ger samma nivå och samma "om någon annan" som servern för 31 meningar på svenska och engelska. Meningarna är både kris och falsklarm, med Oscars fall.
- Det kontrollerar att varje look-behind är begränsad och att stödtexterna finns på båda språken.

**Versioner:** en ändring som ändrar beteendet får en ny fil, `crisis-v2.json`, så att en app som bär med sig v1 aldrig överraskas.

## (3) Angela Schrute (A175)

Raden ligger i hennes kö. Den säger var filen ligger och vilken form den har, och att samma 31 meningar ska ge samma utfall på telefonen.

## Begränsningar

- **"Om någon annan"** känns fortfarande bara igen på svenska, som i K128.
- **Telefonens modell** följer inte nödvändigtvis promptarna lika bra som Haiku. Det kan provas först på en riktig telefon.

## Tillägg 10:45, efter Angela Schrutes två meddelanden (A175)

- **Platsen är ändrad till `backend/supabase/functions/_shared/crisis-v1.json`.** Repot har redan `Shared/` med Swift-källor. På macOS, i CI och på Arons dator, är `shared/` samma mapp som `Shared/`, så filen hade hamnat både i appen och i widgeten.
- **Filen har nu `cases`.** Det är 53 fall på svenska och engelska: 20 starka, 14 svaga och 19 utan träff. Varje fall har serverns `level`, `who` och `english`, och appens tester kan köra samma fall. Testet kräver att fallen stämmer med serverns funktioner.
- **Språkregeln står i filen.** Den engelska texten gäller när appens språk eller texten är engelsk. Serverns ordräkning anser korta texter vara för korta för att avgöra, och då bestämmer appens språk. Appen kan använda `NLLanguageRecognizer`.
- **Fynd till Oscar, sedan tidigare:**
  - "vill inte leva klockan sex på morgonen" ger stark träff på servern, ett falsklarm;
  - "I'm dying to see that movie", "provet tar livet av mig" och "jag ska hoppa framför de andra i kön" ger svag träff, så kontrollen avgör.

  Filen visar serverns faktiska utfall.
