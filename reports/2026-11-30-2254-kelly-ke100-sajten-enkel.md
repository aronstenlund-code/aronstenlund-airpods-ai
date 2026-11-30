# Ke100: sajten och App Store-texten lika enkla som D280/D281 (Kelly (moln))

## Sajten (live)
- **Nytt avsnitt `#say` på `/` och `/sv`,** direkt efter första skärmen:
  - frågan **"What do you want to hear in your ear?"** / **"Vad vill du höra i örat?"**, med Arons mening ordagrant under;
  - **tre kort** med samma ord som i appens underlag (Ke99):
    1. **Type or paste**: "Your notes, or anything else. Or tap Write it for me or Summarize, and EarMind writes it."
    2. **Record it yourself**: "Your own voice, played just as it is. Free, and the sound stays on your phone." (D281)
    3. **Attach a video**: "We take out the sound and play it in your AirPods. The video stays on your phone."
  - raden under: "Then tap **Play**. It plays now, once." (D281: Nu och En gång är förval), sedan In an hour, For 15 minutes, For an hour och + Add more.
  - På svenska står samma sak.
- **"How it works" heter nu "Or study for a quiz"** / "Eller plugga inför ett prov", med provets två steg kvar (Fota boken, Starta prov). Raden under rubriken är nu "Type it, record it yourself or attach a video. EarMind plays it in your AirPods."
- **Live** (kelly-site-check 46521404459, 21:53 UTC): `/` svarar 200 med 44 220 byte och `/sv` 200 med 91 032 byte, samma som lokalt. `/beta`, `/support`, `/sv/support`, `/start` och `/sv/start` svarar 200. Ingen sida rullar i sidled vid 393 px. Lokalt är mörkt läge och 1280 px sedda på bild. **Verifierat i Actions.**
- Ett klassnamn krockade: `.ask` användes redan, och avsnittet byggdes först i smala kolumner. Det heter nu `.saysec`, och felet upptäcktes lokalt före publicering.

## App Store (`docs/appstore/README.md`, `granskning.md`)
- **Beskrivningens första avsnitt:** "WHAT DO YOU WANT TO HEAR IN YOUR EAR?" / "VAD VILL DU HÖRA I ÖRAT?", med de tre valen, Spela, och In an hour, 15 minuter, en timme och band. Reklamtexten har också frågan och de tre valen.
- **I kontrolltabellen** står vad som måste finnas i bygget före inskickning, annars stryks raden:
  - Write it for me och Summarize: servern K126 är klar, vyn A173 är inte på main;
  - video: A174 är inte byggd;
  - inspelning i Säg, 15 minuter, en timme och band: A173/A174;
  - In an hour: Arons prov på telefon, och riktlinje 2.5.4.
- **Granskningspunkt 11** motiverar In an hour med tyst ljud och synlig nedräkning (D281), med en risk-not.

**Untested assumption:** sajten beskriver appen som kommer, och flera av valen är inte byggda än. Sajten säger på annat ställe att appen inte är ute. 0 ElevenLabs. Ingen appkod är ändrad.
