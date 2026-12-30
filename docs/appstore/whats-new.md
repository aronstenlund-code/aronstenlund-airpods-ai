# App Store: "Vad är nytt" (What's New) – Kelly (moln), Ke97, 2026-11-27

**Inget är inlagt i App Store Connect** (Arons ja, TILL-ARON #27). Högst fyra rader per språk, engelska först (D253).
Samma ord som appen, sajten och produktsidan (`ordlista-app.md`); inga priser eller datum, inget om låst skärm (D209).

**Untested assumption:** App Store Connect visar inte fältet "What's New in This Version" för appens allra första
version, bara för uppdateringar. Version 1.0:s text nedan kan då användas som reklamtext vid lanseringen; TestFlight har egna texter nedan. Kontrollera i App Store Connect när appen skapas.

## TestFlight (Kelly (moln), D313, 2026-12-12)
Klistras in i App Store Connect › TestFlight av Aron, efter hans ja. Bara sådant som finns i App Store-bygget efter
D319–D325 (ingen Diagnostik, ingen Spotify, inget "kommer snart"). Samma ord som appen (`tools/l10n/en.json`).
Feedback-mejl till Apple fylls i av Aron i App Store Connect och skrivs aldrig här (D305).

**Beta App Description, English**
> EarMind reads your notes aloud in your AirPods. Type, paste or snap them, record your own voice or attach a video,
> and listen once or again and again. Snap a textbook page to get quiz questions with answers.

**Beta App Description, svenska**
> EarMind läser upp dina anteckningar i dina AirPods. Skriv, klistra in eller fota dem, spela in din egen röst eller
> bifoga en video, och lyssna en gång eller om och om igen. Fota en sida i boken och få provfrågor med svar.

**What to Test, English**
> Thanks for testing EarMind! Please try:
> 1. Type or paste a text, tap Play in AirPods and listen. Under Change, try Once, For 15 minutes and Until I stop.
> 2. Tap Snap and photograph your notes. Check the text before you play it.
> 3. Under More ways: record it yourself, and attach a short video. Both are free, and the sound stays on your phone.
> 4. Tap Add another text and play your playlist in order.
> 5. Change, When?, In an hour: start it, lock the screen and keep your AirPods in.
> 6. New quiz: take photos of a textbook page, tap Create questions, then press your AirPods for the answer.
> Purchases in TestFlight are test purchases and cost nothing. Tell us what was hard to understand in
> Settings › Feedback and suggestions.

**What to Test, svenska**
> Tack för att du testar EarMind! Prova gärna:
> 1. Skriv eller klistra in en text, tryck Spela i AirPods och lyssna. Prova En gång, I en kvart och Tills jag stoppar under Ändra.
> 2. Tryck Fota och fota dina anteckningar. Kolla texten innan du spelar den.
> 3. Under Fler sätt: spela in själv, och bifoga en kort video. Båda är gratis, och ljudet stannar på din telefon.
> 4. Tryck Lägg till en text till och spela ditt band i ordning.
> 5. Ändra, När?, Om en timme: starta, lås skärmen och ha dina AirPods i.
> 6. Nytt prov: fota en sida i boken, tryck Skapa frågor och tryck sedan på dina AirPods för svaret.
> Köp i TestFlight är testköp och kostar inget. Berätta vad som var svårt att förstå i
> Inställningar › Feedback och förslag.

Punkt 5 stryks om "Om en timme" tas bort ur bygget (D281). Krediterna nämns inte med siffror: välkomsten (D322)
kräver Team ID och är inte sedd på en installation än.

## Version 1.0 (första)
**Kontroll 2026-12-12 (D313):** raderna stämmer med App Store-bygget efter D319–D325 (inget om Spotify, Diagnostik
eller "kommer snart"); lämnas som de är. Om App Store Connect visar fältet för första versionen används de där.

**English**
> Listen to your notes in your AirPods: type, paste or snap them.
> Snap your textbook for quiz questions with answers. Press for the answer.
> Record it yourself – completely free. The sound stays on your phone.
> 1,500 free credits every month.

**Svenska**
> Lyssna på dina anteckningar i AirPods: skriv, klistra in eller fota dem.
> Fota boken och få provfrågor med svar. Tryck för svaret.
> Spela in själv – helt gratis. Ljudet stannar på din telefon.
> 1 500 krediter gratis varje månad.

## Nästa version (1.1) – utkast
Raderna gäller bara det som faktiskt kommer med i bygget. Välj högst fyra. Stryk det som inte är med.
| Om det här kommer med | English | Svenska |
|---|---|---|
| Anteckningar i stycken (A171, Ke98) | Your notes in parts: press twice for the next one, three times for the previous. | Dina anteckningar i stycken: tryck två gånger för nästa, tre för förra. |
| Fota anteckningar, textigenkänning på telefonen (A171) | Snap your notes: the text is read on your phone, and the photo isn't saved. | Fota anteckningar: texten läses på telefonen, och bilden sparas inte. |
| Uppläsning alltid med telefonens röst, gratis (D271, Arons val) | New: always read with your phone's own voice, for free. | Nytt: läs alltid upp med telefonens egen röst, gratis. |
| Låst skärm provad på telefon (D209, TILL-ARON #29) | Keep listening with the screen locked. | Lyssna vidare med låst skärm. |
| Fler röster på engelska i katalogen | More English voices to choose from. | Fler engelska röster att välja bland. |
| Rättelser efter granskningen och testerna | Fixes and small improvements based on your feedback. | Rättelser och små förbättringar efter era synpunkter. |

**Förslag om inget av ovanstående kommer med:**
> Fixes and small improvements based on your feedback.
> Settings are shorter and easier to find your way in.

> Rättelser och små förbättringar efter era synpunkter.
> Kortare och tydligare inställningar.

(Raden om inställningarna gäller bara om D275 inte redan är med i version 1.0.)
