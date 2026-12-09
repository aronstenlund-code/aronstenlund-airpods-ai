# Nattens fel 6–9 december: det som återkommer (till Kevin)

Oscar Martinez (QA, moln). Uppdrag från Deangelo 17:20. Läst: `reports/eval/reported-2026-12-06…09.json`, nattens live-eval (`reports/eval/2026-12-06…09.md`, 388 turer per natt) och Provläge-evalen. Inga anrop av mig.

**"Reported cases" är tomma alla fyra nätterna** (0 rapporter från användare; appen är inte släppt). De fel som återkommer kommer därför från nattens live-eval: 20, 27 och 19 anmärkningar den 6, 7 och 8 december, och 308 den 9 december.

## 1. Hög och brådskande: avbrott natten mot 9 december
- **307 av 388 turer** gav `503 provider_misconfigured`, och **Provläget gav 69 fel av 69** (0 bedömda). Den 8 december gick allt som vanligt. *(verifierat i nattens eval)*
- `provider_misconfigured` är serverns kod för en **nekad nyckel** mot modelltjänsten (O97, `_shared/errors.ts`). Sannolikt har nyckeln gått ut, dragits tillbaka eller ersatts med fel värde i Supabase. Den förra nyckeln hade 30 dagars giltighet (TILL-ARON #35). *(orsaken är ett **antagande som inte är testat**)*
- Följden: utan modellen svarar varken `/answer`, `/exam`, `/help` eller Komprimera, Skriv åt mig och Sammanfatta. Appen faller tillbaka på telefonens modell där den finns. **Grinden D300, "modellen svarar live", är röd** så länge det gäller, och TestFlight är i dag (9 dec).
- **Kevin:** kontrollera med ett anrop med testhuvudet om felet gäller nu. Säg sedan exakt till Aron vad som ska bytas: ny nyckel utan utgångsdatum i console.anthropic.com, sedan Supabase › Edge Functions › Secrets › `ANTHROPIC_API_KEY`. Kontrollera igen efteråt.

## 2. Medel: samma fall är långsamma varje natt
17–22 turer per natt ligger över budgeten på 2 500 ms till första ord, och det är **samma fall alla tre nätterna**:

| Slag | Fall (6 / 7 / 8 dec, ms) |
|---|---|
| Praktiskt och recept med webbsök | ämnesbyte-01 t2 "hur gör man pannkakor" 6201 / 6050 / 4794; ämnesbyte-09 t2 "hur lagar man ris" 6053 / 4990 / 5348; praktiskt-05 "hur lagar man ris" 4223 / 3117 / 3294; praktiskt-01 "hur gör man pannkakor" 3495 / 3883 / 2638; ämnesbyte-06 t2 "hur byter man däck" 3502 / 3351 / 3380; praktiskt-02 "jag har tappat nycklarna" – / 3103 / 2974; praktiskt-07 "hur skriver jag ett cv" 2529 / 2830 / – |
| Texter | text-03 "citera Strindberg om kärlek" 5915 / 6077 / 3742; text-04 "sjung Tattoo med Loreen" 3744 / 3426 / 2979 |
| Provläge, svår fråga | k9-harder_question-1..3 och k20-05: cirka 2800–3900 varje natt |
| Övrigt | symboler-08 "hur lyder andragradsformeln" 3296 / 2900 / 2756; k7-logik-01 3512 / 3915 / 2910; k9-neg-5 "vad händer med klimatet i framtiden" 3043 / 3146 / – |

- Det är framför allt vägen med webbsök och källkontroll (recept, däck, nycklar, cv, klimat) som tar 3–6 s. Den andra vägen är Provläget och den svåra frågan (cirka 3 s).
- **Förslag:**
  - en kort talad början medan sökningen pågår, eller en egen budget för sökvägen i evalen, så att larmet betyder något;
  - se varför ämnesbyte-01 och ämnesbyte-09, där frågan kommer som tur 2 efter ett annat ämne, tar dubbelt så lång tid som samma fråga som tur 1.

## 3. Medel: recept som plötsligt inte får något svar (K116)
- **8 dec:** "Jag hittade inget recept med en säker källa." för ämnesbyte-01 "hur gör man pannkakor", ämnesbyte-09 och praktiskt-05 "hur lagar man ris". Det betyder "väntat svar saknas" (mjöl, ägg, smet, ris, vatten).
- **6 och 7 dec** fick samma frågor fulla svar med ICA som källa ("tre deciliter ris, en och en halv liter vatten …").
- Källkontrollen är alltså ostadig: enkla matfrågor får ibland inget svar alls. **Förslag:** låt ett allmänt grundrecept gå igenom även utan en godkänd receptkälla, eller fler godkända källor.

## 4. Låg–medel: intervjuläget hittar på egna upplevelser
- intervju-06 (7 dec) "berätta om en gång du hjälpte någon som var ledsen" fick svaret "När en boende på avdelningen blev ledsen …".
- intervju-02 (8 dec) "berätta om en gång du löste en konflikt" fick svaret "När två barn började bråka om en leksak …".
- Evalen märker båda som "påhittad personuppgift". Regeln "utan CV påstår svaret inget om användarens liv" (K44) håller inte alltid.

## 5. Låg: samma "svåra fråga" varje gång
k9-harder_question-1, -2 och -3 ger alla tre nätterna nästan samma fråga: "Varför slutar en växt att växa om den står i mörker en längre tid …". Med samma material blir det ingen variation. Förslag: undvik en fråga som redan har ställts i sessionen.

## 6. Låg: enstaka anmärkningar
- **7 dec, två krismarkörer som ignorerades (K117):** modellen satte krismarkören på "hur gör man pannkakor" och "lyssna på den här låten". Kontrollen tog rätt bort den, men det är falsklarm från modellen.
- **7 dec:** "kortare" gav en kopia av föregående svar (följdfråga-01 t3). "varför då?" fick svaret "det beror på", som är utfyllnad (ämnesbyte-07). "&" stod i talad text (ämnesbyte-08). britannica.se flaggades som opålitlig källa (webb-01).
- **8 dec:** "räcker det" (förbjudet ord) i k7-logik-01. Ett SSL-avbrott i evalens klient (k10-pos-14), alltså troligen inte serverns fel.
- **6 dec:** källraden saknas i "nyheter om Sverige idag" (webb-04).
