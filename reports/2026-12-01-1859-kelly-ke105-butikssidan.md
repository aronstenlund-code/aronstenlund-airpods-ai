# Ke105: butikssidan – texter, bilder, support och listan till App Store Connect (Kelly (moln))

## Gjort
- **Skärmbilderna efter nya Säg i AirPods** (9 per språk, `docs/appstore/en/` och `sv/`): frågan, Skriv eller klistra in, Spela in själv, Bifoga en video, bandet, uppspelningen, "Om en timme", provet och krediterna.
  De är ett **utkast** från main `3a619eb8`, före Fables Ke104-ändringar, och tas om när de är byggda. Bild 7 ("Om en timme") gäller bara om Arons prov på telefon går igenom.
- **App Store-texterna** (sv/en) har frågan och de tre valen sedan Ke100. Kontrolltabellen säger vad som ska strykas om det inte finns i bygget.
- **Åldersgränsen:** förslaget 13+ står kvar (README §4). Aron svarar i formuläret.
- **Supportsidan `/support`:** svaret om Säg i AirPods beskriver nu den nya skärmen (frågan, tre val, Spela nu, Om en timme, band).
  **Platsen för mejladressen:** när `site/support-email.txt` har en rad visas "Email us" / "Mejla oss" med en länk på båda sidorna; utan rad visas ingenting. Den är provad lokalt med en testadress, som sedan togs bort. **Ingen adress är påhittad.** TILL-ARON #38 är uppdaterad.
- **`docs/appstore/connect-lista.md`:** varje fält i App Store Connect med värdet, var texten finns och vad som väntar på Aron. Det gäller kontaktuppgifter till granskaren, copyright-namnet, innehållsrättigheterna, integritetssidan (Ke78), support-mejlet och provet på telefon.
- **Fel i appen till Fable:** "Ditt band · 2 klipp" står på svenska i den engelska appen.

## Inte gjort, med avsikt
- Ke78 (integritet och villkor) är inte publicerad, eftersom Aron inte har sagt ja.
- `/support` är inte publicerad med den nya texten än. Den kommer med i nästa Vercel-bygge från main; live-kontrollen följer.

0 ElevenLabs. Ingen appkod är ändrad.

**Live** (kelly-site-check 46709649018, 18:00 UTC): `/support` svarar 200 med 13 985 byte och `/sv/support` 200 med 14 035 byte, med nya Säg-texten. Ingen mejladress och 0 platshållare, som det ska vara. Alla sju sidor svarar 200, och ingen rullar i sidled vid 393 px. **Verifierat i Actions.**

## Tillägg: slutliga bilder (Ke105 klar)
Bilderna i `docs/appstore/en/` och `sv/` är tagna om från main `a75bdb17` (körning 46721086791), efter Fables Ke104, A177 och rättningen av "Your playlist". De visar:
- en fylld knapp ("Play now" / "Spela nu") och kantade val;
- "Pick a time…" / "Välj tid…" och "Until I stop" / "Tills jag stoppar";
- "Your playlist · 2 clips" på engelska.

Villkoret för bild 7 står kvar: den används bara om Arons prov med låst skärm går igenom.
