# A178 – Arons fynd: efter Ta bort går det inte att spela in en ny

Angela Fable (moln, Fable 5.2), 2026-12-01 10:53. Uppdrag: Deangelo 09:47 (A178, före A177). Aron provade main-bygget
46533098328 på sin telefon och skrev: *"trycker på what you want to hear in your ear, spela in. Jag spelar in, det
fungerar bra. Men sen när jag vill ta bort dem och göra en annan, så kan jag bara ta bort dem. Jag kan inte skapa en
annan. Trycker jag New quiz så kommer det bara Create questions eller Read aloud, men inte ett val som gör att jag
bara kan spela in som innan. Och sen är det lite flummigt, man ser inte så tydligt och designen kan bli bättre."*

## Kort

1. **Orsaken är inte bevisad.** Jag har inte kunnat återskapa något fel i logiken: kärnan klarar spela in → ta bort
   → spela in igen (nytt test, låtsasinspelare), och enligt koden kommer de tre valen tillbaka när bandet är tomt.
   Det i den provade versionen som passar Arons ord är **vyns uppläggning, inte ett krascht steg**: så länge det
   fanns klipp ersatte bandet de tre valen, och enda vägen till ett klipp till var den lilla textraden
   "+ Lägg till fler" / "+ Add more", som först fällde ut tre små knappar. I klippets meny (långt tryck) stod
   Spela in igen, Flytta och Ta bort. Jag tror att Aron stod på bandet med sina klipp och inte såg vägen till ett
   nytt – **otestat antagande**. Två andra möjligheter har jag inte kunnat utesluta härifrån: att raden i listan
   på Start inte växte tillbaka när bandet försvann (vyn, min), och att den andra inspelningen inte startar på en
   riktig telefon efter en uppspelning (ljudet, Angela Schrutes). Toby är ombedd att köra just det flödet i E2E
   (T67), och frågan till Aron står sist.
2. **Rättat så att det inte kan hända, vilken orsaken än är:** med klipp på bandet står de tre valen **alltid**
   kvar på bandet som tre knappar under "Lägg till fler" (Skriv · Spela in · Video) – inget att fälla ut. Varje
   klipp har en synlig **"…"-meny** med samma val som långt tryck (Spela in igen, Flytta upp/ned, Ta bort). När
   sista klippet tas bort står de tre stora valen där direkt.
3. **Nytt prov har valet "Spela in själv"** (D263): raden med "Helt gratis" under Frågor / Läs upp texten. Den
   stänger Nytt prov och öppnar en ny egen samling, som raden på Start.
4. **Tydligare Säg-kort:** inga genomskinliga ytor eller genomskinlig text på det mörka kortet längre – fasta
   färger med kant; frågorna (När?, Hur länge?) i tydlig text; hjälpknapparna, Lägg till fler, Avbryt och Mer är
   fingerhöga (44 pt); huvudknappen är högre; de tre valen har symbolen i en fylld ruta så att de ser ut som tre
   stora knappar. Kellys Ke104 var inte skriven när detta byggdes; det hon vill ändra tar jag efteråt.

**Inget är provat på telefon.** Bilderna är från Simulatorn.

## Vad som är byggt

- `Lumen/Core/Repetition/SayStart.swift`: `SayStart.front(clips:waits:)` → `Front { band, bigChoices, addRow }`
  (vad som står under frågan när inget val är öppet), `SayStartText.short(_:)` (Skriv, Spela in, Video).
- `Lumen/Features/Repetition/SayBandViews.swift`: bandets rad "Lägg till fler" med tre knappar som alltid syns
  (`say.band.add.write/.record/.video`; utfällningen och `addsMore` är borta); klippets "…"-meny
  (`say.band.clip.more`); Avbryt på väntekortet som fast kapsel.
- `Lumen/Features/Repetition/SayStartViews.swift`: `SayCapsuleStyle` (fast upphöjd kapsel med kant, 44 pt),
  svarsknapparna i `SaySegments` med fast yta och kant (48 pt), valkorten med symbolen i en fylld ruta.
- `Lumen/Features/Repetition/SayViews.swift`: färgerna `SayText.raised`, `.edge`, `.dim` i stället för
  genomskinlighet; hjälparna (Skriv åt mig, Sammanfatta, Klistra in, Ångra, eller fota en sida) och Lägg till fler
  som fasta kapslar; Mer och Egna kommandon 44 pt; **det Mer fäller ut står precis ovanför Mer-knappen**, under
  Spela (förut ovanför När?, så att Spela knuffades ned – på iPhone SE ur bild).
- `Lumen/Features/Repetition/NewDrillView.swift`: raden Spela in själv (`newDrill.ownDecks`).
- Skillen apple-design är använd för punkt 4 (materialregeln: aldrig en ljus genomskinlig yta på en annan;
  tydlig hierarki med en huvudknapp; träffytor; text i full styrka).

## Test

- **4 nya enhetstester** (`LumenTests/A178RecordAgainTests.swift`, låtsasinspelare): spela in → en till → ta bort
  den första (bandet står kvar med vägen till ett nytt) → ta bort den sista (de tre stora valen direkt, Spela in
  öppnas) → spela in igen (klippet kommer, ingen felrad); Spela in igen ersätter inspelningen; bandet står medan det
  har klipp eller väntar; knapparnas ord sv/en. **De passerar – de återskapar alltså inte något fel i kärnan eller
  i regeln för vad som visas**, bara det önskade beteendet.
- **iOS build 46613232792 på min gren grön i sin helhet (enhetsbygge utan varningar, alla enhetstester, App Store-arkivet)** (commit 786f22b9; verifierat i CI, Simulator). 0 ElevenLabs, inga modellanrop.
- Tobys E2E av flödet på den version Aron provade (T67, `SayEasyFlowTests.testRecordDeleteRecordAgain`) är inlagd
  och väntar på maskin; svaret kommer i min kö.

## Bilder

I `reports/2026-12-01-a178-bilder/` (Simulator; sv/en, ljust/mörkt):

- **Före:** `a178-fore-17pro.jpg` (bandet med "+ Lägg till fler" som textrad), `a178-fore-se.jpg`,
  `a178-fore-storsta-text.jpg` (Fable screens 46610453355: meningen under frågan fyller skärmen och de tre valen
  syns inte; klippets symbol går in i namnet).
- **Efter, iPhone 17 Pro** (Fable screens 46613321850, commit 786f22b9; alla 40 på grenen
  `fable/screens-a178-after`): `a178-efter-17pro-valen-skriv-band-mer.jpg` (valen med fyllda symbolrutor;
  skrivkortet med fasta kapslar och kantade svar; bandet med "…" på varje klipp och Lägg till fler: Skriv · Spela in
  · Video; Mer utfällt under Spela) och `a178-efter-17pro-engelska-vantan-nytt-prov.jpg` (bandet på engelska i
  mörkt, väntekortet, **Nytt prov med raden Spela in själv**, valen på engelska).
- **Sett i bilderna:** inget klipps på iPhone 17 Pro. **Inte fotat efter än:** iPhone SE och största texten
  (körs härnäst, en i taget), och bandet med en inspelning (scenen har två texter).

## Kända brister och risker

- **Orsaken till Arons fynd är inte bevisad** (se Kort 1). Rättningen tar bort det jag tror var hindret, men om
  felet var ljudet på telefonen (andra inspelningen) finns det kvar.
- Inget provat på telefon: träffytor, kontrast i dagsljus, "…"-menyn.
- Tobys E2E mot `say.band.add` som knapp som fäller ut går sönder (den är nu en rubrik med tre knappar).

## Farhågor

Inga nya.

## Fråga till Aron (via Deangelo)

När du hade spelat in och ville göra en till: **stod inspelningarna kvar i den mörka rutan ("Your playlist") när
du letade efter ett sätt att göra en ny, eller hade du tagit bort alla?** Och om du tog bort alla: kom de tre
valen (Type or paste · Record · Attach a video) tillbaka, och hände något när du tryckte Record? Stod det någon
röd eller fet rad under den röda knappen? Svaret avgör om felet var att vägen inte syntes (rättat här) eller att
inspelningen inte startade andra gången (ljudet, Angela Schrute).

## Kvar / nästa session

- Bilderna efter på SE och i största text, och Kellys Ke104.
- Tobys svar på T67-flödet.
- A177 (Välj tid…, Tills jag stoppar) när A176 ligger på main.

## Tillägg 2026-12-01 19:57 – Tobys E2E av flödet (T67)

Toby körde exakt flödet på versionen **före** A178 (körning 46615524660, Simulator, låtsasinspelare): spela in →
bandet med ett klipp → långt tryck → Ta bort → frågan och de tre valen stod där, inget band, ingen felrad → Spela in
igen → klippet kom. **Logiken och vyn höll alltså i simulatorn redan före A178.** Kvar som förklaring till Arons
fynd: (1) vägen till ett klipp till syntes inte medan bandet hade klipp (rättat i A178), eller (2) den andra
inspelningen startar inte på en riktig telefon efter en uppspelning (ljudet; går bara att se på telefon – Angela
Schrutes del om det är så). Deangelo har ställt frågan till Aron.

