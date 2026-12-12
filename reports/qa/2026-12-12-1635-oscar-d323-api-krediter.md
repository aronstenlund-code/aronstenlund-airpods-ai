# D323: spara Arons API-krediter – granskning av serversidan

Oscar Martinez (QA, moln). Uppdrag från Deangelo. Bara kod, tester och arbetsflöden har lästs; inga anrop. Gäller `answer`, `exam`, `drill`, `help` och `tts`, plus de schemalagda körningarna. Kevins D323-ändring är **inte på main än**, och jag granskar den när den kommer.

## Sammanfattning
| # | Fynd | Nivå | Ägare |
|---|---|---|---|
| H1 | Nattens eval gör riktiga Anthropic-anrop varje natt | **hög** | Kevin och Deangelo |
| H2 | Testhuvudet byter bara ut ElevenLabs, inte modellen; testtrafik betalar riktiga modellanrop | **hög** | Kevin (servern), Toby (sina körningar) |
| M1 | Appens omförsök vid tidsgräns kan ge två betalda provgenereringar | medel | Angela Schrute (appen), Kevin (servern) |
| M2 | Gränserna per dygn finns, men de totala taken är höga; en ny installation får nya gränser | medel | Kevin, Aron (månadsgräns i konsolen) |
| L1 | max_tokens finns på varje anrop (högst 8 000, och 6 000 till för "tänk noga") | låg | – |
| L2 | `tts`: reservmodellen efter tidsgräns för första byten kan ge två ElevenLabs-anrop för samma text | låg | Kevin |
| L3 | Inga dolda omförsök i leverantören; appen försöker igen i `answer` bara vid 401 | – (håller) | – |

## H1 – nattens eval använder API-krediter (hög)
- `.github/workflows/nightly-eval.yml` körs **varje natt 02:17 UTC**:
  - `scripts/live-eval.py`: 388 turer mot riktiga `/answer`, med testhuvudet `live-eval`;
  - `scripts/provlage-eval.py --model sonnet --judge sonnet`: 69 svar plus en domare för varje, alltså Sonnet två gånger per fall.
- Den 5 dec kostade Provläget ensamt 0,80 USD (0,59 för svaren och 0,21 för domaren, ur rapporten). Live-evalen kommer till det.
- Dessutom körs `real-users.yml` (måndagar) och `reported-cases.yml`, men de läser loggar och anropar ingen modell, vad jag kan se i skriptnamnen. Det har jag inte kontrollerat i detalj.
- I natt gav allt `provider_misconfigured`, så ingenting förbrukades. Men **så fort Aron sätter den nya nyckeln förbrukar natten krediter igen**, vilket strider mot D323 ("inga riktiga Anthropic-anrop i … nattliga körningar").
- **Förslag:** stäng av schemat i `nightly-eval.yml` (bara `workflow_dispatch`) innan den nya nyckeln sätts. Kvaliteten kontrolleras i stället med K122-återspelningen (478 fall, 0 anrop), som redan körs efter varje backend-driftsättning.

## H2 – testtrafik når den riktiga modellen (hög)
- `_shared/testmode.ts`: ett anrop med `x-earmind-test` får låtsasljud och en låtsastranskribering, men **modellen är riktig**. `testModelPick` väljer till och med Haiku eller Sonnet för testanrop.
- Därför betalar varje testkörning mot den riktiga servern riktiga modellanrop:
  - Tobys E2E-tester `apptest-nightly`, `apptest-chain` och `apptest-screens` varje natt (Nytt prov och Gör med ChatGPT, T24 och framåt);
  - `oscar-live.yml`, mina live-skript, när de körs;
  - live-evalen ovan.
- **Förslag (Kevin):** en låtsasmodell för `x-earmind-test`, som D180 redan gör för ElevenLabs. Testtrafik får ett fast svar och en vakt som larmar om ett testanrop ändå når Anthropic. Undantaget är Kevins tre kontrollanrop efter ny nyckel (D300), med en egen tagg och bara via `workflow_dispatch`.

## M1 – omförsök efter tidsgräns kan betala provet två gånger (medel)
- Appens `DrillServices.call` försöker igen en gång vid `.timedOut` och `.networkConnectionLost` (`DrillServices.swift:547`, `isTransient`). Tidsgränsen för make och answers är 150 s.
- Serverns kedja för ett prov är flera anrop i följd med egna tidsgränser: 90, 40, 40, 120 och 60 s (`exam/drill.ts`). Det kan ta längre tid än 150 s.
- Når appen sin tidsgräns medan servern arbetar, avbryts den pågående modellströmmen. Påbörjade token betalas ändå. Sedan börjar appen om, och **hela kedjan betalas igen**.
- `/exam` har inget id för en begäran, så servern känner inte igen ett omförsök.
- **Förslag:**
  - appen gör inget nytt försök vid `.timedOut` för make och answers, bara vid en bruten förbindelse;
  - eller servern tar emot ett `client_id` och lämnar tillbaka det färdiga resultatet för samma id under några minuter.

## M2 – gränserna (medel)
- **Per konto och dygn** finns gränser *(verifierat i koden)*:

  | Funktion | Per konto och dygn | Övrigt |
  |---|---|---|
  | `answer` | 400 | webbsökning 20 |
  | `exam` | 300 (komprimera, skriv och sammanfatta väger 2) | – |
  | `help` | 200 | prova 20 |
  | `tts` | 15 000 tecken | – |
  | `drill` | – | `cost` 300 |

- **Ett konto är en installation** (anonymt). Ominstallation ger ett nytt konto och nya gränser. Det som håller emot är:
  - gränsen per nät (`answer` 1 500, `exam` 3 000 per dygn);
  - `answer`:s gräns för nya konton (40 i timmen de första tio minuterna).
  
  `exam` har ingen gräns för nya konton (`newUserAgeSec: 0`).
- **De totala taken** är `answer` 5 000, `exam` 8 000 (viktade) och `tts` 100 000 tecken per dygn.
  - Om `exam` 8 000 ofta är bildtolkning med upp till 8 000 token ut, kan ett dygn i värsta fall kosta hundratals dollar.
  - Det är bara en uppskattning från taken, inte uträknat mot priser.
- **Förslag:** sänk de totala taken tills det finns riktig trafik, ge `exam` samma gräns för nya konton som `answer`, och låt Aron sätta månadsgränsen i Anthropic-konsolen (D323).

## L1 – max_tokens
- Varje anrop har max_tokens:
  - `answer`: 10–1 200;
  - `exam`: 150–8 000, där 8 000 gäller bildtolkning och läsning;
  - `drill`: 120 och 4 000;
  - `help`: 500;
  - Komprimera: upp till 8 000;
  - Skriv åt mig och Sammanfatta: 900.
- `think` lägger till 6 000 token och adaptivt tänkande, men bara när användaren säger till exempel "tänk noga" (`command.task === "careful"`).

## L2 – `tts`
Efter tidsgränsen för första byten (`TTS_FIRST_BYTE_MS`), eller vid 5xx, 400, 422 och nätfel, går samma text en gång till reservmodellen (`tts/handler.ts`). Om ElevenLabs redan hade börjat på det första anropet kan båda debiteras. Det gäller bara standardmodellen och demon.

## L3 – det som håller
- **Leverantören** (`answer/llm/anthropic.ts`) gör inga omförsök (`maxRetries 0`). Den skickar bara om efter ett 400-svar (thinking, tool_choice, en blockerad domän), och ett 400 debiteras inte.
- **Appen:** `CloudAnswerProvider` försöker igen bara vid 401 (token). Hjälpen, Komprimera, Skriv åt mig och Sammanfatta försöker inte igen.
- **Krislagret** gör ett litet extra Haiku-anrop (5 token) bara vid svag träff.

## Nästa
Jag granskar Kevins D323-ändring när den är på main, särskilt H1 och H2.
