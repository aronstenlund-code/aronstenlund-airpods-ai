# Provlista för TestFlight (första gången, ca 40 min)

För Aron och testare som installerar EarMind från TestFlight. Skriven av Toby (apptestare) 2026-12-01 (T68,
LANSERINGSPLAN). Varje steg säger vad du gör, vad som ska hända och vad du skickar. Det som står under "Ska hända" kommer från
appens kod och från simulatortesterna i CI (T64–T67). Avsnitt 3b och 5n–5q kommer från besluten D298 och D299 och är prövade i CI i simulatorn (T70 och T69, 2026-12-02), inte på telefon. Inget av det är provat på telefon från TestFlight än. Det är
därför listan finns.

**Releaseplanen (D307):** TestFlight senast onsdag 9 december, inskickning till App Store senast lördag 12 december.
Avsnitt 6b (prov från foton), 7b (hjälpen och namnet EarMind) och 8c (Radera konto) lades till 2026-12-05 för
releasen: provet är appens huvudsak, och Apple kräver att man kan radera kontot i appen. 7b gäller när D308
(hjälpchatten bakom bladet) och L1 (inga "Lumen") ligger i bygget; byggnumret står i Toby-rapporten.

**Du behöver:** en iPhone med iOS 26, AirPods (helst AirPods Pro eller AirPods 4), internet och ett tyst rum.
TestFlight-bygget är **Beta**: det har testläget, och köp kostar inga pengar (Apples sandlåda).

**Så rapporterar du:** skicka stegets nummer och **J** (det blev som det ska) eller **N** och vad som hände. Exempel:
`4c N – Spela nu syntes inte`. Ta en skärmbild när något ser fel ut. I TestFlight skickar du den genom att ta
skärmbilden och trycka **Dela beta-feedback**. Skriv alltid din telefonmodell, iOS-version och AirPods-modell
en gång överst.

---

## 1. Installera (3 min)

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 1a | Öppna inbjudan (mejl eller länk) på telefonen. Installera **TestFlight** från App Store om den saknas. | TestFlight visar EarMind med knappen **Installera**. | J/N |
| 1b | Tryck **Installera** och sedan **Öppna**. | EarMind startar. Den orangea TestFlight-pricken syns vid namnet på hemskärmen. | J/N + byggnumret som TestFlight visar |

## 2. Första starten och samtycket (3 min)

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 2a | Läs första sidan. | Det står **Välkommen till EarMind** och vad som skickas till servern. Det står att inget konto behövs. | J/N |
| 2b | Tryck **Läs mer** och läs. Gå tillbaka och tryck **Fortsätt**. | Du kommer till Start. Ingen mikrofonfråga ännu: Start lyssnar inte. | J/N |
| 2c | Kommer en fråga om aviseringar, tryck **Tillåt**. Kommer något annat, skriv vad det var. | Högst en fråga från iOS. | J/N + vilka frågor som kom |

## 3. Lyssna och fråga (4 min)

Sätt i AirPods.

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 3a | Tryck **Fler lägen** och välj ett läge som lyssnar, till exempel **Bara fråga**. | Först visas sidan **Innan du börjar** med punkterna om mikrofonen. Knappen heter **Jag förstår, starta EarMind**. | J/N |
| 3b | Tryck **Jag förstår, starta EarMind**. Svara **Tillåt** på iOS fråga om mikrofonen. | Det syns tydligt att appen lyssnar, och den orangea mikrofonpricken syns högst upp. | J/N + skärmbild |
| 3c | Säg högt: "Vad är fotosyntes?" | Ett kort svar hörs i AirPods inom några sekunder. | J/N + ungefär hur många sekunder |
| 3c2 | Säg högt: "EarMind, förhör mig på fotosyntes." Säg sedan samma sak med "Lumen" först. | Båda gångerna kommer en kontrollfråga om fotosyntes i AirPods. Appens texter säger EarMind (L1), men båda namnen väcker; "EarMind" är mindre prövat i tal. | J/N för EarMind och för Lumen |
| 3d | Tryck **Avsluta**. | Lyssningen slutar. Mikrofonpricken försvinner. | J/N |

**Rösten görs en gång (D330, tillagt 2026-12-13 av Angela Schrute).** Gäller när en ElevenLabs-röst är vald i
**Inställningar › Röst**, inte iPhonens röst. Prövat i CI med låtsasröst, inte på telefon.

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 3m | Starta ett läge som lyssnar. Säg bara "EarMind" och vänta på svaret. Gör det tre gånger. | Du hör **"Ja?"** alla tre gångerna, med den röst du har valt och likadant varje gång. Andra och tredje gången kommer det minst lika fort som första. | J/N + om någon gång lät annorlunda |
| 3n | Gå till **Inställningar › Röst**. Tryck på den lilla spela-knappen vid en röst och lyssna klart. Tryck tre gånger till på samma röst. | Provet låter likadant alla gånger. Från andra gången börjar det direkt. | J/N + om det lät annorlunda eller hackade |
| 3o | Slå på **Flygplansläge**. Tryck på spela-knappen vid samma röst igen. Slå sedan av Flygplansläge. | Provet hörs ändå, med samma röst: ljudet finns på telefonen. (En röst du inte har lyssnat på förut läses med iPhonens röst utan nät.) | J/N |
| 3p | I ett läge som lyssnar: fråga något med långt svar, till exempel "Förklara fotosyntesen i fem meningar." Lyssna till slut. Ställ frågan en gång till och avbryt mitt i med en ny fråga. | Meningarna följer på varandra utan längre pauser än förut. Den nya frågan avbryter och får sitt svar som vanligt. | J/N + ungefär hur lång den längsta pausen mellan två meningar var |

## 3b. Bladet före AI-tjänsterna (4 min, D299, A183/A184)

Första gången appen ska skicka något till Anthropic eller ElevenLabs utanför lyssnarlägena kommer ett kort blad,
**Så görs ljudet och texten** (Kellys ord, `docs/design/upplysning-ai-och-mikrofon.md` §1). Det säger att ElevenLabs
läser upp och att Claude från Anthropic skriver, att foton och dokument inte sparas, och att din egen inspelning och
videor stannar på telefonen. Knapparna är **Jag förstår, fortsätt** och **Inte nu**. Det gäller till exempel Säg med
AI-röst, Skriv åt mig, Sammanfatta, Komprimera, Nytt prov med foton, text eller dokument, provfrågor, Mina svar och
frågor till hjälpen (bladets text nämner de tre sista sedan D308). Gör stegen i den här
ordningen, före avsnitt 4. Bladet byggs i A184; står det något annat på bladet, skriv av det i 3g.

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 3e | Gå till Start, tryck **Spela in**, säg en mening och tryck **Stopp**. Tryck Spela. | Inget blad. Inspelningen spelas med din egen röst. | J/N |
| 3f | Tryck **Video** och välj en kort video med ljud. Tryck Spela. | Inget blad. Videons ljud spelas. | J/N |
| 3g | Ta bort klippen. Tryck **Skriv**, skriv två meningar och tryck **Spela nu**. | Bladet **Så görs ljudet och texten** kommer innan något skickas. | J/N + skärmbild av bladet |
| 3h | Tryck **Inte nu**. | Raden "Du kan spela in själv och bifoga video utan det här." Inget skickas och inga krediter går åt. Det du skrev finns kvar och läses med telefonens egen röst (A183). | J/N + skärmbild |
| 3i | Tryck **Spela in** igen och spela in en mening. | Inspelningen fungerar fortfarande utan ja. | J/N |
| 3j | Tryck **Spela nu** på texten igen. Bladet kommer igen; tryck **Jag förstår, fortsätt**. | Texten spelas med AI-rösten i AirPods. Bladet kommer inte fler gånger. | J/N |
| 3k | Öppna **Inställningar › Integritet och samtycke**. | Valet finns där och står på ja, med samma text som bladet. Det går att ta tillbaka. | J/N |
| 3l | Tryck **Spela in** första gången på en ny telefon (eller efter att ha installerat om appen). | iOS frågar om mikrofonen. Frågan börjar "EarMind använder mikrofonen när du spelar in din egen röst och när du startar ett läge som lyssnar." | J/N + skärmbild av frågan |

## 4. Säg i AirPods: de tre valen (8 min)

Gå till Start. Har du redan något i Säg i AirPods, ta bort det först (håll fingret på klippet och välj **Ta bort**).

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 4a | Titta på Start. | Frågan **Vad vill du höra i örat?** och tre val: **Skriv**, **Spela in** och **Video**. | J/N |
| 4b | Tryck **Skriv**, skriv två meningar och tryck **Spela nu**. | **Nu** och **En gång** är redan valda. Det börjar spela i AirPods efter högst tre tryck från Start, och kortet säger **Spelar i AirPods**. En text kostar krediter. Kostnaden står före Spela. | J/N + hur många tryck det blev |
| 4c | Tryck **Stoppa**. Tryck **Skriv åt mig**, skriv ett ämne, till exempel "fotosyntesen för åk 8", och tryck **Skriv**. | En text om ämnet kommer i fältet. | J/N |
| 4d | Töm fältet. Tryck **Spela in**, säg en mening och tryck **Stopp**. | Inspelningen blir ett klipp på bandet. Det står att den är gratis: din egen röst använder inga krediter. | J/N |
| 4e | Tryck på **Spela** och lyssna. | Du hör din egen röst i AirPods. | J/N |
| 4f | Under bandet: tryck **Video** och välj en kort video med ljud från ditt bibliotek. | Bara ljudet läggs till som klipp. Det står att videon inte lämnar telefonen. | J/N |
| 4g | Välj **I en kvart** under **Hur länge?** och tryck Spela. | Klippen spelas i tur och ordning, och kortet säger **Klipp 1 av 3**, 2 av 3, 3 av 3 och sedan 1 av 3 igen. | J/N |
| 4h | Under spelningen: tryck **en gång** på AirPods (klämma på skaftet), och sedan en gång till. | Det pausar och fortsätter. | J/N |
| 4i | Tryck **Stoppa**. Håll fingret på ett klipp och välj **Ta bort**. Spela in ett nytt. | Det nya klippet läggs till och går att spela. Det här var Arons fel 09:31 (T67). | J/N |

## 5. Om en timme och när som helst (5 min att starta, sedan väntan)

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 5a | Välj **Om en timme** under **När?** och tryck Spela. **Lås telefonen.** | Kortet och låsskärmen säger **Startar om 59 min**. | J/N + skärmbild av låsskärmen |
| 5b | Testläget: håll fingret länge på **När?** och välj **Om 2 minuter (test)**. Lås telefonen och vänta. | Efter två minuter börjar det spela i AirPods av sig självt, eller så kommer en påminnelse. Trycker du på påminnelsen börjar det. | J/N + vilket av dem som hände |
| 5c | Tryck **Välj tid…** och välj en tid som redan har varit i dag. | Valet säger **I morgon** och klockslaget. | J/N |
| 5d | Välj **Tills jag stoppar** och tryck Spela. Låt det gå tre varv. | Kortet säger **Upprepas tills du stoppar**. Det slutar bara när du trycker **Stoppa**. | J/N |
| 5e | Tryck **Välj längd…**, välj 1 tim 30 min och tryck **Klar**. | Valet säger **1 tim 30 min** och knappen **Spela nu, i 1 tim 30 min**. | J/N |
| 5n | Tryck **Välj tid…** och välj en tid **59 minuter** fram. Raden säger "Det börjar 10:59. Ha dina AirPods i." (med din tid). Tryck Spela och lås telefonen. Låt den ligga. | Kortet säger **Startar** och klockslaget, och låsskärmen räknar ned. Vid tiden börjar bandet av sig självt i AirPods, utan att du gör något. (Tyst väntan, D298.) | J/N + började det i tid? |
| 5o | Tryck **Välj tid…** och välj en tid **61 minuter** fram. | Raden säger "Du får en påminnelse 11:01. Tryck på den, så börjar det i dina AirPods." (med din tid). | J/N + skärmbild av raden |
| 5o2 | Tryck Spela och lås telefonen. Vänta till tiden. | Kortet säger **Påminnelse 11:01**. Låsskärmen har ingen spelare som väntar och ingen orange prick. Vid tiden kommer påminnelsen "Dags att lyssna". Tryck på den, så spelar bandet. | J/N + skärmbild av påminnelsen |
| 5p | Välj **07:00** (blir **I morgon 07:00**) och tryck Spela. Tryck sedan **Avbryt**. | Raden säger "Du får en påminnelse i morgon 07:00. …", knappen "Spela i morgon 07:00", och kortet "Påminnelse i morgon 07:00". Efter Avbryt kommer ingen påminnelse i morgon. | J/N |
| 5q | Stäng av aviseringar för EarMind i iOS Inställningar och gör om 5o. | Raden "Slå på aviseringar för EarMind, annars kommer ingen påminnelse." Inget sätts. Slå på aviseringarna igen efteråt. | J/N |

## 5b. Bandet med Siri, låst skärm (5 min, A181)

Angela Schrutes åtta steg, i kortform (det långa står i `reports/2026-12-01-2145-angela-a181-bandet-med-siri.md` §4).
Gör ett band med tre egna inspelningar. Välj **Tills jag stoppar**, tryck **Spela nu**, lås telefonen och ha AirPods i.

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 5f | "Hej Siri, nästa klipp i EarMind" | Klipp 2 börjar. | J/N + fortsatte ljudet av sig självt efter Siri, eller blev det tyst? |
| 5g | "Hej Siri, spela klippet igen i EarMind" | Samma klipp från början. | J/N |
| 5h | "Hej Siri, stoppa EarMind" | Tyst. Låsskärmens spelare försvinner. | J/N |
| 5i | "Hej Siri, nästa klipp i EarMind" igen | Siri säger "Inget spelas i EarMind just nu." | J/N |
| 5j | "Hej Siri, spela mitt band i EarMind" (låst skärm) | Bandet spelas en gång från klipp 1. | J/N |
| 5k | Svep bort appen och säg samma sak. | Bandet spelas ändå. | J/N + om Siri bad dig låsa upp eller öppna appen |
| 5l | Lägg till en ny text som inte har spelats, och säg "spela mitt band i EarMind". | Siri säger vad det kostar och spelar inte. | J/N |
| 5m | Öppna Genvägar och sök på EarMind. | Nästa klipp, Klippet igen, Stoppa och Spela ditt band finns. | J/N |

Skriv också vilka fraser Siri inte förstod.

## 6. Spela in själv i ett prov (2 min)

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 6a | Tryck **Nytt prov**. | Valet **Spela in själv** finns. | J/N |
| 6b | Tryck **Spela in själv** och spela in en fråga och ett svar. | Kortet sparas och går att spela upp med din egen röst. | J/N |

## 6b. Ett prov från foton (6 min)

Det här är appens huvudsak. Du har redan sagt ja i bladet (3j), så det kommer inte här. Har du sagt Inte nu: bladet
kommer före Skapa frågor, och då ska du trycka **Jag förstår, fortsätt**.

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 6c | Tryck **Nytt prov** › **Fota sidor** och fota en sida ur en lärobok (eller välj en bild med text). | Bilden syns under Material. Knappen **Skapa frågor** går att trycka på. | J/N |
| 6d | Tryck **Skapa frågor**. | Sidan **Stämmer det här?** med frågor och svar, och vad provet kostar i krediter. | J/N + antal frågor och ungefär hur många sekunder |
| 6e | Tryck **Ser rätt ut** och sedan **Starta prov**. Första gången visas **Styr med dina AirPods**: gör som det står. | "Gör ljudet …" och sedan första frågan i AirPods inom några sekunder. | J/N + sekunder till första frågan |
| 6f | Lås telefonen. Efter en fråga: tryck **1 gång**, sedan **2 gånger**, sedan **3 gånger** och **3 gånger** igen. | 1: hela svaret. 2: bara första meningen. 3: paus, och 3 igen fortsätter. | J/N per tryck |
| 6g | Gå tillbaka till Start. | Provet står i listan och kan startas igen utan att det kostar något. | J/N |

## 7. Köpbladet i sandlådan (3 min)

Köp i TestFlight görs i Apples sandlåda: du betalar inget, även om priset står i kronor.

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 7a | Öppna köpbladet (**Fyll på**). | Fyra produkter med pris från App Store: 100, 500 och 2 000 krediter och veckoabonnemanget. **Villkor**, **Integritet** och **Återställ köp** finns. | J/N + skärmbild |
| 7b | Köp **100 krediter**. | Apples ruta säger att det är sandlådan och att du inte debiteras. Efteråt syns 100 krediter mer. | J/N + saldot före och efter |
| 7c | Tryck **Återställ köp**. | Inget fel. Saldot ändras inte, eftersom krediter inte återställs. | J/N |
| 7d | Avbryt ett köp i Apples ruta. | Inget dras och inget felmeddelande som skrämmer. | J/N |

## 7b. Hjälpen och namnet (3 min, D308, L1)

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 7e | Gå till **Inställningar › Integritet och samtycke** och slå **av** reglaget för ElevenLabs och Claude. Öppna **Inställningar › Fråga om EarMind** och skriv en fråga, till exempel "Hur gör jag ett prov?". | Bladet **Så görs ljudet och texten** kommer innan frågan skickas. Tryck **Inte nu**: inget skickas och det står vad du kan göra i stället. | J/N + vad som stod |
| 7f | Skriv frågan igen och tryck **Jag förstår, fortsätt** i bladet. | Ett svar om EarMind kommer i chatten. Reglaget i Inställningar står på igen. | J/N |
| 7g | Titta efter ordet **Lumen** överallt: hemskärmen, Start, Inställningar, iOS frågor om mikrofon och aviseringar, låsskärmens spelare, Siri och Genvägar, iOS **Inställningar › EarMind**. | Det står **EarMind** överallt, aldrig Lumen. Det du **säger** till appen för att väcka den ändras inte. | J/N + skärmbild där Lumen syns |

## 8. Till sist (2 min)

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 8a | **Inställningar** → ta bort allt. | Samtyckessidan visas igen nästa gång ett läge som lyssnar startas. | J/N |
| 8b | Något som kändes fel, långsamt eller oklart? | – | Fritt, en rad per sak |
| 8c | **Sist av allt**, när du inte behöver något mer från testet: **Inställningar › Radera konto**, bekräfta. | Före bekräftelsen: **Radera kontot?** och "Allt du har gjort raderas, både på telefonen och hos oss: prov, texter, ljud, krediter, historik och inställningar. Det går inte att ångra.", och raden om att veckokortet sägs upp i iOS Inställningar. Efteråt: **Kontot är raderat** och "EarMind börjar om som ny på den här telefonen." | J/N + skärmbild av texten före bekräftelsen |

## 9. Version 1.1: anteckningar i örat (30 min, D335)

**Bara för ett bygge från grenen `next`**, inte för 1.0. Angela Schrutes rader (2026-12-13); 9q–9v är Toby (moln), T78. Ha AirPods i och en klocka
med sekunder. Skriv antalet sekunder där det står.

| | Gör | Ska hända | Skicka |
|---|---|---|---|
| 9a | Skriv två nya meningar i **Skriv** och tryck **Spela nu**. Ta tid från trycket till första ljudet. | Ljudet börjar inom några sekunder. | J/N och sekunder |
| 9b | Klistra in en ny text med sex stycken (en tomrad mellan dem) och tryck **Spela nu**. Ta tid. | Första stycket börjar utan att vänta på de andra. Det blir ingen lång tystnad mellan styckena. | J/N och sekunder |
| 9c | Tryck **Stoppa** och spela samma text igen. | Den börjar direkt. | J/N |
| 9d | Skriv en ny text, tryck **Spela nu** och lås telefonen direkt, innan ljudet har börjat. | Ljudet börjar ändå, med låst skärm. | J/N |
| 9e | Spela en text på minst tio minuter (**I en kvart** går bra) med låst skärm och telefonen i fickan. | Den läser hela tiden, genom alla stycken. | J/N, och när den tystnade om den gjorde det |
| 9f | Titta på låsskärmen medan den läser. Tryck på nästa och förra där. | Textens namn och **Mening 3 av 12**. Ordet stycke står inte där. Nästa går till nästa mening, förra till förra. Tidslinjen gäller hela texten. | J/N |
| 9g | Spela en text med flera stycken. Tryck **en** gång på AirPods, en gång till, sedan **två** gånger, sedan **tre** gånger. | Paus, fortsätter, nästa mening, förra meningen. Den byter inte stycke av två tryck. | J/N |
| 9h | Spela anteckningar som är **en enda paragraf utan radbrytning** (minst fem meningar; en fotad sida med tät text duger). Tryck **två** gånger, sedan **tre**. | Två tryck går till nästa mening, tre till förra. Texten tar inte slut av trycken. | J/N |
| 9i | Tryck **Stoppa** mitt i de anteckningarna. Titta under **Senaste**. Tryck på raden. | Raden **Fortsätt där du slutade** finns. Den börjar vid meningen där du stoppade, inte från början. | J/N |
| 9j | Spela texten med sex stycken, vänta till mitten av stycke 3 och tryck **Stoppa**. Tryck **Fortsätt där du slutade** under Senaste. | Den börjar vid meningen där du stoppade, inte från styckets början. | J/N |
| 9k | Spela en text, stäng appen helt (svep bort den) mitt i och öppna den igen. | Raden **Fortsätt …** finns under Senaste och börjar där du var. | J/N |
| 9l | Pausa med ett tryck på AirPods, lås telefonen och vänta fem minuter. Tryck en gång på AirPods. | Den fortsätter från början av meningen. | J/N |
| 9m | Ring telefonen från en annan telefon medan den läser. Lägg på. | Den pausar under samtalet. Efteråt fortsätter den av sig själv, eller efter ett tryck. | J/N, och vilket |
| 9n | Ta ut en AirPod medan den läser. Sätt in den igen. | Den pausar och fortsätter. | J/N |
| 9o | Ta tid från Start: **Skriv**, **eller fota en sida**, fota en sida anteckningar, **Klar**, **Spela nu**, till första ljudet. | Målet är under 30 sekunder. | Sekunder, och var det tog tid |
| 9p | Slå på flygplansläge och spela en text som du har spelat förut. | Den börjar direkt, utan nät. | J/N |
| 9q | **Mer**, **+**, **Lägg till fil**: välj en textfil eller PDF i Filer (På min iPhone eller iCloud Drive). Tryck **Spela nu**. Ta tid från filvalet till första ljudet. | Filens text står i fältet och läses. Ingen text tappas i början. | J/N och sekunder |
| 9r | **Mer**, **+**, **Klistra in länk**: en riktig artikel (till exempel en nyhetssida). Tryck **Spela nu**. | Artikelns text läses, inte menyer, kakrutor eller reklam. | J/N, och vad som lästes som inte hörde dit |
| 9s | Kopiera en text i Safari, öppna EarMind, **Skriv**, **Klistra in**. | Frågar telefonen om du tillåter att klistra in: säg Tillåt. Hela texten hamnar i fältet. | J/N, och om frågan kom |
| 9t | Klistra in en lång text (en hel artikel, minst 30 stycken) och tryck **Spela nu**. Ta tid. Tryck sedan på stycke 6 i listan under kortet. | Första ljudet kommer lika fort som för en kort text. Stycke 6 hörs inom några sekunder efter trycket, ingen lång tystnad. | J/N och sekunder |
| 9u | Spela en **ny** lång text. När första stycket hörs: slå på flygplansläge och lyssna vidare. | När stycken utan ljud kommer säger appen det (på skärmen eller i örat). Den blir inte bara tyst. Skriv vad du hörde. | J/N, och vad som hände |
| 9v | Spela en text halvvägs, tryck **Stoppa**, slå på flygplansläge och tryck **Fortsätt …** under Senaste. | Den fortsätter från meningen där du var, utan nät. | J/N |
| 9w | Gör ett band med två textklipp som har två meningar var. Spela det och tryck **två** gånger tre gånger i rad. | Nästa mening varje gång. Efter det första klippets sista mening kommer det andra klippets första. Kortet säger **Klipp 2 av 2** då. | J/N |
| 9x | Gör ett band med en inspelning och en text. Tryck **två** gånger under inspelningen. Spela igen och tryck **tre** gånger en bit in i inspelningen. | Två tryck går till nästa klipp. Tre tryck börjar om inspelningen. | J/N |
| 9y | Med ett band av textklipp, låst skärm: säg "Hej Siri, nästa klipp i EarMind" och sedan "Hej Siri, spela klippet igen i EarMind". | Siri går till nästa **klipp** (inte nästa mening) och börjar sedan om det klippet. | J/N |
| 9z | Bara om du redan använder ett eget röstkommando för "igen": säg det mitt i en mening i en text. | Meningen läses om från början. Säger du det precis när en mening har börjat läses meningen före. | J/N |
| 9å | Spela en text med sex meningar och tryck **Stoppa** i den fjärde. Ändra texten: skriv en ny mening allra först och spara. Tryck **Fortsätt där du slutade**. | Den börjar vid samma mening som du stoppade i, inte en mening för tidigt. | J/N |
| 9ä | Fota en tät sida, tryck Spela: hörs en skarv efter första meningen? (D341. Bara när Kevin har sagt att delningen är på för ditt konto; före det delas inget.) | Nej. Första meningen och resten låter som en uppläsning: ingen extra paus och inget nytt tonfall vid andra meningen. Skicka även sekunderna till första ljudet. | J/N + s |
| 9ö | Spela en lång text med AirPods. Slå på flygplansläge mitt i. | Uppläsningen fortsätter med telefonens egen röst från samma mening inom några sekunder (D346). |
| 9ø | Skriv en ny text i flygplansläge och tryck **Spela**. | Telefonens egen röst läser texten. Ingen ElevenLabs-röst, inget felmeddelande som stoppar. |
| 9aa | Som 9ö men med låst skärm. | Telefonens röst hörs i AirPods också med låst skärm. Om det blir tyst: skriv vid vilken mening. |
| 9ab | Tryck **tre** gånger tidigt i en mening (under 3 s), och sedan tre gånger långt in i en mening. Gör det också på låsskärmen. | Tidigt: förra meningen spelas. Långt in: samma mening börjar om. |
| 9ac | (Svårt att framkalla; bara om det händer.) Om du hör "Ljudet gick inte att göra. Öppna EarMind." | Uppläsningen pausas. Ett tryck på AirPods ska försöka igen. Skriv vad som hände före. |
| 9ad | Markera en text i **Anteckningar**, tryck Dela och välj **Spela i EarMind**. | EarMind öppnas på Start med texten i fältet och Spela överst. Öppnas inte appen: raden "Det ligger i EarMind. Öppna appen och tryck Spela i AirPods." – öppna då appen själv och se att texten är där. Skriv vilket som hände. |
| 9ae | I **Safari**: Dela en artikel → Spela i EarMind. | Artikelns text hamnar i fältet (läst från sidan), inte bara rubriken. |
| 9af | I **Filer**: Dela en PDF med text → Spela i EarMind. | PDF:ens text hamnar i fältet. |
| 9ag | I **Bilder**: Dela två foton av en sida med text → Spela i EarMind. | "Kolla texten" visar sidornas text (läst på telefonen). |
| 9ah | Dela en film eller en låt. | "Spela i EarMind" finns inte i delningsbladet. |
| 9ai | Dela en text men öppna inte EarMind. Öppna appen nästa dag (efter mer än ett dygn). | Texten läggs inte i fältet så långt efteråt. |
| 9aj | Spela en text och tryck **Stoppa**. Fota sedan en sida och tryck **Spela i AirPods** i Kolla texten. Tryck direkt på **Ångra** i raden "Din förra text ligger i Senaste". (D350, Toby T78) | Bara sidan spelas, inte den förra texten. Raden syns i ungefär sex sekunder. Ångra lägger tillbaka den förra texten i fältet. |
| 9ak | (När Kevin har sagt att delningen är på för ditt konto, D341/D352.) Klistra in en text vars första stycke är långt (minst 5–6 meningar) i Säg och tryck **Spela**. Lyssna efter första två meningarna. Tryck sedan **Stoppa** mitt i stycket och **Fortsätt**. | Första ljudet kommer snabbare än förut. Ingen hörbar skarv, paus eller tonbyte efter de första meningarna. Fortsätt börjar på rätt mening. "Stycke 1 av …" räknar stycket som ett. Skriv om du hör skarven och efter vilken mening. |
| 9al | Klistra in en lång text (första stycket minst 6–7 meningar) i Säg, slå på flygplansläge direkt efter **Spela** och vänta. (D353) | Efter cirka 20 s säger telefonens röst "Det tar lite längre tid." en gång. Pausar du före dess sägs inget. |
| 9am | Skriv en text i Säg utan att spela den. Dela en annan text till EarMind, öppna appen och stäng den sedan helt. Öppna igen. (D353, när Fables markering finns) | Den skrivna texten står i Senaste med en prick (inte spelad än) och går att lägga tillbaka. |
| 9an | Dela en text till EarMind och öppna inte appen på mer än ett dygn. Öppna sedan. (D353) | Inget läggs i fältet, och delningen är borta (den ligger inte kvar och tar plats). |
| 9ao | Ny installation (eller ta tillbaka lyssnarsamtycket i Inställningar). Skriv och spela en text, öppna **Fler lägen** och tryck **Sov**. (D358) | Samtyckesbladet visas; ingen orange prick. **Avbryt**: inget startar. **Jag förstår**: natten startar och iOS mikrofonindikator syns. |
| 9ap | Öppna **Inställningar**. (D360) | Ordningen: Språk, Röst för uppläsning, Hastighet, Krediter, Påminnelser, Historik …; längst ned **Fler lägen (beta)** med Aktiveringsord, Läs upp svaren, Röst för svaren och Studieplan. Röst för uppläsning visar rösten och en pil. Röst för uppläsning öppnar röstbladet och valet syns i provet; Hastighet ändrar tempot i nästa prov. |
| 9aq | Slå på **VoiceOver**. Spela en text, sätt markören på texten i spelaren och dubbeltryck. Svep sedan upp och ned. (D364) | Dubbeltrycket gör ingenting (ingen läsning startar). Svep upp/ned går till nästa/förra mening. |
| 9ar | VoiceOver: lägg två texter i bandet och svep dig igenom en rad. (D364) | Namn och längd läses i ett stopp; längden kommer inte en gång till. |
| 9as | VoiceOver: spela en text på Säg-kortet tills den är slut; lägg sedan till en inspelning. (D364) | "Spelar i AirPods" när den börjar, "Spelar inte" när den slutar, "Tillagt" efter inspelningen. |

---

**Inte på listan:** röstkommandon, Sömnläget och de långa proven. De finns i `docs/DEVICE-TEST-QUICK.md` och
`docs/DEVICE-TEST-CHECKLIST.md`.
