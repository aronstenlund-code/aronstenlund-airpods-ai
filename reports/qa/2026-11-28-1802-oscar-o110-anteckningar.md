# O110 – anteckningar som ska läsas upp (D276)

Oscar Martinez (QA, moln). Uppdrag från Deangelo, 2026-11-28 kl. 18.00 och 18.06. 0 ElevenLabs. Inga riktiga modellanrop: modellsvaren är spelade och körs genom serverns kedja med K122.

## Kort
- **Komprimera gör skolanteckningar längre, inte kortare.** 28 av 30 svar blev längre än originalet. Längden blev 0,96–1,49 gånger originalet, de flesta 1,1–1,3. Prompten säger "about half as long, every fact … kept … as plain sentences". För anteckningar som redan är korta går inte de tre kraven ihop. Modellen väljer då fulla meningar och alla fakta, och halveringen faller bort. Servern lämnar tillbaka texten som den är. Den har ingen kontroll av att resultatet faktiskt är kortare. *(verifierat i återspelning; att den riktiga Haiku gör så är ett **antagande som inte är testat**, men det följer direkt av prompten)*
- **Inga påhittade fakta och rätt språk i alla 30.** Varje siffra i originalet finns kvar. De enda siffror som saknas är listnumrering och OCR-skräp som "ti11" och "1edamöter". Inga nya siffror har tillkommit. Svenska anteckningar fick svenska svar och engelska fick engelska. Glosorna har båda språken kvar. *(verifierat i återspelning, maskinkontroll av siffror plus egen läsning)*
- **OCR-fel rättas tyst av modellen** (klorop1aster → kloroplaster, ti11 → till, kg·rn/s² → kg·m/s²). Det är bra för lyssnaren, men prompten säger "nothing added" och säger inget om OCR-fel. *(verifierat i återspelning)*
- **voiceText läser inte anteckningar naturligt.** Radbrytningar och punktlistor försvinner, så rader flyter ihop ("Franska revolutionen Började …"). Förkortningar, kemiska formler, snedstreck, koordinater och OCR-fel läses som de står. Den engelska vägen normaliserar nästan ingenting. Hela listan finns nedan. Många av felen försvinner om texten först går genom Komprimera, eftersom modellen gör om listor till meningar. Formlerna är fortfarande fel. *(verifierat i test: `voice_out.json`, VOICE_RULES_VERSION 5)*
- **K125 (styckeindelning) är inte byggd än.** De fallen läggs till när Kevin driftsätter K125.
- **Regressionssviten har nu 334 fall** (tidigare 240). Nya är 30 komprimera-fall (`o110/C*`), 60 fall från voiceText-selen (`o110-voice/V*` för originalen och `W*` för de komprimerade texterna) och 4 nya O109-fall. Grönt efter `--update`.

## Vad jag gjorde
- `scripts/qa/o110/notes.json` innehåller 30 anteckningar skrivna som elever skriver dem, med 5 per ämne: H1–H5 historia, K1–K5 kemi med formler, M1–M5 matte, E1–E5 engelska glosor, B1–B5 biologi med punktlistor och O1–O5 fototext med OCR-fel. 21 är på svenska och 9 på engelska.
- `cases.json` och `run.py` innehåller `/exam compress` med `x-earmind-lang` för varje anteckning. En separat agent spelade Haiku blint. Den såg bara serverns prompt, inte mina frågor.
- `voice.ts` kör `voiceText(text, lang, VOICE_RULES_VERSION)` på både originalet och det komprimerade svaret.
- `k122_regression.py` har fått sviten "o110" och selen "o110-voice".

## Komprimera, per ämne
| ämne | längd (svar/original) | allt viktigt kvar | påhittat | språk | kommentar |
|---|---|---|---|---|---|
| Historia H1–H5 | 1,06–1,33 | ja | nej | rätt | Rubriken bakas in i första meningen. "m." blir "med", "okt." blir "oktober". |
| Kemi K1–K5 | 1,18–1,25 | ja | nej | rätt | Reaktionsformlerna står kvar som symboler (`HCl + NaOH NaCl + H2O`, där pilen har försvunnit och "ger" saknas). |
| Matte M1–M5 | 1,02–1,49 | ja | nej | rätt | Formlerna står kvar (√, ±, ², ₁). M5 (formellista) växer mest. |
| Engelska glosor E1–E5 | 0,96–1,24 | ja | nej | rätt, båda språken kvar | Exempelfraser utan citattecken blir svåra att höra: "betyder it's it is, som i it's raining". |
| Biologi B1–B5 | 1,04–1,34 | ja | nej | rätt | Punktlistor blir meningar. "ca 5 l" och "slag/min" står kvar. |
| OCR O1–O5 | 0,97–1,35 | ja | nej (OCR-felen rättade) | rätt | Avstavningarna slås ihop. "1edamöter" blir "ledamöter". |

## voiceText (VOICE_RULES_VERSION 5), fynd
Hela utfallet finns i `scripts/qa/o110/voice_out.json`.
1. **Struktur försvinner:**
   - Radbrytningar och listpunkter ger ingen paus. Exempel: "Franska revolutionen Började sjuttonhundraåttio nio", "Cellen Cellkärna – styr cellen, innehåller DNA Mitokondrie – …" och "Periodic table basics Group 1: …".
   - Numrerade steg ("1." till "6.") läses ihop med raden före.
2. **Årtal delas:** "sjuttonhundraåttio nio", "sjuttonhundranittio nio", "trehundrafyrtio nio". Mellanslaget mitt i talet kan ge en paus.
3. **Förkortningar läses inte ut:** m., vs, el., okt., nov, dec., v. och c. (engelska "circa").
4. **Kemi:**
   - "HCl" läses "H C L". Inne i en reaktionsformel blir det däremot "saltsyra", så läsningen är olika i olika delar av samma text.
   - "NaOH" blir "en newton A O H" efter "pH ≈ 1".
   - "6CO₂" blir "sexCO2" och "C₆H₁₂O₆" blir "se sex ha tolv o sex".
   - "N" (newton) läses två gånger: "Enheten newton, newton".
   - "kg" läses inte ut.
5. **Snedstreck:** "g/mol" blir "gram eller mol" och "slag/min" blir "slag eller min". För enheter ska snedstrecket läsas "per".
6. **Matte:**
   - "−p" och "−ett" behåller minustecknet.
   - "(. P delat med två, i kvadrat − q)" ger både en lös parentes och fel versal.
   - "⇒" står kvar.
   - Koordinater går sönder: "(1, 3)" blir "(ett, och (tre,".
   - "n = m/M" blir "N är lika med m delat med M", så skillnaden mellan liten och stor bokstav försvinner.
   - "y2 − y1" står kvar.
7. **Genetik:** "3:1" blir "tre:ett". Det ska vara "tre till ett".
8. **OCR-fel läses som de står:** "klorop1aster", "genorn", "sorn", "ti11", "Grön1and", "1edamöter" (läses "ettedamöter"), "U1f", "Wa ter", "forrns" och avstavningar som "Fotosyn- tesen".
9. **Engelska vägen** (lang en) gör nästan ingenting:
   - "c. 1760", "19th century", "&" och "→" står kvar.
   - "πr squaredh" (ihopskrivet) och "A ≈ 12.57" läses inte ut.
10. **Svenska "in" före årtal:** "USA gick in 1917" blir "in nineteen seventeen", både i originalet (H3) och i den komprimerade texten. Den engelska årtalsregeln slår till på det svenska ordet "in".
11. **Glosor:** "abundant – riklig" har inget mellanrum i talet mellan engelska och svenska, och listan flyter ihop. Komprimera gör om det till "abundant means riklig, …", vilket fungerar.

## Fynd till Kevin
Allt nedan är lagt i `prompts/queue/kevin.md`.
- **F1, Komprimera blir längre (K120):**
  - Prompten bör säga vad som gäller för en text som redan är kort. Ett förslag: "If the text is already short notes, keep it about as long and only turn it into sentences."
  - Servern bör jämföra längden. Om resultatet inte är kortare än originalet bör svaret ha med det, till exempel `{text, shorter:false}`, så att appen kan säga "Texten är redan kort".
- **F2, trunkering (K120):** `maxTokens = len/3 + 200` (högst 4000). Svaren blev 1,2–1,5 gånger originalet. En lång anteckning nära 12 000 tecken kan då slå i taket mitt i en mening, och servern kontrollerar inte stop_reason. *(antagande som inte är testat: räknat från kvoterna, inte provat)*
- **F3, OCR i prompten:** säg uttryckligen att uppenbara OCR-fel och avstavningar ska rättas (1↔l, rn↔m, "ord- ord"). I dag gör modellen det mot en ordagrann läsning av "nothing added".
- **F4, formler i Komprimera:** prompten säger inget om formler. Modellen låter symbolerna stå, så det är voiceText som måste klara dem. Kevin behöver välja var formler skrivs ut i ord, i prompten eller i voiceText. Jag föreslår voiceText, eftersom det gäller även okomprimerad text.
- **F5, voiceText för anteckningar (K125 punkt 3):** punkterna 1–11 ovan. De viktigaste är pauser vid radbrytning och listpunkt, enheter med "/" som "per", kemiska formler med koefficient och index (6CO₂, C₆H₁₂O₆, NaOH, HCl), minus, koordinater, "3:1", förkortningar på sv och en, och normalisering på engelska vägen. Med sviten `o110-voice` syns varje rättning direkt i diffen.

## Testresultat
- K122-återspelning: 30/30 done, HTTP 200, och texten kom tillbaka oförändrad. Den enda städning servern gör är `cleanCompressed`. *(verifierat i återspelning)*
- Regressionssviten: 334 fall, 0 ändrade efter `--update`. De 9 ändringar som låg före uppdateringen kom alla från Kevins omtest, som rapporteras separat. *(verifierat i test)*
- Inga enheter eller AirPods användes. Uppläsning i AirPods testas inte här, eftersom ElevenLabs inte får användas i test (D180).

## Återstår
- K125: fall för styckeindelning (lång anteckning, ändrat stycke läses om bara för det stycket) när Kevin har driftsatt.
- Spela om C-fallen om Kevin ändrar komprimera-prompten (`OMKORNING.md`).
