# A175 – Skriv åt mig och Sammanfatta med telefonens egen modell (D286)

Angela Schrute (moln, Fable 5.2), 2026-12-01. Uppdrag: Deangelo 09:28 och A175 i kön. När `/exam write` eller `summarize` svarar `provider_*` ska telefonens modell skriva eller sammanfatta i stället: samma `OnDeviceModel` som i A159, en gång, med raden om telefonens modell (Kellys ord, Ke102), inga krediter och inget till servern. Först Kevins krisfil (K129) på ämnet eller texten: stark träff ger serverns stödsvar och inget manus. Utan telefonmodell visas dagens rad. Bakgrund: Anthropic-krediterna är slut, så Skriv åt mig fungerar inte på Arons telefon i dag.

## Kort

- **När serverns modell är nere skriver telefonens egen modell**, en gång, och raden under fältet säger det: "Skrivet med telefonens egen modell. Ändra om du vill." Sammanfatta på samma sätt: "Sammanfattat med telefonens egen modell. Ändra om du vill."
- **Inga krediter, och inget skickas** för telefonens arbete. Servern får en fråga (den som svarade 503), sedan inget mer.
- **Krislagret körs först, på telefonen**, från Kevins fil. En träff ger serverns stödsvar och inget manus.
- **Utan telefonmodell** (ingen Apple Intelligence, eller inte på språket) visas raden "Det gick inte att skriva just nu. Försök igen om en stund, eller skriv själv."
- **Den riktiga modellen är inte körd.** Testerna använder låtsasserver och låtsasmodell. Aron provar på telefon.
- 0 ElevenLabs, inga riktiga modellanrop.

## Så går det till

1. Appen frågar servern som vanligt.
2. Svarar servern 503 `provider_*` tar telefonen över. Andra fel (inget nät, en gräns) säger sin rad som förut, och telefonens modell tillfrågas inte för Skriv åt mig. Sammanfatta gick redan till telefonen när servern inte kunde (D258); det är oförändrat.
3. Telefonen kör krislagret på ämnet (Skriv åt mig) eller texten (Sammanfatta).
4. Ingen träff: telefonens modell får serverns egen instruktion och serverns eget meddelande ur filen och skriver en gång.
5. Texten städas som på servern (ingen inledningsrad, inga markdown-tecken, inga citattecken runt).

## Krislagret på telefonen

Filen `backend/supabase/functions/_shared/crisis-v1.json` görs av Kevin ur serverns kod och bärs med i appen. Appen ändrar den aldrig.

| Träff | Vad som händer |
|---|---|
| Stark | Serverns stödsvar, på svenska eller engelska som servern väljer, och till rätt person (den som säger det, eller den som berättar om någon annan). Inget manus. |
| Svag | Serverns andra kontroll görs, av telefonens modell, med serverns egen fråga ur filen. Svarar den "nej" skrivs texten. Svarar den något annat ges stödsvaret. |
| Svag, och kontrollen går inte att göra | Inget skrivs, och raden är dagens (D285 B: en kontroll som inte går att göra är som en modell som är nere). |
| Modellen själv svarar `[[KRIS]]` | Stödsvaret, som på servern. |
| Filen saknas eller går inte att läsa | Telefonen skriver ingenting alls. |

- **Skriv åt mig vid träff:** stödsvaret kommer där texten annars hade kommit, som när servern svarar. Raden om telefonens modell visas inte.
- **Sammanfatta vid träff:** stödsvaret visas som raden under fältet, och användarens egen text står kvar orörd.

### Varför den andra kontrollen behövs

Deangelos uppdrag säger vad en stark träff ska ge. Det säger inget om svaga träffar. Serverns svaga regel är "ett ord för jag och ett ord om liv eller död i samma text". På svenska är "i" ett av orden för jag (engelskans I), så nästan varje skoltext om biologi eller historia blir en svag träff: "växter lever i jorden", "hur många dog i kriget". Utan den andra kontrollen hade telefonen vägrat de flesta texter. Därför gör telefonen samma kontroll som servern, med serverns fråga. Det är mitt val; det står i beslutet.

## Att servern och telefonen inte glider isär

- Kevins servertest jämför filen med koden.
- Filen bär sina egna 53 fall med serverns utfall (nivå, vem det handlar om, språk). Kevins servertest kör dem mot serverns kod.
- Appens test kör **samma fall ur samma fil** med telefonens mönstermotor (ICU).
- Läser telefonen ett mönster annorlunda, eller ändras filen utan sina fall, blir bygget rött på den ena sidan.
- Språket för stödsvaret väljs som servern väljer det (samma ordräkning, inte en språkigenkännare): en kort text är för kort för att avgöra, och då gäller appens språk.

## Teknik

- `Lumen/Core/Answer/CrisisCheck.swift`: `CrisisFile` (filens form), `CrisisCheck` (`level`, `isAboutOther`, `support`, `around`, `checkMessage`, `isCrisis(reply:)`, `writeMessage`, `summarizeMessage`, `bundled`).
- `Lumen/Core/Repetition/SayWriter.swift`: `SayWriter` har `crisis` och `note`; `write(about:)` går till telefonen vid `.modelDown`; `summarize` kör krislagret före telefonens modell; `cleaned`.
- `project.yml`: filen är en resurs i appen; testfallen är en resurs i testerna.
- Orden (Ke102): `SayPhoneWriterText.written`, `.summarized`; `SayStartText.writeFailed` har fått "…, eller skriv själv."
- **För vyn (rad till Angela Fable):** visa `writer.note` under fältet när den inte är nil, på samma plats som "Skrivet åt dig. Ändra om du vill."

## Testresultat

- **iOS build 46614743561 grön** på `angela/a175` (2357f74f), som var main plus A176 plus A175: enhetsbygge med varningar som fel, hela sviten, Release-arkivet och Release-kontrollen. Det gick igenom på första hela körningen (den första starten av jobbet avbröts innan något steg hade körts; jag startade om det). *Verified in CI.*
- Det betyder också att **Kevins fil lästes av telefonens mönstermotor i simulatorn och gav serverns utfall på alla 53 fall**.
- Main har fått A178 sedan grenbygget; sammanslagningen gick utan krockar. Main-bygget skrivs in i STATUS.


- `LumenTests/A175PhoneWriterTests.swift`, 21 tester i två sviter:
  - **Låtsasserver som svarar 503 `provider_quota`** (hela vägen från HTTP-svaret): telefonens text kommer, och servern får exakt en fråga.
  - **Låtsasmodell, svenska:** skriver en gång med serverns meddelande och regler.
  - **Engelska:** meddelandet säger English, och raden finns på engelska.
  - **Kristräff:** stark träff ger stödsvaret och modellen tillfrågas aldrig; om någon annan ger raden om hur man hjälper; engelska ger engelska.
  - **Svag träff:** "nej" skriver, "ja" ger stödsvaret, ingen kontroll ger ingenting.
  - **Ej tillgänglig:** ingen modell, modell utan svenska, modell som inte svarar, tomt svar – dagens rad.
  - Utan krisfil skrivs inget. Bara 503 `provider_*` skickar Skriv åt mig till telefonen.
  - Sammanfatta: telefonens rad, stödsvaret med texten kvar, den andra kontrollen.
  - Filen appen bär: de 53 fallen med serverns utfall, stödtexterna på båda språken, meddelandena, och vad den andra kontrollen läser i en lång text.
- `LumenTests/A173SayStartTests.swift`: två rader ändrade (telefonen skriver nu vid `provider_*`; den nya felraden).
- **Ingen röd körning först:** nytt API.

## Kända begränsningar och risker

- **Telefonens modell är liten.** Deangelos D284 sa att en text man ska plugga på inte skrivs av telefonens modell, eftersom den hittar på. D286 ändrar det när servern inte kan. Raden under fältet säger vem som skrev, och serverns regel "bara det du är säker på" står i instruktionen, men det hindrar inte fel. Värt att Aron läser några texter den skriver.
- **Den andra kontrollen görs av samma lilla modell.** Säger den "nej" fel skrivs en text; skrivinstruktionen har då `[[KRIS]]` som andra skydd. Säger den "ja" fel får en elev stödsvaret på en fråga om andra världskriget.
- **Långa texter** (Sammanfatta) kan vara för långa för telefonens modell; då visas raden att det inte gick.
- **Ett avklippt svar** städas inte till sista hela mening som på servern; telefonens modell säger inte att den klippte.
- **Tobys låtsasmodell** på simulatorn svarar alltid samma mening, på engelska för Skriv åt mig (instruktionen är serverns, på engelska).

## Concerns

- En liten modell på telefonen avgör nu ibland om en text handlar om att skada sig själv. Jag har hållit mig till serverns ordning och serverns ord, och valt det försiktiga hållet där uppdraget var tyst (ingen kontroll → inget skrivs). Kevin och Oscar bör säga om telefonens andra kontroll behöver egna fall: de 53 fallen prövar orden, inte vad en liten modell svarar.

## Nästa steg

- Aron på telefon (Apple Intelligence på): Skriv åt mig med ett vanligt ämne medan serverns modell är nere; texten ska komma med raden om telefonens modell.
- Angela Fable: `writer.note` under fältet.
- Toby: E2E med `LUMEN_TEST_HEADER` som ger 503 `provider_quota` och `-OnDeviceMock sv,en`.
