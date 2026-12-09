# Kelly (moln) – D313: appens texter i Säg, Nytt prov och Inställningar (2026-12-09)

## Vad som gjordes
Deangelo 17:10 (D313): läs texterna i Säg i AirPods, Nytt prov och Inställningar som en ny användare, sv/en, största text på en SE. Inga nya funktioner, bara tydligare ord och ordning.

- Bilder från main `aa2d3329` med `fable-screens.yml` (körning 48347987384), iPhone SE (3:e gen.), textstorlek `accessibility-extra-extra-extra-large`, sv och en, ljust och mörkt, 14 vyer: repSayStart, repSaySimple, repSayWriteForMe, repSayRecord, repSayBand, repSayWaiting, repSayOnCard, repAISheet, repAISettings, repNewFits, repNewNoRoom, repShop, settings, settingsAdvanced. Grenen `kelly/d313-se-storsta-text`.
- Inställningarnas avancerade del syns inte på bilderna vid största text (bara toppen av sidan), så de texterna lästes i `SettingsView.swift` och `Localizable.xcstrings` (sv/en).
- Fynden skrevs som en rad var till Angela Fable (hennes vyer) och Angela Schrute (Inställningarnas kärna).

## Fynd – Angela Fable (`prompts/queue/angela-fable.md`)
1. Skriv åt mig, engelska: rubriken klipps, "What should it be abo…" → "What's it about?". *Verifierat i dokument (simulatorbild).*
2. Säg, medan ljudet görs: Spela nu grå med bara snurrhjul → "Gör ljudet …" / "Creating audio …". *Simulatorbild.*
3. Kortet medan det spelar: "Spelar i AirPods · Astrid · Stycke 2 av 2" bryts på tre rader; röstnamnet stryks i kortet. *Simulatorbild.*
4. Nytt prov: sv platshållare saknar "(valfritt)" som en har. *Simulatorbild + xcstrings.*
5. Nytt prov: "2,0k / 1,5k / 3,3k krediter" → hela tal som i Krediter-bladet. *Simulatorbild.*
6. Avancerat: rubriken "Starta prov" över Tempo → "Tempo i proven"; fotnoten "läser i 0,70" → vanliga ord. *Källtext.*
7. Påminnelser: "pluggat" och "övat" för samma sak → "övat". *Källtext.*

Bra som de är: Säg start, Enkel, Spela in, Bandet, AI-bladet, AI-kortet, Butiken, Krediter-bladet.

## Fynd – Angela Schrute (`prompts/queue/angela.md`, efter A187)
1. Interna anteckningar syns: "Finjusteras på enhet." / "Tuned on device.", "Justeras på telefonen." → stryk. *Källtext.*
2. Rubriken "Frågor" över Låg/Medel/Hög → "Hur lätt EarMind svarar". *Källtext.*
3. Produktnamnen Scribe och Silero → ElevenLabs respektive inget namn. *Källtext.*
4. Engelska fotnoten under Förhör och förklaringar saknar tipset om röstkommandon som svenskan har. *Källtext.*
5. Språkväljaren överst växer inte med största text → lista/meny vid tillgänglighetsstorlekar. *Simulatorbild.*

## Testresultat
Inget testat på enhet; allt är läsning av simulatorbilder och källtexter. Ingen ElevenLabs-användning.

## Kvar
- Formuläret på /support (Ke109) väntar på Kevins K136-rad (adress och fältnamn; enligt Deangelos rapport 17:15 behöver `feedback.type` få `contact`). När raden kommer: `site/contact-form.json`, bygg /support, publicera, kontrollera 200 och 393 px.
- Granska Fables och Schrutes bilder när rättningarna ligger på main.
- Ke78 väntar på Arons ja och TILL-ARON #40.

## Nästa session
Läs `prompts/queue/kevin.md` för K136-raden och slå på formuläret; granska bilderna som kommer.
