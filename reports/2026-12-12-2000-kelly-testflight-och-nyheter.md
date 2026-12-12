# Kelly (moln) – TestFlight-texter och "Nyheter" för 1.0 (2026-12-12)

## Vad som gjordes
Deangelo (D313, texter, effort låg): finns färdiga texter för TestFlight (Vad ska testas, sv/en) och App Store (Nyheter i 1.0), och stämmer de med appen på main efter D319–D325?

- **Nyheter i 1.0** fanns (`docs/appstore/whats-new.md`, Ke97). Kontrollerade mot App Store-bygget: anteckningar (skriv, klistra in, fota), provfrågor från boken, Spela in själv, 1 500 krediter i månaden – allt finns, inget om Spotify, Diagnostik eller "kommer snart". **Lämnade som de är.** *Untested assumption* (som förut): App Store Connect visar inte fältet för en apps första version; då kan raderna bli reklamtext.
- **TestFlight saknades** (filen sade bara att 1.0-raderna kunde användas, men de är reklam, inte vad testare ska prova). **Skrivet nytt** i samma fil: *Beta App Description* och *What to Test*, sv och en, sex korta punkter med appens egna ord (`tools/l10n/en.json`): Spela nu med En gång/I en kvart/Tills jag stoppar, fota en sida och kolla texten, Spela in själv och bifoga video, bandet, Om en timme med låst skärm, Nytt prov med svaret i AirPods, testköp kostar inget, synpunkter i Inställningar › Feedback och förslag.
- Inga kreditsiffror i TestFlight-texten (välkomsten enligt D322 är inte sedd på en installation än). Inget feedback-mejl i repot (D305); Aron fyller i det i App Store Connect.

## Kvar
- Punkt 5 (Om en timme) stryks om funktionen tas bort ur bygget (D281).
- Allt klistras in av Aron efter hans ja (TILL-ARON #27).
