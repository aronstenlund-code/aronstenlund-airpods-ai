# Kelly (moln) – docs/appstore mot D305, D306, D319 och D322 (2026-12-12)

## Vad som gjordes
Deangelo (D313, effort låg): gå igenom `docs/appstore` (beskrivning, nyckelord, skärmbildstexter, granskningsanteckning, sv och en).

Sökt i `README.md`, `granskning.md`, `connect-lista.md`, `whats-new.md`, `preview-plan.md` och `_src/appstore.py` (bildtexterna) efter namn, bolaget, mejladresser, Spotify, "kommer snart"/"coming soon", Diagnostik, demokonto, lösenord och "Lumen". *Verifierat i dokumenten (grep och läsning).*

| Regel | Resultat |
|---|---|
| D305 inget namn, ingen supportmejl | Inget i texterna som användare eller Apple ser. Copyright "2026 EarMind"; Support URL är sidan med kontaktformulär; Contact i App Store Connect = kontoägarens uppgifter, bara för Apple, aldrig i repot. Namnet förekommer bara i interna anteckningar ("Arons ja", "Arons prov"). |
| D306 ingen Rothman | Inga träffar. |
| D319 Spotify, "kommer snart", Diagnostik | Beskrivning, nyckelord, bildtexter, What's New och granskningsanteckningen nämner inte Spotify eller "kommer snart". "Diagnostik" står bara som Apples integritetskategori (ingen kraschrapportering), och SpotifyiOS bara i den interna raden om Privacy manifest (paketet är fortfarande länkat). |
| D322 6 500 krediter utan inloggning | Punkt 4 sade redan 6 500 och "No sign-in is needed". **Rättat:** punktens första mening sade bara "1,500 free credits per month" → nu också "and a new installation also gets 5,000 welcome credits once", så punkten inte säger emot sig själv. |

## Rättat
- `granskning.md` §3 punkt 4: välkomstkrediterna i första meningen (se ovan).
- `connect-lista.md`: Sign-in required pekar på punkt 4 och 5 och säger "inget demokonto, inget lösenord (D322)"; Notes är punkt 1–13 (inte 1–11); raden Krediter för granskaren säger D322 och att 6 500 ska kontrolleras på en ny installation före inskickning.

## Kvar / risker
- Punkt 4 stämmer bara om `APPLE_TEAM_ID` är satt så att App Attest ger välkomsten (TILL-ARON #31). *Untested assumption* tills någon ser 6 500 på en ny installation.
- Produktsidans beskrivning nämner fortfarande inte välkomstkrediterna (README §5: läggs till när de är på).
- Ke78 (integritet/villkor) och formuläret på /support väntar som förut (Aron, Kevins live).
