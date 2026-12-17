# D340 punkt 3: Dela till EarMind (kärnan och delningsförlängningen)

Angela Schrute (moln). Landat i `next` 2026-12-17 (gren `angela/dela-till-earmind`, 97a3622f). Beslut D347. Inte i 1.0.
Vyn i appen (Kellys del 3) gör Angela Fable.

## Vad som gjordes
- **Ny delningsförlängning `LumenShare`** (`se.earmind.app.share`), "Spela i EarMind" / "Play in EarMind" i
  delningsbladet. Visas för text (Anteckningar), länkar (Safari), PDF och Word (Filer) och bilder (Bilder), inte för
  film, ljud eller annat. Inget att välja: det delade läggs i appgruppens inkorg och appen öppnas på Start.
- **Inkorgen** `Shared/ShareInbox.swift`, i `group.se.earmind.app/ShareInbox`: en delning åt gången (den nya ersätter
  den förra), orden (`item.json`) skrivs sist så att appen aldrig tar en halv delning, högst 24 timmar gammal,
  tömd när Säg-fältet tagit den och vid Radera konto.
- **Vad som behålls:** text (högst 40 000 tecken, som fältet; flera texter en per rad), en länk (en kort rubrik bredvid
  en länk ger vika för länken; en lång markerad text bredvid en länk är det som läses), högst 3 filer à 30 MB,
  högst 10 bilder krympta till sidor (1600 px, JPEG, som appens egna fotade sidor).
- **Appens sida:** `RepetitionModel.sharedWaits` (sätts när appen öppnas eller kommer tillbaka och när delningen öppnar
  `earmind://say`), `takeShared() -> SharedToSay?` tar delningen en gång. Fable lägger den i fältet som "+" gör i dag:
  text i fältet, länk via sidläsningen, filer som filer, bilder som "Kolla texten" (läses på telefonen).
- **Orden** enligt Kelly (`docs/design/dela-till-earmind.md` del 2), sv/en efter språket som valts i appen. Snurran
  syns först efter 0,5 s.
- **Testläge:** `-SharedText "…"` / `-SharedLink <adress>` ger en väntande delning i Simulatorn (Toby).
- CI: förlängningens integritetsmanifest kontrolleras (`scripts/privacy_manifest_check.py`, Release-arkivets steg),
  och förlängningen måste ha samma version och byggnummer som appen.

## Integritet
Inga nya datatyper: samma material som fältets "+" tar i dag. Inget skickas av att dela; en länk läses och en Word-fil
tolkas av servern först när fältet tar dem, precis som i dag. Bilder läses på telefonen. Ingen ElevenLabs, inget
modellanrop.

## Tester
- `LumenTests/D340ShareTests.swift` (20 tester): vad som behålls, inkorgen (tas en gång, halv delning tas inte, ny
  ersätter, för gammal tas inte och tas bort, filer flyttas, sidor som data, säkra filnamn, bild krymps till 1600 px),
  modellen (ser delningen vid återkomst och via länken, utan inkorg inget), förlängningen finns i appen med rätt
  id, version och regel.
- **Verifierat i CI:** iOS build 50001468583 på grenen grön (hela sviten). Första bygget föll på ett test som lät
  NSPredicate pröva regeln; `UTI-CONFORMS-TO` prövas bara av delningsbladet, så testet läser nu regelns ord.
- **Inte provat på telefon.** Rader 9ad–9ai.

## Risker
- **Att appen öppnas av sig själv** går via svarskedjans `UIApplication.open`, som Apple inte lovar för
  delningsblad (forumtrådar säger att det fungerar på iOS 26 men är odokumenterat; risk vid granskning, riktlinje 2.5.1
  är okänd för oss). Brytaren `ShareOpen.asksApplication`. Om appen inte öppnas står Kellys rad "Det ligger i EarMind.
  Öppna appen och tryck Spela i AirPods." och delningen väntar i appen. **Obekräftat antagande** tills rad 9ad är gjord.
- Förlängningen behöver appgruppen i signeringen (samma grupp som widgeten). Osignerat i CI.
- Minnet i förlängningen: bilder läses som filer och krymps utan att hela bilden laddas; obekräftat för 10 stora bilder.

## Till Deangelo
1. Ska förlängningen öppna appen själv (odokumenterat, granskningsrisk) eller alltid visa "Det ligger i EarMind …"?
   Jag har den på; ett nej är en rad (`asksApplication = false`).

## Nästa
Fable: vyn (del 3). Jag: nästa rad i kön (D341 `continues`, låg tills Aron hört skarven).
