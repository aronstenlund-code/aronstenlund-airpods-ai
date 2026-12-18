# Integritet

Senast ändrad den 5 december 2026. [In English](#in-english)

## Kort
- Du behöver inget konto med namn eller e-post. Appen skapar ett anonymt konto på din telefon.
- Det du skriver eller fotar skickas till oss och till våra AI-leverantörer för att göra ljud, frågor och svar.
- Foton och dokument sparas inte. Texter, frågor, svar och ljud sparas på ditt konto så att du kan spela dem igen.
- Mikrofonen används bara när du spelar in din egen röst och i lägena som lyssnar. Uppläsning av text och Starta prov använder den aldrig.
- Din egen inspelning, ljudet från en video och det du fotar med Fota anteckningar stannar på telefonen.
- Lägena som lyssnar (Fler lägen, beta) frågar först, visar hela tiden att de lyssnar, och vi sparar inget ljud.
- Vi säljer inga uppgifter och har ingen reklam och ingen spårning.

## Vem som ansvarar
Personuppgiftsansvarig för EarMind är [[ANSVARIG]]. Frågor om dina uppgifter skickar du via kontaktformuläret på [earmind.vercel.app/support](https://earmind.vercel.app/sv/support), eller i appen under **Inställningar › Feedback och förslag**.

## Ditt konto
När du öppnar appen första gången skapas ett anonymt konto hos vår databasleverantör Supabase. Kontot har ett id men inget namn, ingen e-post och inget telefonnummer. Id:t knyter dina prov, texter, ljud och krediter till din telefon.

## Det du skriver, fotar och lägger till
- **Säg i AirPods och Läs upp texten:** texten du skriver eller klistrar in skickas till vår server. Ljudet görs av ElevenLabs. Texten och ljudet sparas på ditt konto och på telefonen. Ljudet för en text görs en gång: har någon annan redan exakt samma text med samma röst används samma ljudfil. Filen är kopplad till texten, inte till ditt konto, och raderas inte efter en viss tid.
- **Skriv åt mig, Sammanfatta och Komprimera:** ämnet eller texten skickas till vår server och till Anthropic (Claude), som skriver eller kortar texten. Först kontrolleras texten efter tecken på att någon mår mycket dåligt; då får du en stödtext med telefonnummer i stället. Kan servern inte svara gör telefonens egen modell (Apple) det, och då lämnar texten inte telefonen.
- **Fråga om EarMind (hjälpen):** frågan skickas till vår server och till Anthropic (Claude), som svarar utifrån appens hjälptext. Frågan sparas inte hos oss.
- **Mina svar (i Provläget):** det du spelar in skrivs ut av telefonens egen taligenkänning, och ljudet lämnar aldrig telefonen. Bara texten skickas till Anthropic (Claude), som hjälper dig att skriva eller rätta svaret. Texten sparas inte hos oss; dina sparade svar finns på telefonen.
- **Dela till EarMind ("Spela i EarMind" i delningsbladet):** text, pdf och bilder läses på telefonen. En länk eller ett Word-dokument läses av vår server när du lägger det i fältet. Det som står i fältet skickas till oss först när du trycker Spela i AirPods. Foton och dokument sparas inte.
- **Fota anteckningar och "eller fota en sida":** texten läses på telefonen med Apples textigenkänning. Bilden skickas inte och sparas inte.
- **Spela in och Spela in själv:** din inspelning sparas bara på telefonen och skickas aldrig till oss.
- **Bifoga en video:** ljudet tas ut på telefonen. Videon skickas aldrig och sparas inte; ljudet sparas på telefonen.
- **Telefonens röst:** kan ElevenLabs inte läsa upp läser telefonens egen röst, på telefonen.
- **Siri:** säger du till exempel "Hej Siri, nästa klipp i EarMind" hanteras det av Apple. EarMind använder inte mikrofonen för det.
- **Frågor och svar (Nytt prov):** foton, dokument, länkar och text skickas till vår server och till Anthropic (Claude), som läser materialet och skriver frågor och svar. Fotona och dokumenten används en gång. De raderas direkt när frågorna är gjorda, också om det misslyckas, och det som ändå blir kvar tas bort inom en timme.
- **Hur ska det låta?:** texten du skriver där skickas till Anthropic, som lägger till tecken för hur rösten ska låta. Själva texten ändras inte.
- **Publicera och dela:** ett prov du delar eller publicerar kan ses av andra. Foton och dokument följer aldrig med. Ditt användarnamn visas bara om du själv slår på det.

## Analys av frågor och svar, rapporter och delad historik
- **Frågor och svar i proven** skickas inte till utvecklaren för analys. Har du slagit på Dela historik (nedan) skickas också nya och ändrade frågor och svar ur proven, utan koppling till ditt konto, och de raderas inom 14 dagar.
- **Lägena som lyssnar:** har du gett samtycke sparas frågor och svar i högst 14 dagar för att göra svaren bättre, utan koppling till ditt konto. Tal från andra sparas aldrig.
- **Rapporter:** trycker du "Fel svar?", säger "rapportera" eller skickar något under Feedback och förslag, får vi frågan, svaret och din kommentar, kopplat till ditt konto, tills ärendet är klart och högst 90 dagar.
- **Delad historik:** om du själv slår på den delar du dina frågor och appens svar, kopplat till ditt konto, i högst 12 månader. Slår du av den tas den bort.

Inget av detta delas med någon annan.

## Lägena som lyssnar (Fler lägen, beta)
- Innan ett läge som lyssnar startar första gången visar appen vad som händer och frågar om lov. Först därefter frågar iPhone om mikrofonen.
- Så länge appen lyssnar syns en rad överst på varje skärm, med en knapp för att stoppa.
- Ljudet strömmas till ElevenLabs för att bli text. EarMind sparar inte ljudet. ElevenLabs kan behålla det enligt sina egna villkor; vi ber om att det inte loggas, men det gäller bara vissa av deras avtal.
- Texten skickas till Anthropic för att få ett svar. Frågan, svaret och en kort sammanfattning sparas i historiken på telefonen i högst två år (se också Analys ovan).
- Det du ber appen komma ihåg sparas på telefonen.
- Sömnläget sparar sina ljudklipp bara på telefonen.

## Kalender, påminnelser och kontakter
I lägena som lyssnar kan du be appen lägga in händelser och påminnelser, berätta vad som finns i kalendern eller ringa en kontakt. Appen frågar om lov först.
- **Kalendern:** när du frågar vad som finns skickas de händelser du frågar om (titel, tid och plats, högst 20) till vår server och till Anthropic, för att svaret ska kunna skrivas. Händelserna sparas inte hos oss. Svaret du får kan nämna dem, och det svaret räknas som ett svar i ett läge som lyssnar (se Analys ovan).
- **Kontakter:** numret stannar på telefonen. Passar flera kontakter namnet du säger skickas deras namn (högst fyra) till vår server, så att appen kan fråga vem du menar.
- **Påminnelser:** appen lägger bara till dem och läser inget.

## Köp
Betalningen sköts av Apple. Vi får uppgifter om köpet (vilken produkt och när) för att ge dig krediter eller veckokortet, men aldrig ditt kort eller ditt namn.

## Loggar
Servern sparar för varje anrop vilken funktion som användes, hur lång tid det tog och vad det kostade, men ingen text. På webbsidan räknas demons frågor per anonym inloggning och per nätverk med en förvrängd (hashad) IP-adress.

## Webbsidan
Om du skriver upp dig på väntelistan på earmind.vercel.app sparar vi din e-post, när du gav samtycke och vilken länk du kom från, bara för att berätta när appen finns.

## Leverantörer
- Supabase (databas och server), med databasen i Stockholm och funktionerna i Frankfurt.
- Anthropic (Claude), USA.
- ElevenLabs (röst och taligenkänning), USA.
- Apple (köp), Vercel (webbsidan).
Överföring till USA sker med EU:s standardavtalsklausuler eller ett annat skydd som dataskyddsförordningen godtar, enligt leverantörernas avtal.

## Hur länge
Texter, prov och ljud finns kvar tills du tar bort dem eller ber oss radera ditt konto. Loggar utan text (funktion, tid och kostnad) sparas tills kontot raderas. Frågor och svar för analys raderas inom 14 dagar, rapporter inom 90 dagar och delad historik inom 12 månader. Väntelistans e-post sparas tills appen finns eller du ber oss ta bort den.

## Dina rättigheter
Du kan be om att få se, rätta eller radera dina uppgifter, och du kan klaga hos Integritetsskyddsmyndigheten (IMY). Du raderar kontot och allt som hör till det, på telefonen och hos oss, i appen: **Inställningar › Konto › Radera konto**. Det går inte att ångra. Veckokortet avslutas inte av det; säg upp det i Inställningar › ditt namn › Prenumerationer. Vill du se eller rätta något, skriv till oss via kontaktformuläret på [earmind.vercel.app/support](https://earmind.vercel.app/sv/support), eller i appen under **Inställningar › Feedback och förslag**.

## Barn
EarMind är gjord för elever från 13 år.

## Ändringar
Ändras något viktigt säger vi det i appen.

---

## In English
Last updated 5 December 2026.

- **Account:** the app creates an anonymous account on your phone, with no name, email or phone number.
- **What you type, snap or add** is sent to our server and to our AI providers to make audio (ElevenLabs) and questions and answers (Anthropic, Claude). Photos and documents are used once and deleted right after; anything left over is removed within an hour. Texts, questions, answers and audio are stored on your account so you can play them again.
- **Analysis:** quiz questions and answers are not sent for analysis unless you turn on Share history (then new and edited ones are kept up to 14 days, not linked to your account). In listening modes, with your consent, questions and answers are kept up to 14 days, not linked to your account. Reports you send are kept up to 90 days, shared history (only if you turn it on) up to 12 months. Photos, documents and Say texts are never sent for analysis.
- **The microphone** is only used when you record your own voice and in the listening modes. Reading text aloud and Start quiz never use it.
- **Stays on your phone:** your own recordings, the sound taken from a video (the video is never uploaded), and notes you snap with Snap your notes (read on the phone with Apple's text recognition).
- **Write it for me, Summarize and Compress:** the topic or text goes to our server and to Anthropic (Claude). It is first checked for signs that someone is in crisis; then you get a support message with helplines instead. If the server can't, the phone's own model (Apple) does it and nothing leaves the phone.
- **Ask about EarMind (help) and My answers (Quiz mode):** your question goes to our server and to Anthropic (Claude). What you record in My answers is written out by the phone's own speech recognition and the audio never leaves the phone; only the text goes to Claude. Nothing of this is stored by us, and your saved answers stay on your phone.
- **Share to EarMind ("Play in EarMind" in the share sheet):** text, PDFs and pictures are read on your phone. A link or a Word document is read by our server when you put it in the field. What is in the field is sent to us only when you tap Play in AirPods. Photos and documents aren't saved.
- **Siri:** "Hey Siri, next clip in EarMind" is handled by Apple; EarMind does not use the microphone for it.
- **Calendar and contacts (listening modes only):** when you ask what is in your calendar, the events you ask about (up to 20) are sent to our server to write the answer; if several contacts match a name, up to four names are sent so the app can ask which one. Phone numbers are never sent.
- **Listening modes (More modes, beta)** ask for permission first and always show a bar while listening. Audio is streamed to ElevenLabs for speech recognition and is not stored by EarMind; ElevenLabs may keep it under its own terms.
- **Purchases** are handled by Apple. We receive the purchase details needed to give you credits or the weekly pass, never your card or name.
- **No ads, no tracking, no selling of data.**
- **Providers:** Supabase (Stockholm, Frankfurt), Anthropic (USA), ElevenLabs (USA), Apple, Vercel. Transfers to the USA use the EU Standard Contractual Clauses or another safeguard the GDPR accepts, under the providers' agreements.
- **Audio** for a text is made once and reused when someone has exactly the same text and voice; the file is linked to the text, not your account, and is not deleted after a set time.
- **Delete your account** and everything on our server in the app: Settings › Account › Delete account. It cannot be undone, and it does not cancel the weekly pass.
- **Your rights:** ask to see, correct or delete your data through the contact form at [earmind.vercel.app/support](https://earmind.vercel.app/support), or in the app under **Settings › Feedback and suggestions**. You can complain to the Swedish Authority for Privacy Protection (IMY).
- **Controller:** [[ANSVARIG]].
