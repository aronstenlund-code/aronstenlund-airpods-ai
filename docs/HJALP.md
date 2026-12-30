# Hjälp: så fungerar EarMind

Den här texten är kunskapen bakom **Fråga om EarMind** (`/help`, K57, D166). Hjälp-AI:n svarar bara utifrån den här texten och `Shared/capabilities.json`. **Uppdatera texten när en funktion ändras.** Servern läser en kopia i `backend/supabase/functions/_shared/hjalp.ts`, och ett test stoppar driftsättningen när de två skiljer sig.

Skriv med du-form och korta meningar. Använd knapparnas namn exakt som i appen. Lova bara det som finns. Appen finns på engelska och svenska; knappens engelska namn står inom parentes, till exempel **Nytt prov** (New quiz). Svarar hjälpen på engelska använder den de engelska namnen.

## Vad EarMind är
EarMind läser upp det du vill höra i dina AirPods: dina anteckningar, en text EarMind skriver åt dig, din egen inspelning eller ljudet från en video (**Säg i AirPods**, Say in AirPods). EarMind hjälper dig också att plugga inför prov. Du fotar eller lägger till ditt material. EarMind gör provfrågor med svar och läser upp dem i örat. Du styr med tryck på AirPods, utan att röra telefonen och utan mikrofon. Det är huvudläget. Med **Spela in själv** (Record it yourself) gör du egna frågor med din egen röst, helt gratis. Övriga lägen finns under **Fler lägen** (More modes) och är i beta.

## Säg i AirPods
Överst på startsidan finns ett fält: **Skriv eller klistra in dina anteckningar** (Type or paste your notes). Skriv det du vill höra, till exempel anteckningar, glosor eller formler, och tryck **Spela i AirPods** (Play in AirPods).

**Knapparna i fältet:**
- **Klistra in** (Paste): lägger in text du har kopierat.
- **Fota** (Snap): fota en sida. Texten läses på telefonen, och bilden sparas inte. Sedan öppnas **Kolla texten** (Check the text), se nedan.
- **Skriv åt mig** (Write it for me): skriv vad det ska handla om, till exempel ”fotosyntesen för åk 8”, och tryck **Skriv** (Write). EarMind skriver en kort text som du kan ändra.
- **Sammanfatta** (Summarize): visas i stället för Skriv åt mig när texten är lång. Det viktigaste står kvar, och du kan ändra texten. **Ångra** (Undo) ger tillbaka din text.

**När du har fotat** öppnas **Kolla texten** (Check the text) med texten från sidan. Prickade rader var svåra att läsa. Läs dem, tryck i texten och rätta det som blev fel. Samma ruta öppnas efter **Välj bilder** (Choose photos).
- Tryck **Spela i AirPods** (Play in AirPods) när texten stämmer, så läses den upp direkt.
- **Ändra texten först** (Edit the text first): lägger texten i fältet på startsidan utan att spela.
- **Fota en sida till** (Snap another page): lägger till nästa sida efter texten.
- Hittades ingen text? Fota rakt ovanifrån i bra ljus med **Fota igen** (Try again).

**Fler sätt** (More ways), under det tomma fältet, öppnar en meny:
- **Lägg till fil** (Add file): PDF, Word eller text.
- **Klistra in länk** (Paste link): texten på en webbsida.
- **Välj bilder** (Choose photos): text ur bilder i bildbiblioteket.
- **Spela in** (Record): säg det du vill höra. Din egen röst spelas upp precis som den är. Det är gratis, och ljudet stannar på din telefon.
- **Bifoga en video** (Attach a video): EarMind tar ut ljudet på telefonen och spelar det i dina AirPods. Videon lämnar inte telefonen, och det är gratis.

**Ändra** (Change), på raden vid Spela i AirPods, öppnar **Uppspelning** (Playback):
- **När?** (When?): **Nu** (Now), **Om en timme** (In an hour) eller **Välj tid…** (Pick a time…), ett klockslag i dag eller i morgon.
- **Hur länge?** (How long?): **En gång** (Once), **I en kvart** (For 15 minutes), **I en timme** (For an hour), **Tills jag stoppar** (Until I stop) eller **Välj längd…** (Pick a length…). Nu och En gång är förvalda.
- **Röst** (Voice): se Ljud och röst.
- **Hastighet** (Speed): här finns också **Skriv i takt** (Type along), som läser lite långsammare med en paus efter varje fras, så att du hinner skriva. Orden i din text ändras aldrig.
- **Mer** (More): **Hur ska det låta?** (How should it sound?) och **Delar** (Parts).

- **Delar:** har texten tomma rader eller rubriker delas den i delar. Tryck på en del för att spela därifrån. Håll fingret på en del för **Upprepa varje del** (Repeat each part), **Komprimera delen** (Compress this part) eller **Ta bort delen** (Delete this part).
- **Flera texter efter varandra:** med **Lägg till en text till** (Add another text) blir texten första klippet i ett band, och under **Lägg till mer** (Add more) lägger du till fler klipp: text, inspelning eller video. De blir **Ditt band** (Your playlist) och spelas efter varandra. I en kvart, I en timme och Tills jag stoppar spelar hela bandet om.
- **Om en timme och Välj tid…:** är det högst en timme kvar ska EarMind börja själv, också med låst skärm. Ha dina AirPods i. Tar du ur dem väntar EarMind på dem i stället för att spela i högtalaren. Ett samtal pausar väntan. Är det längre kvar får du en påminnelse när tiden kommer; tryck på den, så börjar det. Då måste aviseringar vara på för EarMind. Med **Avbryt** (Cancel) i appen slutar väntan.
- **Tryck på AirPods medan det spelar:** 1 tryck = paus och spela, 2 tryck = nästa mening, 3 tryck = förra meningen.
- **Siri:** säg ”Hej Siri, nästa klipp i EarMind” (Next clip in EarMind), ”Spela klippet igen i EarMind” (Play the clip again in EarMind), ”Stoppa EarMind” (Stop EarMind) eller ”Spela mitt band i EarMind” (Play my playlist in EarMind). Samma saker finns i appen Genvägar. EarMind använder inte mikrofonen för det; det är Siri som lyssnar. Spelas inget säger Siri ”Inget spelas i EarMind just nu.” Skulle bandet kosta krediter ber Siri dig öppna EarMind och spela därifrån.
- **Senaste** (Recent): texter du har spelat ligger kvar, så att du kan spela dem igen. Stoppade du mitt i fortsätter du där du slutade.
- **Kostnad:** text som läses upp kostar lika många krediter som den har tecken som behöver nytt ljud. Appen visar det innan. Upprepningar är gratis, och egna inspelningar och videoljud kostar inget.

## Nytt prov
1. Tryck **Nytt prov** (New quiz) på startsidan.
2. Lägg till material:
   - **Fota sidor** (Take photos): flera i följd.
   - **Fler sätt** (More ways) öppnar en meny med resten:
     - **Välj bilder** (Choose photos): ur bildbiblioteket.
     - **Skriv text** (Type text): eller klistra in.
     - **Lägg till dokument** (Add document): PDF, Word eller text.
     - **Klistra in länk** (Paste link): texten på en webbsida.
     - **Gör med ChatGPT** (Create with ChatGPT): ChatGPT gör frågorna av dina filer, och du klistrar in svaret i EarMind. Appen visar stegen.
   - Första gången du startar appen har menyn bara bilder, text och dokument.
3. Välj **Antal frågor** (Number of questions) och gärna **Vilken årskurs?** (Which year?). Du kan också ge provet ett namn.
4. Tryck **Skapa frågor** (Create questions). EarMind läser materialet, tar reda på ämne och årskurs, gör frågor och skriver svar. Du kan lämna appen under tiden.
5. Under **Stämmer det här?** (Is this right?) ser du ämne, årskurs och vad provet handlar om. Är något fel skriver du det i rutan, till exempel ”Det är åk 8”, och trycker **Gör om med rättelsen** (Redo with the correction). Stämmer det trycker du **Ser rätt ut** (Looks right).

- **Hur många bilder:** upp till 40 bilder i ett prov.
- **Bra foton:** fota rakt ovanifrån i bra ljus. Går texten inte att läsa säger EarMind det. Fota då igen, eller klistra in texten.
- **Ditt material sparas inte:** foton, dokument och text skickas en gång för att göra frågorna, och sedan raderas de.
- **Varför det blev färre frågor:** räcker krediterna inte till ett vanligt prov föreslår appen från början så många frågor som de räcker till, och säger det under **Antal frågor** (Number of questions). Har du fler krediter kan du välja fler. EarMind gör inte heller fler frågor än materialet räcker till. Är texten kort blir det färre frågor än du valde, och appen säger hur många det blev, till exempel ”Materialet räckte till 12 frågor”.
- **Frågorna:** de är korta och tydliga när man bara hör dem. De flesta frågar varför och hur, inte bara vad något heter.
- **Räcker krediterna inte:** appen säger hur många frågor de räcker till innan något görs. Minsta provet, tre frågor, görs då med kortare svar så att det ryms.

## Frågor och svar
- **Två svar per fråga:** varje fråga får ett kort svar och ett långt svar. Det korta svaret är första meningen i det långa och är ett fullgott svar i sig. Det långa svaret förklarar mer, med begrepp, samband och exempel.
- **Ändra en fråga eller ett svar:** öppna provet och tryck på frågan.
- **Ta bort en fråga:** svep frågan åt vänster i listan och tryck **Radera**. Det går också under **Ändra ordning**, med den röda knappen framför frågan. Inne i en fråga finns ingen knapp för att ta bort den.
- **Ändra ordning:** tryck på menyn med tre punkter uppe till höger i provet, välj **Ändra ordning** (Change order), dra frågorna och tryck **Klar** (Done).
- **Menyn med tre punkter** i provet har bland annat **Ändra ordning**, **Publicera prov** och **Ta bort provet**. Där finns inget val för att ändra ämne eller årskurs.
- **Fel ämne eller årskurs:** det rättar du under **Stämmer det här?** innan du trycker **Ser rätt ut**. Skriv rättelsen i rutan, till exempel ”Det är åk 9”, och tryck **Gör om med rättelsen**.
- **Ny fråga:** tryck **Lägg till fråga** (Add question) sist i listan. **Låt EarMind skriva svaret** (Let EarMind write the answer) skriver svar till den nya frågan.
- **Ljudet efter en ändring:** när du sparar en ändring görs nytt ljud bara för den frågan.
- **Svarens längd:** du ändrar den under Inställningar › Avancerat. Båda svaren görs alltid.

## Ljud och röst
- **Ljudet görs automatiskt** när frågorna är klara, i den ordning de spelas. Du ser förloppet som ”Ljud: 12 av 30 klara”. Den första frågan går att spela efter några sekunder.
- **Rösten:** tryck **Välj röst** (Choose voice) innan ljudet görs. Det finns en lista med röster, svenska och engelska, och varje röst har en spelknapp. Provlyssna så mycket du vill, det kostar inget. En ny röst blir nytt ljud. När ljudet är gjort går rösten inte att byta för den texten eller det provet, eftersom ljudet görs med den. Vill du ha en annan röst gör du ett nytt prov.
- **Telefonens röst:** kan rösten inte läsa upp just nu läser telefonens egen röst i stället, och appen säger ”Telefonens röst läser just nu.” Inga krediter dras för det.
- **Tempo:** du ändrar det under Inställningar, från 0,50 till 1,5. Det kostar inget och ändrar inte ljudfilerna. Långsammare än 0,70 spelas rösten i 0,70 med längre pauser mellan meningarna, så att den inte låter konstig.
- **Utan mikrofon:** repetitionsläget använder aldrig mikrofonen.

## Starta prov och styr med AirPods
Tryck **Starta prov** (Start quiz). EarMind läser en fråga, väntar en stund så att du kan tänka efter, och går sedan till nästa. Väntetiden är cirka 6 sekunder, och kortare i långa prov. När listan är slut börjar den om i samma ordning.

**Trycken** (ordagrant): ”Medan frågan spelas: 1 tryck = det långa A-svaret. 2 tryck = det korta A-svaret, en till två meningar. 3 tryck = paus. Tryck igen för att fortsätta.”
- **Långa och korta svaret:** det långa A-svaret får du med 1 tryck. Det korta A-svaret, en till två meningar, får du med 2 tryck. Trycken fungerar både medan frågan spelas och under betänketiden efter den. Svaren läses bara upp när du trycker, aldrig av sig själva. Trycker du inte går EarMind vidare till nästa fråga.

- **Under paus:** vilket tryck som helst fortsätter från början av meningen där du slutade. Du behöver inte telefonen.
- **Avsluta:** provet tar slut först när du trycker **Avsluta** (End) på telefonen. Annars börjar listan om.
- **Låsskärmen:** knapparna på låsskärmen gör samma sak som trycken.
- **Kontrollskärmen Styr med dina AirPods:** där provar du trycken innan du börjar. Den visar vilka tryck som kommer fram.
- **AirPods med dubbeltryck per lur:** gäller äldre AirPods. Ställ in vänster lur på Nästa spår (kort svar) och höger på Spela/pausa (långt svar och paus), under Inställningar › Bluetooth › ⓘ vid dina AirPods.
- **Om ett tryck inte kommer fram:** kolla att båda AirPods sitter i öronen och är anslutna. Knapparna på låsskärmen fungerar alltid.
- **Avbrott:** ett samtal eller Siri pausar provet. Provet fortsätter inte av sig självt när samtalet är slut, utan när du trycker igen.
- **Spelar en annan app musik, till exempel Spotify:** då går trycken till den appen i stället för till EarMind. Starta EarMind igen från låsskärmen eller appen, så går trycken till EarMind igen.

## VoiceOver
Med VoiceOver når du det trycken gör också på skärmen, utan att trycka på AirPods:
- **När ett prov spelas:** ställ dig på frågan. Svep uppåt eller nedåt med ett finger tills du hör **Långt svar** (Long answer), **Kort svar** (Short answer) eller **Paus** (Pause). Tryck sedan två gånger på skärmen. Under paus heter den sista **Fortsätt** (Continue).
- **När en text spelas:** ställ dig på texten och gör likadant. Där finns **Nästa mening** (Next sentence) och **Förra meningen** (Previous sentence).
- **På ett prov som är en text:** ställ dig på texten i provet. Där finns en åtgärd för varje del, till exempel **Börja vid del 2** (Start at part 2), som startar uppläsningen där.
- **Hör du inga åtgärder när du sveper?** Kolla att rotorn står på Åtgärder: vrid med två fingrar på skärmen tills du hör det.

## Widgetar på hemskärmen
- **Fortsätt öva** (Keep practicing) är en widget som visar det du höll på med sist, med provets namn och vilken fråga du var på. Tryck på den för att öppna provet i EarMind.
- **Var det en text i Säg i AirPods:** då står det **Säg i AirPods** (Say in AirPods), och ett tryck öppnar startsidan, där du kan spela texten igen. Själva texten visas aldrig i widgeten.
- **Nästa prov** (Next quiz) är en widget för **Fler lägen** (More modes). Den visar hur många dagar det är kvar till ditt närmaste prov, din svit (dagar i rad som du har övat) och, i den större storleken, hur redo du är. Provet lägger du till under **Fler lägen** med **Lägg till prov** (Add quiz). **Förhör mig** (Quiz me) på widgeten öppnar EarMind och startar ett förhör där du svarar högt. Då används mikrofonen.
- **Så lägger du till en widget:** håll fingret på en tom plats på hemskärmen, tryck **Redigera** (Edit) uppe i hörnet och sedan **Lägg till widget** (Add Widget). Sök efter EarMind, välj storlek och tryck **Lägg till widget** igen.
- Båda finns i två storlekar, liten och mellan. Att ha dem på hemskärmen drar inga krediter.
- **Kontrollcenter och låsskärmen:** för **Fler lägen** finns också knapparna **Starta EarMind** (Start EarMind), som öppnar appen och börjar lyssna, och **EarMind lyssnar** (EarMind listening), som pausar och fortsätter. Medan EarMind lyssnar syns det på låsskärmen, med knappar för **Pausa** (Pause) och **Avsluta** (End).

## Krediter
- **1 kredit = 1 tecken nytt ljud.** Det som kostar är ljud som görs nytt: frågor och svar i ett prov, och texten i Säg i AirPods.
- **Varje månad:** du får 1 500 krediter i månaden. De förnyas den 1:a. Appen visar hur många du har kvar.
- **Gratis:** upprepningar, ljud som redan finns, prov som andra har delat eller publicerat, Komprimera, att provlyssna röster och **Spela in själv**.
- **När krediterna inte räcker:** appen säger vad det kostar och hur många du har, och inget dras. Tryck **Fyll på** (Top up) för kreditpaket eller **Veckokort** (Weekly pass). Priserna står där. Du betalar med ditt Apple-konto.
- **Lanseringsrabatt:** under lanseringsveckan är det 65 % rabatt på allt. Det syns i appen så länge veckan pågår.
- **Välkomstkrediter:** är du ny får du 5 000 krediter att börja med, en gång per telefon. Du behöver inte skapa något konto. De kommer när appen har kontrollerat telefonen, så det kan dröja en stund. I appen står de som ”välkomstkrediter”.
- **Bjud in** (Invite): du får 2 000 krediter när en kompis har spelat sin första text eller sitt första prov. Kompisen måste vara ny i EarMind och ha en egen telefon. Du kan få det för högst 10 kompisar i månaden. Knappen finns där du fyller på krediter.
- **Vad ett prov kostar:** ett prov med 12 frågor kostar ungefär 6 000 krediter. Kostnaden beror på hur långa svaren blir.

## Vändkort
- **Vändkort** (Flashcards) ligger överst i ett prov, ovanför frågorna. Du övar på provets frågor på skärmen, utan ljud. Det kostar inga krediter.
- Tryck på kortet för att se svaret. Tryck sedan **Kan** (I know it) eller **Inte än** (Not yet). Korten du inte kan än går att öva igen.
- Har provet inga frågor finns inga vändkort.

## Påminnelser
- Under Inställningar › **Påminnelser** (Reminders) slår du på **Påminn mig att plugga** (Remind me to study) och väljer tid.
- Du får högst en påminnelse om dagen, och bara de dagar du inte har övat.
- Kommer ingen påminnelse? Kolla att aviseringar är på för EarMind i telefonens inställningar.

## Dela ett prov
- Tryck på **Dela** (Share), symbolen med pilen uppåt, uppe till höger i provet och skicka länken med till exempel Meddelanden.
- Dela går först när allt ljud är klart, så att din vän inte behöver göra samma ljud igen. Innan dess står det ”Delas när ljudet är klart”.
- Din vän får en egen kopia med samma frågor, svar och ljud. Det räknas inte mot din väns frågor.
- Ändrar din vän något i sin kopia påverkas inte ditt prov.
- Foton och dokument delas aldrig, bara frågor, svar och ljud.

## Publicera prov
- Med **Publicera prov** (Publish quiz) kan alla som söker på din skola plugga på ditt prov.
- Du väljer skola, ämne och provdatum. Skolan väljer du ur en lista, och ljudet måste vara klart.
- Ditt användarnamn visas bara om du slår på **Visa ett användarnamn** (Show a username). Skriv inte ditt riktiga namn.
- Du hittar andras prov under **Prov från din skola** (Quizzes from your school). Prov från din egen skola visas först. Tryck **Lägg till i mina prov** (Add to my quizzes) för att få en egen kopia.
- Är något fel med ett publicerat prov trycker du **Rapportera** (Report) längst ner i provet. Efter tre rapporter döljs provet tills det har granskats.
- Du kan när som helst ta bort din publicering. De som redan har lagt till provet behåller sin kopia.

## Spela in själv – helt gratis
- **Spela in själv** (Record it yourself): skriv dina egna frågor och svar, spela in din egen röst när du läser dem, och öva sedan på dem i AirPods som på ett prov.
- **Helt gratis** (Completely free): det kostar inga krediter. Ljudet stannar på din telefon och skickas aldrig till oss.
- Det du inte har spelat in läser telefonens röst.
- Din samling ligger bland proven på startsidan, till exempel ”Egen inspelning · 5 frågor”.
- När krediterna är slut eller AI:n inte kan svara föreslår appen Spela in själv.

## När servern inte kan
- **Uppläsningen:** kan rösten inte läsa upp läser telefonens egen röst, och appen säger ”Telefonens röst läser just nu.”
- **Skriv åt mig och Sammanfatta:** kan servern inte skriva gör telefonens egen modell det, och appen säger ”Skrivet med telefonens egen modell. Ändra om du vill.” eller ”Sammanfattat med telefonens egen modell. Ändra om du vill.” Det kostar inga krediter, och texten lämnar inte telefonen. Går det inte alls står det ”Det gick inte att skriva just nu. Försök igen om en stund, eller skriv själv.”
- **Komprimera:** kortar servern inte texten gör telefonens modell det, och appen säger ”Kortad av telefonens modell”.
- **Rättning i Fler lägen:** när servern inte kan rätta ditt svar rättar telefonens modell det, och omdömet börjar med ”Telefonens modell:”.
- **Svar i lyssnandet:** kan servern inte svara svarar telefonens egen modell där den finns.
- **Nytt prov:** när servern inte kan göra frågor står det ”Kan inte skapa prov just nu”. Försök igen om en stund, eller använd Spela in själv.

## Låst skärm
- **Starta prov:** knapparna på låsskärmen gör samma sak som trycken på AirPods.
- **Säg i AirPods:** ska spela vidare med låst skärm, och Om en timme och Välj tid… ska börja med låst skärm (se Säg i AirPods). Låsskärmen visar vad som spelas.
- **Spelas inget när skärmen är låst?** Lås upp telefonen, öppna EarMind och tryck spela igen.

## Fler lägen (beta)
De här lägena lyssnar med mikrofonen och är i beta:
- **Standardläge:** frågor och svar med rösten.
- **Provläge (förhör med rösten):** EarMind förhör dig, och du svarar högt.
- **Intervju:** öva på en anställningsintervju.
- **Socialt och Rizz:** förslag på vad du kan säga.
- **Sömn:** sömnprat, snarkning och ljud under natten.

**Aktiveringsordet:** i lyssnandet står ”Fråga du inte är beredd på? Säg [ … ] så aktiveras vår AI.” (Question you're not prepared for? Say [ … ] so our AI activates.) Skriv ett eller flera egna ord i fältet. När EarMind hör orden svarar den med ett A-svar på frågan som just ställdes.

I Standardläget kan EarMind också sätta en timer eller ett larm, lägga in i kalendern eller påminnelser, göra anteckningar, ringa, öppna musik, översätta och söka på webben. Vissa saker kräver att du tillåter dem i appen först. Att styra Spotify kommer snart.

## Det här finns inte i EarMind
- Flervalsfrågor, svårighetsgrad, att hoppa över en fråga eller gå tillbaka till förra frågan.
- Export till andra appar eller som PDF, inloggning med Google och EarMind för Android. (Din egen röst finns med Spela in själv.)
Frågar du om något som inte står här svarar hjälpen ”Det vet jag inte” och hänvisar till Inställningar › Om EarMind.

## Integritet
- Ditt material (foton, dokument, text) sparas inte efter att frågorna är gjorda.
- Repetitionsläget använder aldrig mikrofonen.
- Dina prov, med frågor, svar och ljud, sparas hos EarMind tills du tar bort dem. Texter du har spelat sparas också, med ljudet, så att du kan spela dem igen.
- **Inget konto att skapa:** du behöver varken logga in eller lämna namn eller e-post. EarMind håller reda på dina prov och krediter åt dig. Vill du ta bort allt finns **Radera konto** (Delete account) i Inställningar.

## Om något inte fungerar
- **Felmeddelande:** de flesta fel säger vad du kan göra, till exempel ”Fotografera rakt ovanifrån i bra ljus”.
- **Ingen internetanslutning:** kolla att telefonen har nät.
- **Annat:** skriv till oss under Inställningar › Om EarMind.
