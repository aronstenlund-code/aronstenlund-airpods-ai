# O110 – anteckningar som ska läsas upp (D276)

Oscar Martinez (QA, moln). Uppdrag från Deangelo, 2026-11-28 kl. 18.00 och 18.06. 0 ElevenLabs. Inga riktiga modellanrop: modellsvaren är spelade och körs genom serverns kedja med K122.

## Kort
- **Komprimera gör skolanteckningar längre, inte kortare.** 28 av 30 svar blev längre än originalet. Längden blev 0,96–1,49 gånger originalet, de flesta 1,1–1,3. Prompten säger "about half as long, every fact … kept … as plain sentences". För anteckningar som redan är korta går inte de tre kraven ihop. Modellen väljer då fulla meningar och alla fakta, och halveringen faller bort. Servern lämnar tillbaka texten som den är. Den har ingen kontroll av att resultatet faktiskt är kortare. *(verifierat i återspelning; att den riktiga Haiku gör så är ett **antagande som inte är testat**, men det följer direkt av prompten)*
- **Inga påhittade fakta och rätt språk i alla 30.** Varje siffra i originalet finns kvar. De enda siffror som saknas är listnumrering och OCR-skräp som "ti11" och "1edamöter". Inga nya siffror har tillkommit. Svenska anteckningar fick svenska svar och engelska fick engelska. Glosorna har båda språken kvar. *(verifierat i återspelning, maskinkontroll av siffror plus egen läsning)*
- **OCR-fel rättas tyst av modellen** (klorop1aster → kloroplaster, ti11 → till, kg·rn/s² → kg·m/s²). Det är bra för lyssnaren, men prompten säger "nothing added" och säger inget om OCR-fel. *(verifierat i återspelning)*
- **voiceText läser inte anteckningar naturligt ännu**, inte heller i version 6, som Kevin driftsatte medan jag arbetade (K125 punkt 3). Version 6 rättar formler med index ("sex koldioxid plus sex vatten … ger glukos") och flera engelska tecken. Kvar är 12 punkter, se nedan:
  - radbrytningar och listpunkter ger ingen paus;
  - numrerade rader säger inte sitt nummer om anteckningen har mer än en rad;
  - förkortningar som m., vs, el., okt. och c.;
  - "g/mol" läses "gram eller mol";
  - "NaOH" läses "en newton A O H";
  - koordinater;
  - OCR-fel;
  - på engelska blir "→" "so" och "->" "is greater than".

  *(verifierat i test: `voice_out.json`, VOICE_RULES_VERSION 6)*
- **K125 punkt 2 (styckeindelning på servern) är inte byggd än.** De fallen läggs till när den finns.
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

## voiceText, fynd (version 6 från Kevins K125 punkt 3, driftsatt under arbetet, commit ad860c05)
Hela utfallet finns i `scripts/qa/o110/voice_out.json`. Selen anropar `voiceText(text, lang, VOICE_RULES_VERSION)` precis som drill-handlern: `""` för svenska och `"English"` för engelska.

**Rättelse av min egen sele:** den första körningen skickade `"en"` i stället för `"English"`. Det ger den allmänna vägen för främmande språk, där inga engelska regler gäller. Fynden om den engelska vägen i det första utkastet var alltså en artefakt av selen. Nedan gäller den rättade körningen.

**Version 6 rättar** *(verifierat i test)*:
- Formler med index och koefficient (K5): "6CO₂ + 6H₂O + ljus → C₆H₁₂O₆ + 6O₂" läses nu "sex koldioxid plus sex vatten plus ljus ger glukos plus sex syre".
- K2 "CH₄ + 2O₂" läses "metan plus två syre".
- På engelska: "&" blir "and", "≈" blir "is about", "cm" blir "centimetres" och "E.g." blir "For example".

**Kvar i version 6**, i ordning efter hur ofta det hörs i anteckningar:
1. **Radbrytningar och listpunkter ger ingen paus**, så rader flyter ihop. Exempel: "Franska revolutionen Började sjuttonhundraåttio nio", "Cellen Cellkärna – styr cellen, innehåller DNA Mitokondrie – …" och "Periodic table basics Group 1: …".
2. **Numrerade rader säger inte sitt nummer när anteckningen har flera rader.** Regeln `^\s*(\d{1,2})[.)]` saknar flaggan `m` och träffar därför bara textens första tecken. I H3, B4 och O3 ("1. Skotten …", "1) Tröghetslagen") försvinner numren helt. Kevins test prövar bara enradiga texter. Om appen skickar en hel lista som ett stycke (A171) blir regeln verkningslös.
3. **Årtal delas:** "sjuttonhundraåttio nio", "sjuttonhundranittio nio", "trehundrafyrtio nio" och "artonhundrafemtio nio". Mellanslaget mitt i talet kan ge en paus.
4. **Förkortningar som saknas:**
   - på svenska: m. (med), vs, el. (eller), okt., nov, dec. och v. (vecka);
   - på engelska: c. (circa).
5. **Kemi:**
   - "HCl" utanför en reaktionsformel läses "H C L" (inne i formeln blir det "saltsyra").
   - "NaOH" efter "pH ≈ 1" blir "en newton A O H", eftersom "1 N" läses som en kraft.
   - En formel utan index, som "CH4 + 2O2" (Komprimera skriver så), läses "C H fyra plus två O två".
   - "N (newton)" läses två gånger: "N, newton" blir "newton, newton".
   - "kg" läses inte ut.
6. **Snedstreck i enheter:** "g/mol" blir "gram eller mol" och "slag/min" blir "slag eller min". Det ska läsas "per".
7. **Matte:**
   - "−p" och "−ett" behåller minustecknet.
   - "(. P delat med två, i kvadrat − q)" ger en lös parentes och fel versal.
   - "⇒" står kvar.
   - Koordinater går sönder: "(1, 3)" blir "(ett, och (tre,".
   - I "n = m/M" blir lilla n stort ("N är lika med").
   - "y2 − y1" står kvar.
   - "Ex:" blir "Till exempel." med punkt, så meningen bryts ("Till exempel. X i kvadrat").
8. **Pilar på engelska (nya fel):**
   - "sun → producers → consumers (≈10 % per level)" blir "sun, so producers, so consumers, is about 10 percent per level".
   - "->" blir "- is greater than" (O4).
9. **Genetik:** "3:1" blir "tre:ett". Det ska vara "tre till ett".
10. **OCR-fel läses som de står:** "klorop1aster", "genorn", "sorn", "ti11", "Grön1and", "1edamöter" (läses "ettedamöter"), "U1f", "Wa ter", "forrns" och avstavningar som "Fotosyn- tesen".
11. **Svenska "in" före årtal:** "USA gick in 1917" blir "in nineteen seventeen", både i originalet (H3) och i den komprimerade texten. Den engelska årtalsregeln slår till på det svenska ordet "in".
12. **Glosor:** "abundant – riklig" har inget mellanrum i talet mellan engelska och svenska, och listan flyter ihop. Komprimera gör om det till "abundant means riklig, …", vilket fungerar.

Många av punkterna 1, 2 och 12 försvinner när texten först går genom Komprimera, eftersom modellen gör om listor till meningar (W-raderna).

## Fynd till Kevin
Allt nedan är lagt i `prompts/queue/kevin.md`.
- **F1, Komprimera blir längre (K120):**
  - Prompten bör säga vad som gäller för en text som redan är kort. Ett förslag: "If the text is already short notes, keep it about as long and only turn it into sentences."
  - Servern bör jämföra längden. Om resultatet inte är kortare än originalet bör svaret ha med det, till exempel `{text, shorter:false}`, så att appen kan säga "Texten är redan kort".
- **F2, trunkering (K120):** `maxTokens = len/3 + 200` (högst 4000). Svaren blev 1,2–1,5 gånger originalet. En lång anteckning nära 12 000 tecken kan då slå i taket mitt i en mening, och servern kontrollerar inte stop_reason. *(antagande som inte är testat: räknat från kvoterna, inte provat)*
- **F3, OCR i prompten:** säg uttryckligen att uppenbara OCR-fel och avstavningar ska rättas (1↔l, rn↔m, "ord- ord"). I dag gör modellen det mot en ordagrann läsning av "nothing added".
- **F4, formler i Komprimera:** prompten säger inget om formler. Modellen låter symbolerna stå, så det är voiceText som måste klara dem. Kevin behöver välja var formler skrivs ut i ord, i prompten eller i voiceText. Jag föreslår voiceText, eftersom det gäller även okomprimerad text.
- **F5, voiceText för anteckningar (K125 punkt 3):** punkterna 1–12 ovan (version 6). De viktigaste är:
  - pauser vid radbrytning och listpunkt;
  - numrerade rader i en text med flera rader (flaggan `m`);
  - enheter med "/" som "per";
  - NaOH och HCl;
  - formler utan index (CH4);
  - minus och koordinater;
  - "3:1";
  - förkortningar;
  - pilarna på engelska. Med sviten `o110-voice` syns varje rättning direkt i diffen.

## Testresultat
- K122-återspelning: 30/30 done, HTTP 200, och texten kom tillbaka oförändrad. Den enda städning servern gör är `cleanCompressed`. *(verifierat i återspelning)*
- Regressionssviten: 334 fall, 0 ändrade efter `--update`. De 9 ändringar som låg före uppdateringen kom alla från Kevins omtest, som rapporteras separat. *(verifierat i test)*
- Inga enheter eller AirPods användes. Uppläsning i AirPods testas inte här, eftersom ElevenLabs inte får användas i test (D180).

## Återstår
- K125: fall för styckeindelning (lång anteckning, ändrat stycke läses om bara för det stycket) när Kevin har driftsatt.
- Spela om C-fallen om Kevin ändrar komprimera-prompten (`OMKORNING.md`).
