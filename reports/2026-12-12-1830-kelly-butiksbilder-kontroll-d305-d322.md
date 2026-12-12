# Kelly (moln) – butiksbilderna mot D305, D306, D319 och D322 (2026-12-12)

## Vad som gjordes
Deangelo (D313, effort låg): titta på själva skärmbilderna till App Store, sv och en, alla storlekar.

**Storlekar:** setet är 6,9 tum (1320 × 2868), nio bilder per språk i `docs/appstore/sv/` och `en/`. Appen är bara för iPhone (`TARGETED_DEVICE_FAMILY: "1"` i `project.yml`), så inga iPad-bilder behövs; Apple skalar 6,9-tumssetet till mindre iPhones. *Verifierat i projektfilen.*

Alla 18 bilder lästa (rubrik, undertext och skärmbilden i ramen).

| Kontroll | Resultat |
|---|---|
| Diagnostik | Syns inte. Ingen bild visar Inställningar. |
| Spotify, "Kommer snart" | Syns inte. Ingen bild visar Fler lägen eller "Vad kan EarMind?". |
| Namn, Rothman, mejl (D305/D306) | Inga. Bild 9 säger "Säg upp i Inställningar › ditt namn › Prenumerationer" / "Settings › your name › Subscriptions" – det är Apples väg till prenumerationer, inget namn. |
| Krediter (D222/D322) | Stämmer med appen: "1 500 krediter ingår varje månad", saldot 1 236 och pillret "1,2k krediter kvar" (D222, avrundat nedåt), paketen 100/500/2 000 för 10/39/110 kr, veckokortet 79 kr, Bjud in 2 000, "Ett prov ≈ 6 000 krediter", "Kostar 120 krediter". Välkomstkrediterna syns inte, som i beskrivningen; granskarens 6 500 står i granskningsanteckningen. |

*Verifierat i bilderna (simulatorbilder från main e510fdf7, bild 6 rättad 10 dec).*

## Bilder som måste tas om
**Inga.** Därför ingen rad till Angela Fable eller Toby.

## Att veta
- Bild 7 ("Om en timme" / "In an hour") gäller fortfarande bara om Arons prov med låst skärm har gått igenom (D281); annars stryks den (README §1).
- Den engelska bild 9 visar priser i kr. Det är rätt för Sverige; säljs appen i andra länder visar App Store sina egna priser, men bilden visar då kronor. Ingen regel bryts; tas upp om appen ska säljas utanför Sverige.
