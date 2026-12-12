# Kevin (moln) 2026-12-12 20:10 – D328: tts kontrollerar budgeten först, reserven bara när inget hann debiteras

Underlag: Oscars L2 (`reports/qa/2026-12-12-1940-oscar-d326-testlage-fem.md`) och D328.

Förutsättningar:
- 0 riktiga anrop och 0 ElevenLabs (D180), bara låtsas-ElevenLabs.
- Inget är driftsatt eftersom token saknas.
- Allt nedan är **verifierat i test**.

## Ändrat i `tts/handler.ts`

**1. Budgeten först.**
- Förut startade anropet till ElevenLabs samtidigt som budgetkontrollen (K14, för att spara tid), och avbröts om budgeten sa nej. Då kunde ElevenLabs hinna debitera.
- Nu väntar `tts` på svaret från budgeten (`limitsP`) innan första anropet. Över budgeten blir det 429, och ElevenLabs anropas aldrig.
- Kostnad: en databasrunda före första ljudbyten, troligen några tiotal ms (**untested assumption**, inte mätt live).

**2. Reserven bara när det första anropet inte kan ha debiterats.**
- Reservmodellen (Flash) används vid 5xx eller nätfel före första byten.
- Reserven används inte längre vid tidsgränsen för första byten (förut 3,5 s), eftersom det första anropet då redan kan vara debiterat. En långsam start väntar nu på standardmodellen i högst 60 s, och blir det tidsgräns ges ett fel.
- Konstanten `TTS_FIRST_BYTE_MS` och inställningen `firstByteMs` är borttagna.
- **Mitt val:** 400 och 422 ger fortfarande reserven. Det betyder att ElevenLabs avvisade förfrågan, så den debiteras inte. Utan reserven skulle ett språk som standardmodellen inte tar fortsätta få fel. Säg till om även de ska bort.

## Tester

| Kontroll | Resultat |
|---|---|
| `tts/d328_test.ts` | 4 tester (se nedan) |
| `tts/handler_test.ts` | två K14-tester av parallellkörningen ersatta; fallet med långsam start i K14-testet borttaget (täcks av D328-testet) |
| `deno task test` | **1087/1087** |
| `deno task check` | 0 fel |
| K122-regressionen | **478/478** |

Testerna i `tts/d328_test.ts`:
- över budgeten ger 429 och 0 anrop till ElevenLabs;
- budgeten avgörs före förfrågan (ordningen loggas);
- en långsam första byte ger ett anrop med standardmodellen och ingen reserv;
- 5xx och nätfel går en gång till reserven.

Två K14-tester i `tts/handler_test.ts` krävde att budgeten och ElevenLabs gick parallellt. Det ena väntade sig ett avbrott, det andra att tiderna överlappade. De är ersatta av "denial … ElevenLabs is never asked".

## Risker

- Om ElevenLabs ibland är långsamt med första byten får användaren vänta längre i stället för att få Flash. Appen har sin egen reserv (telefonens röst) vid fel.
- Den totala tiden till första ljud ökar med budgetrundan.

## Driftsättningslistan

Ändringen följer med Deploy backend (steg 2). Ingen egen livekontroll, eftersom den skulle kräva ElevenLabs. Tillägg 20:10 står i `reports/2026-12-12-1420-kevin-k138-k139-testkrediter-falsklarm.md`.

## Nästa

Driftsättningslistan när token finns.
