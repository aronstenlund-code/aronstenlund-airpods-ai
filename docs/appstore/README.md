# App Store-produktsidan (Kelly (moln), Ke90, D253, 2026-11-26; Ke80 2026-11-18)

**Klar att lägga in, men inget är uppladdat eller inskickat.** Det görs bara efter Arons ja (TILL-ARON #27).
**Engelska är primärt språk** (appen startar på engelska, D253): välj *English (U.S.)* som primärt språk i App Store
Connect och lägg till *Swedish* som lokalisering med texterna i §2b. Integritet och granskningsanteckningar:
`granskning.md`. Kontrollen av vad texten lovar: §5.

## 1. Bilder (6,9 tum, 1320 × 2868)
Rubrik ovanför en oförändrad skärmbild ur appen (Apple-stil, D160): grå bakgrund, mörk ram, ingen skugga. Skärmbilderna
är tagna i **full storlek** på iPhone 17 Pro Max med Kellys bildflöde `kelly-appstore-shots.yml` på engelska
(`en/`) och svenska (`sv/`), ljust läge, med `say.hasPlayed` så att raden om låst skärm inte syns. Rådata: grenen
`kelly/appstore-shots-ke97` (körning 45945398735, alla tio scener i en körning; Ke98: bild 1 lyfter anteckningarna, D276). Rubrikerna är satta i Inter Display (molnet); byt till SF Pro Display på en Mac om Aron vill.

| # | Scen | English | Svenska |
|---|---|---|---|
| 1 | `repSayStart` | **What do you want to hear?** Type it, record it or attach a video. | **Vad vill du höra i örat?** Skriv det, spela in eller bifoga en video. |
| 2 | `repSaySimple` | **Type or paste.** Or tap Write it for me. | **Skriv eller klistra in.** Eller tryck Skriv åt mig. |
| 3 | `repSayRecord` | **Record it yourself.** Your own voice, free. | **Spela in själv.** Din egen röst, gratis. |
| 4 | `repSayVideo` | **Attach a video.** We take out the sound. The video stays on your phone. | **Bifoga en video.** Vi tar ut ljudet. Videon stannar på din telefon. |
| 5 | `repSayBand` | **Make a playlist.** Add more and play them in order. | **Gör ett band.** Lägg till fler och spela dem i ordning. |
| 6 | `repSayOnCard` | **In your AirPods.** Once, or again and again. | **I dina AirPods.** En gång, eller om och om igen. |
| 7 | `repSayLater` | **In an hour.** It starts by itself. Keep your AirPods in. | **Om en timme.** Det börjar av sig självt. Ha dina AirPods i. |
| 8 | `repPlayAnswer` | **Study for a quiz.** Press for the answer. | **Plugga inför provet.** Tryck för svaret. |
| 9 | `repShop` | **Start free.** 1,500 credits are included every month. | **Börja gratis.** 1 500 krediter ingår varje månad. |

**Ke105 (2026-12-01), slutliga:** bilderna följer nya Säg i AirPods (D280/D281/D287) och Fables Ke104 (en fylld
knapp, stor fråga, kantade val) från main `a75bdb17`.
- **Bild 7 ("In an hour")** bara om Arons prov med låst skärm har gått igenom (D281, morgonprov D1–D4); annars stryks den.
- Skriv åt mig-bladet är inte med: Simulatorns tangentbordstips ("Speed up your typing …") ligger över det.
- Aktiveringsordet har ingen bild längre (Fler lägen pausade, D276).
Rådata: grenen `kelly/appstore-shots-ke105` (körning 46721086791).

## 2. Texter, English (primärt språk; tecken räknade med Python)
| Field | Limit | Text | Chars |
|---|---|---|---|
| Name | 30 | EarMind | 7 |
| Subtitle | 30 | Listen to your notes | 20 |
| Promotional text | 170 | What do you want to hear in your ear? Type it, record it yourself or attach a video. EarMind plays it in your earbuds. | 118 |
| Promotional text, launch week only | 170 | Launch week: 65% off everything in EarMind. Ends soon. *(kan bytas utan ny granskning; byt tillbaka när veckan slutar, D259)* | 54 |
| Keywords | 100 | `notes,study,exam,quiz,flashcards,read aloud,revision,homework,vocabulary,school,audio,learn,record` | 98 |
| Support URL | – | https://earmind.vercel.app/support (Ke94; svenska lokaliseringen: /sv/support). kontaktformulär på sidan, ingen mejladress (D305) | – |
| Marketing URL | – | https://earmind.vercel.app | – |
| Privacy Policy URL | – | https://earmind.vercel.app/integritet (**Ke78, inte publicerad**: Arons ja först) | – |
| Terms (EULA) | – | Apples standard-EULA, och länken https://earmind.vercel.app/villkor i beskrivningen (3.1.2; **inte publicerad**) | – |
| Category | – | Education (primary), Productivity (secondary) | – |
| Age rating | – | **13+** (förslag, §4) | – |

"AirPods" står inte i namnet, undertiteln eller nyckelorden (D122, Apples varumärkesregler), bara i beskrivningen.
Ke78-sidorna är på svenska; en engelsk version behövs innan den engelska sidan skickas in (förslag, Arons ja först).

**Description** (2 755 av 4 000 tecken):

> Listen to your notes in your AirPods. Type, paste or snap your notes, and EarMind reads them in your ear, again and again.
>
> WHAT DO YOU WANT TO HEAR IN YOUR EAR?
> • Type or paste it: your notes, or anything else. Or tap Write it for me or Summarize, and EarMind writes it.
> • Record it yourself: your own voice, played just as it is. Free, and the sound stays on your phone.
> • Attach a video: we take out the sound and play it in your AirPods. The video stays on your phone.
> • Tap Play. It plays now, once. Or choose In an hour, For 15 minutes or For an hour, and tap + Add more to make a playlist.
> • Want a different voice? Describe how it should sound, like "calm, like a teacher", or pick one yourself and listen first.
> • You always see that it's playing and how much time is left, and you stop whenever you like.
>
> SNAP YOUR TEXTBOOK
> • Take photos of pages, choose images, add a PDF or Word file, or paste a link.
> • Get quiz questions with a short and a long answer, or the whole text read aloud.
> • Change, delete or add your own questions and answers.
>
> START QUIZ
> • The questions are read in your earbuds. Press once for the long answer, twice for the short one and three times to pause.
> • Start quiz never uses the microphone; Say in AirPods uses it only when you tap Record.
>
> SHARE WITH YOUR CLASS
> • Share a quiz with a link or publish it for your school. Photos and documents are never shared.
>
> CREDITS
> • 1,500 credits are included every month.
> • 1 credit is 1 character of new audio. Audio that already exists and repeats are free.
> • Invite a friend and get 2,000 credits when your friend has played their first text.
> • Buy more credits or a weekly pass in the app. The weekly pass renews every week until you cancel.
>
> RECORD IT YOURSELF – COMPLETELY FREE
> • Write your own questions and answers and record them in your own voice. Then practice them in your earbuds.
> • No credits, and the sound stays on your phone.
>
> MORE MODES (BETA)
> EarMind also has modes that listen to what you say and answer in your ear, like a spoken quiz. They ask for permission and for the microphone before they start, and always show that they're listening.
> • Question you're not prepared for? Say your own words, and EarMind answers the question that was just asked.
> • Questions and answers are saved in History on your phone, where you can search and play them again.
>
> WHEN OUR SERVER CAN'T ANSWER
> On iPhones with Apple Intelligence, EarMind can answer and grade with the phone's own model instead, and tells you when it does. No credits are used for that.
>
> Works with AirPods. EarMind is not made by or affiliated with Apple. AI answers can be wrong, so check with your textbook.
>
> Terms: https://earmind.vercel.app/villkor
> Privacy: https://earmind.vercel.app/integritet

## 2b. Texter, svenska (lokalisering)
| Fält | Gräns | Text | Tecken |
|---|---|---|---|
| Namn | 30 | EarMind | 7 |
| Undertitel | 30 | Lyssna på dina anteckningar | 27 |
| Reklamtext | 170 | Vad vill du höra i örat? Skriv det, spela in själv eller bifoga en video. EarMind spelar det i dina hörlurar. | 109 |
| Reklamtext, bara lanseringsveckan | 170 | Lanseringsvecka: 65 % rabatt på allt i EarMind. Slutar snart. | 61 |
| Nyckelord | 100 | `anteckningar,plugga,prov,förhör,glosor,uppläsning,läxor,repetition,provfrågor,skola,gymnasiet,röster` | 100 |

URL:er, kategori och åldersgräns som på engelska.

**Beskrivning** (2 719 av 4 000 tecken):

> Lyssna på dina anteckningar i AirPods. Skriv, klistra in eller fota dina anteckningar, så läser EarMind upp dem i örat, om och om igen.
>
> VAD VILL DU HÖRA I ÖRAT?
> • Skriv eller klistra in: dina anteckningar, eller vad som helst. Eller tryck Skriv åt mig eller Sammanfatta, så skriver EarMind.
> • Spela in själv: din egen röst, uppspelad precis som den är. Gratis, och ljudet stannar på din telefon.
> • Bifoga en video: vi tar ut ljudet och spelar det i dina AirPods. Videon stannar på din telefon.
> • Tryck Spela. Det spelas nu, en gång. Eller välj Om en timme, I en kvart eller I en timme, och tryck + Lägg till fler för ett band.
> • Vill du ha en annan röst? Skriv hur det ska låta, till exempel "lugnt, som en lärare", eller välj själv och lyssna först.
> • Du ser hela tiden att det spelas och hur länge det är kvar, och du stoppar när du vill.
>
> FOTA BOKEN
> • Fota sidor, välj bilder, lägg till en PDF eller Word-fil eller klistra in en länk.
> • Få provfrågor med ett kort och ett långt svar, eller hela texten uppläst.
> • Ändra, ta bort eller lägg till egna frågor och svar.
>
> STARTA PROV
> • Frågorna läses upp i dina hörlurar. Tryck 1 gång för det långa svaret, 2 gånger för det korta och 3 gånger för paus.
> • Starta prov använder aldrig mikrofonen; Säg i AirPods använder den bara när du trycker Spela in.
>
> DELA MED KLASSEN
> • Dela ett prov med en länk eller publicera det för din skola. Foton och dokument delas aldrig.
>
> KREDITER
> • 1 500 krediter ingår varje månad.
> • 1 kredit är 1 tecken nytt ljud. Ljud som redan finns och upprepningar kostar inget.
> • Bjud in en kompis och få 2 000 krediter när kompisen har spelat sin första text.
> • Köp fler krediter eller ett veckokort i appen. Veckokortet förnyas varje vecka tills du säger upp det.
>
> SPELA IN SJÄLV – HELT GRATIS
> • Skriv egna frågor och svar och läs in dem med din röst. Öva sedan på dem i hörlurarna.
> • Inga krediter, och ljudet stannar på din telefon.
>
> FLER LÄGEN (BETA)
> EarMind har också lägen som lyssnar på vad du säger och svarar i örat, till exempel förhör med rösten. De frågar om lov och om mikrofonen innan de startar, och visar hela tiden att de lyssnar.
> • Fråga du inte är beredd på? Säg dina egna ord, så svarar EarMind på frågan som just ställdes.
> • Frågor och svar sparas i Historik på telefonen, där du kan söka och spela upp dem igen.
>
> NÄR VÅR SERVER INTE KAN SVARA
> På iPhone med Apple Intelligence kan EarMind svara och rätta med telefonens egen modell i stället, och säger till när den gör det. Det kostar inga krediter.
>
> Fungerar med AirPods. EarMind är inte gjord av eller kopplad till Apple. Svar från AI kan vara fel, så kontrollera mot din kursbok.
>
> Villkor: https://earmind.vercel.app/villkor
> Integritet: https://earmind.vercel.app/integritet

## 3. Måste vara sant när den skickas in
1. **Ke78 publicerad** (integritet och villkor), annars fungerar inte länkarna. Arons ja (TILL-ARON #30).
2. **Produkterna** (tre paket och veckokortet) finns i App Store Connect och skickas med bygget; annars ser granskaren
   bara "Paketen kunde inte hämtas …". (TILL-ARON #27)
3. **Byggnummer** på bilderna: se `kelly/appstore-shots-ke105`/RUN.txt (körning och commit). **Kontroll 2026-12-10 (D313):** alla nio scener (sv/en) tagna om från main e510fdf7 (körning 48434905540, grenen `kelly/appstore-shots-ke105c`): identiska med 5 dec utom bild 6, där kortet nu säger "Spelar i AirPods · Stycke 2 av 2" / "Playing in AirPods · Part 2 of 2" utan röstnamn (D313). Den raden är bytt i `sv/6.jpg` och `en/6.jpg` (samma skala och läge, 960 px bred vid x 180, y 576); butiken skilde bara i en skugga. **Kontroll 2026-12-05 (D307):** alla nio scener (sv/en) tagna om från main e21f59a4 (körning 47548369977, grenen `kelly/appstore-shots-ke105b`) efter A186, D308–D311 och L1: identiska med Ke105-bilderna utom nedräkningen på bild 6 (7:03/7:02 kvar). Bilderna i `en/` och `sv/` gäller alltså fortfarande (**verified in docs**: pixeljämförelse). Ändras en skärm före
   inskickning: kör flödet igen och `appstore.py`.
4. **Telefonens egen modell** (D258): Aron har provat den på sin iPhone; annars stryks stycket "WHEN OUR SERVER CAN'T
   ANSWER" / "NÄR VÅR SERVER INTE KAN SVARA" och punkt 9 i granskningsanteckningarna.
5. **Spela in själv** (D263): A165 är på main (2026-11-26); bygget som skickas in måste vara från main efter `afbe239c`.

## 4. Åldersgräns (förslag 13+)
**O112 L5 (2026-12-01):** butikstexten och sajten vänder sig till elever från 13 år; ingen text riktar sig till barn (kontrollerat: inga ord om barn i README, `/`, `/sv`). D280:s "så enkelt att ett barn förstår" är bara ett designmål. Rizz och åldersgränsen (O112 M4) är Deangelos och Arons beslut.
Apples frågeformulär (2025: 4+, 9+, 13+, 16+, 18+). Svar som Kelly föreslår, **Aron svarar ärligt i formuläret**:
- Mogna eller suggestiva teman: **sällsynt/milt** (Rizzläget i Fler lägen, beta: förslag på vad man kan säga när man lär känna någon; appen frågar en gång om användaren är 18 år eller äldre och startar inte läget annars, D304; serverns instruktion förbjuder press, manipulation och sexuellt innehåll, `backend/supabase/functions/answer/rizz.ts`, **verified in docs**).
- Innehåll som AI skapar: ja (svar, frågor, röstval). Användare kan publicera prov för sin skola (rapporteras och döljs).
- Inget våld, inga droger, inget spel om pengar, ingen obegränsad webb.
Det ger troligen **13+**, vilket stämmer med integritetssidan ("från 13 år"). **untested assumption**: Apples svar
avgör.

## 5. Kontroll: lovar texten mer än appen gör?
Mot `granskning.md` §1 och dagens main. [V] i koden eller beslut, [S] sett i Simulatorn, [L] provat live mot servern
(Oscar), **[O]** inte provat på telefon.
| Påstående | Status |
|---|---|
| Upprepas 10 min till 1 timme (D210) | [S] A124/A132 |
| "Skriv hur det ska låta … väljer EarMind en röst", "välj själv och lyssna först" | [S] A136/A140, [L] O81 (14 röster, AI-val med motivering) |
| Skriv i takt med pauser | [S] A136; pausernas längd **[O]** |
| "Du ser att det spelas och hur länge det är kvar" | [S] A132 |
| Länk, PDF, Word som material | [S] A116; hämtningen K81 **[O]** live |
| 1, 2, 3 tryck | [V]; **[O]** alla AirPods-modeller |
| Starta prov använder aldrig mikrofonen; Säg bara vid Spela in (S3) | [V]; **[O]** orange prick på telefon (R9) |
| Dela med länk, publicera för skolan | [S] A81/A83; att länken öppnar appen **[O]** |
| 1 500 i månaden, inbjudan 2 000 | [V] D213/D224, [L] O82. **Välkomsten (5 000) nämns inte** förrän den är på (Team ID, TILL-ARON #31, D239); läggs då till i beskrivningen och bild 8 |
| Köp och veckokort | [S] A134 med låtsasbutik; **[O]** StoreKit-filen (T48) och produkterna i App Store Connect |
| Fler lägen frågar om lov och visar att de lyssnar | [V] D21, `ListeningModel` |
| Komprimera: kortare text, samma innehåll, går att ändra före uppläsning (Ke90) | [V] D262, K120 live (O98); [S] A163 |
| Egna ord aktiverar svaret på frågan som just ställdes (Ke90) | [V] A162; att orden hörs i riktigt tal **[O]** |
| Telefonens egen modell svarar och rättar, säger till, inga krediter (Ke90) | [V] A159/A160 med låtsasmodell i CI; **[O]** på telefon, se §3 punkt 4 |
| Spela in själv, gratis, ljudet stannar på telefonen (Ke90) | [V] A164/A165 (`OwnDeckStore` på telefonen, `PhoneVoice` = `AVSpeechSynthesizer` för det som inte är inspelat); [S] A165. Inspelning på telefon **[O]** |
| Historik: söka och spela upp igen, på telefonen (Ke95) | [V] D269/D271; [S] `fable/screens-historik` (sök, ▶, "Saved only on this iPhone") |
| Anteckningar: skriv, klistra in eller fota och lyssna (Ke98, D276) | [V] Säg-kortets `+` › Fota sidor ("EarMind reads the page's text and puts it in the field"); [S] A116. Stycken, telefonens egen textigenkänning (A171) och låst skärm (A172, D209) **står inte i texten** förrän de är byggda och provade |
| **Ke100 (D280/D281), måste finnas i bygget som skickas in, annars stryks raden:** "Write it for me" / "Summarize" | Servern [V] K126 (`/exam write`, `summarize`); vyn A173 **inte på main** (2026-11-30) |
| "Attach a video: we take out the sound … the video stays on your phone" | A174 **inte byggd**; ljudet tas ut på telefonen (D280) |
| "Record it yourself: your own voice, played just as it is" (i Säg) | D281; A173/A174 **inte byggda**. Spela in själv för prov finns [V] A164/A165 |
| "In an hour" | D281: tyst ljud och nedräkning på låsskärmen; **[O] Arons prov på telefon** och risk för riktlinje 2.5.4 (granskning.md). Stryk "In an hour" om provet inte är gjort |
| "For 15 minutes / For an hour", "+ Add more" (band) | A173/A174 **inte byggda** |
| **Står inte i texten:** låst skärm (D209), "andra hörlurar", att ljudet fungerar utan nät | medvetet utelämnat |

## Göra om bilderna
```
gh workflow run kelly-appstore-shots.yml --ref main -f branch=kelly/appstore-shots-ke105 -f languages="en sv" -f screens="repSayStart repSaySimple repSayRecord repSayVideo repSayBand repSayOnCard repSayLater repPlayAnswer repShop"
python3 -I docs/appstore/_src/appstore.py <mapp med bilderna> en
python3 -I docs/appstore/_src/appstore.py <mapp med bilderna> sv
```
Utan fontargument används Inter Display (finns i molnet). Äldre bilder (Ke56–Ke80, `69-*.jpg`) finns i git-historiken.
