# Ke97 och Ke98: sajten och App Store mot appen i dag, Vad är nytt, anteckningar i AirPods (Kelly (moln))

## Ke98 del 1: designunderlag (D276), först
`docs/design/anteckningar.md` för Angela Fable (A171) och Angela Schrute (A172). En enda väg i Säg-kortet:
1. `+` › **Fota anteckningar** öppnar bladet **Kolla texten**. Texten läses på telefonen, osäkra ord är prickat understrukna, och raden säger "Läst på telefonen. Bilden sparas inte.".
2. Texten visas som **Stycken · 6** i en lista under kortet: tryck spelar därifrån, svep ger Komprimera eller Ta bort, och håll inne ger Upprepa stycket.
3. Raden före Spela säger vad som händer: "6 stycken · ett varv ca 4 min · Kostar …", "Ljudet finns redan · gratis" eller "Läses med telefonens röst · gratis".
4. Spelkortet visar "Stycke 2 av 6".

AirPods-trycken: 1 tryck paus, 2 tryck nästa stycke, 3 tryck förra.
Now Playing: titeln är styckets rubrik, artisten "EarMind · Stycke 2 av 6", tiden är styckets egen, och knapparna ⏮ ⏯ ⏭ går per stycke.
Fortsätt där man slutade finns både under Senaste och efter en omstart. Alla ord finns på svenska och engelska; "stycke" heter **part** på engelska.
Raderna i köerna: `angela-fable.md` och `angela.md`, plus ett meddelande till Fable.

## Ke98 del 2: anteckningarna först, på sajten och i App Store
- **Sajten `/`:**
  - titeln och delningstexten: "Listen to your notes in your AirPods";
  - rubriken "Listen to your notes." och raden "Type, paste or snap your notes. EarMind reads them in your AirPods, again and again.";
  - första steget heter "Listen to your notes".
- **Sajten `/sv`:** samma sak på svenska ("Lyssna på dina anteckningar."). Hjälpsidans "What is EarMind?" säger detsamma.
- **App Store (`docs/appstore/README.md`):**
  - undertitel "Listen to your notes" / "Lyssna på dina anteckningar";
  - ny reklamtext och nya nyckelord (notes / anteckningar);
  - beskrivningen börjar med anteckningarna, och första avsnittet heter "LISTEN TO YOUR NOTES (SAY IN AIRPODS)";
  - bild 1 heter "Listen to your notes." / "Lyssna på dina anteckningar.". `appstore.py` krymper nu rubriker som inte får plats.
- **Lovar inte mer än appen gör:**
  - "snap your notes" stämmer redan i dag: Säg-kortet har `+` › Fota sidor (**verifierat i koden**);
  - stycken, telefonens egen textigenkänning (A171) och låst skärm (A172, D209) **står inte** i texterna förrän de är byggda och provade på telefon. Det står också i kontrolltabellen i README §5.

## Ke97: sajten och docs/appstore mot appen i dag (D269–D275, A168, A169)
- **`/support`:**
  - "Settings › Ask about EarMind" för snabba frågor (D275);
  - aktiveringsorden finns också under "Settings › Activation words" (D275);
  - en ny fråga om att fortsätta ett prov: "Continue" på Start och "Practice those … again" efter End (A168);
  - en ny fråga om Historik: på telefonen, högst två år, sök och spela upp igen (D269/D271).
  
  Knappnamnen är kontrollerade mot String Catalog.
- **App Store-bilderna** är tagna om från dagens main (körning 45945398735, `a21eacbe`), och guidens bilder på `/start` likaså.
- **`granskning.md`:** D274 är inlagt (minnet sparar inga kontaktuppgifter). Svaren om App Privacy ändras inte.
- **`docs/appstore/whats-new.md`:**
  - version 1.0 och ett utkast för 1.1 (raderna gäller bara det som kommer med), engelska först, högst fyra rader per språk;
  - **untested assumption:** fältet visas inte för en allra första version. Då används texten i TestFlight och som reklamtext.

## Test
- **Lokalt (Chromium):** alla sju sidor svarar 200, och ingen har vågrät rullning vid 393 px (ljust och mörkt läge) eller vid 1280 px.
- **Live:** se tillägget nedan.

Inget är uppladdat. 0 ElevenLabs. Ingen appkod är ändrad.

**Live** (kelly-site-check 46167723897, 16:55 UTC):
- `/` svarar 200 med 42 498 byte och har rubriken "Listen to your notes.";
- `/sv` svarar 200 med 89 521 byte;
- `/support` (13 928 byte), `/sv/support`, `/start`, `/sv/start` och `/beta` svarar 200;
- 0 platshållare, och ingen sida rullar i sidled vid 393 px.

Alla storlekar är samma som lokalt. **Verifierat i Actions.**
