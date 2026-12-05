# Upplysning om tredjeparts-AI och ny mikrofontext (Kelly (moln), efter Oscars O112 H4 och M1, 2026-12-01)

**Beslutat i D299 (2026-12-02).** Bara ord: om upplysningen ska finnas och var. Vyn byggs av Angela Fable (Säg) eller Angela
Schrute. Orden följer Apples 5.1.2(i), "disclose … including with third-party AI, and obtain explicit permission"
(Oscars rapport; inte verifierat av mig i Apples text).

## 1. Upplysningen (H4): ett blad en gång, före första gången något skickas till molnet
Det gäller första tryck på Spela för en text, Skriv åt mig, Sammanfatta, Nytt prov och Hur ska det låta?, och efter D308 (2026-12-05) också hjälpchatten (Fråga om EarMind) och Mina svar. Bladet visas
inte för Spela in, video eller telefonens egen modell, eftersom inget lämnar telefonen då.

| Del | Svenska | English |
|---|---|---|
| Rubrik | Så görs ljudet och texten | How the sound and text are made |
| Text (D308) | Det du skriver läses upp av **ElevenLabs**, som också skriver ut det du säger i Mina svar. Skriv åt mig, Sammanfatta, provfrågor, Mina svar och frågor till hjälpen görs av **Claude från Anthropic**. De får texten, eller bilden du fotar, bara för att göra det. | What you type is read aloud by **ElevenLabs**, which also writes down what you say in My answers. Write it for me, Summarize, quiz questions, My answers and questions to the help are made by **Claude from Anthropic**. They get the text, or the photo you take, only to do this. |
| Rad 2 | Foton och dokument sparas inte. Det du vill spela igen sparas på ditt konto. | Photos and documents aren't saved. What you want to play again is saved on your account. |
| Rad 3 (D308) | Det du spelar in i Spela in, videor och telefonens egen modell stannar på telefonen. | What you record in Record, videos and the phone's own model stay on your phone. |
| Knapp, fylld | Jag förstår, fortsätt | I understand, continue |
| Knapp, text | Inte nu | Not now |
| Länk | Läs mer om integritet | Read more about privacy |
| Efter "Inte nu" (i bladet och under reglaget) | Du kan spela in själv och bifoga video utan det här. | You can still record yourself and attach videos without this. |
| Säg-kortet efter "Inte nu" | Läses med telefonens röst – gratis (befintlig rad) | Read with the phone's voice – free |
| Reglaget i Inställningar (A184) | Låt ElevenLabs och Claude göra ljud och text | Let ElevenLabs and Claude make sound and text |

Valet sparas. Samma text står i **Inställningar › Integritet och samtycke**, där det går att ta tillbaka.
Länken går till `/integritet` (Ke78), som först måste vara publicerad (Arons ja).

## 2. Mikrofontexten (M1): `NSMicrophoneUsageDescription`
I dag står det att EarMind bara lyssnar i lyssnarlägena. Men Spela in i Säg och Spela in själv använder också mikrofonen.

| | Svenska | English |
|---|---|---|
| Ny text | EarMind använder mikrofonen när du spelar in din egen röst och när du startar ett läge som lyssnar. Inspelningar stannar på telefonen. I ett läge som lyssnar skickas ljudet till en taligenkänningstjänst och blir text, och EarMind sparar inte ljudet. Sömnläget sparar klippen bara på din telefon. | EarMind uses the microphone when you record your own voice and when you start a listening mode. Recordings stay on your phone. In a listening mode the audio is sent to a speech recognition service to become text, and EarMind does not save the audio. Sleep mode keeps its clips only on your phone. |

`NSSpeechRecognitionUsageDescription` står kvar. Oscars L1 gäller också den: "Mina svar" i den engelska texten blir "My answers".

## 3. Not till Deangelo (D299)
D299 säger att bladet ska säga "att det inte sparas hos oss". Det stämmer bara för foton och dokument. Texter och ljud
i Säg i AirPods sparas på kontot så att man kan spela dem igen (integritetssidan, Ke78). Rad 2 säger därför exakt det.

## 4. Raden när en tid ligger mer än en timme bort (D298, Ke107)
Visas under När? när det valda klockslaget ligger mer än 60 minuter bort, i stället för "Det börjar … Ha dina AirPods i.":

| | Svenska | English |
|---|---|---|
| I dag | Du får en påminnelse 15:30. Tryck på den, så börjar det i dina AirPods. | You'll get a reminder at 3:30 PM. Tap it to start in your AirPods. |
| I morgon | Du får en påminnelse i morgon 07:00. Tryck på den, så börjar det i dina AirPods. | You'll get a reminder tomorrow at 7:00 AM. Tap it to start in your AirPods. |
| Väntekortet | Påminnelse 07:00 · Påminnelse i morgon 07:00 · Avbryt (A184) | Reminder at 7:00 AM · Reminder tomorrow at 7:00 AM · Cancel |
| Aviseringar av | Slå på aviseringar för EarMind, annars kommer ingen påminnelse. · Inställningar | Turn on notifications for EarMind, or no reminder will come. · Settings |

Knappen säger som förut "Spela i morgon 07:00". Låsskärmen visar ingen nedräkning för en sådan tid, eftersom inget
spelas förrän man trycker på påminnelsen. Själva påminnelsen har kvar sina ord: "Dags att lyssna", "Tryck här, så börjar
det i dina AirPods."
