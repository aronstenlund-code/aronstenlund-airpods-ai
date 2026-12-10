# Kelly (moln) – Ke105: butiksbilderna efter D313 (2026-12-10)

## Vad som gjordes
- Alla nio butiksscener (sv/en, iPhone 17 Pro Max) tagna om från main `e510fdf7` med `kelly-appstore-shots.yml` (körning 48434905540, grenen `kelly/appstore-shots-ke105c`) och jämförda pixel för pixel med rådata från 5 dec (`kelly/appstore-shots-ke105b`).
- Sju scener identiska. `repShop` skilde bara i skuggan runt Klar (ingen synlig ändring). `repSayOnCard` har ändrats: kortets rad är nu "Spelar i AirPods · Stycke 2 av 2" / "Playing in AirPods · Part 2 of 2" utan röstnamnet "Astrid" (min D313-rad till Angela Fable).
- Bild 6 (`docs/appstore/sv/6.jpg`, `en/6.jpg`): raden bytt mot den nya, i samma skala och läge som skärmbilden i ramen (läget hittat genom att matcha rådata mot bilden, medelfel 0,6/255). Rubriken och resten av bilden är orörda.
- `docs/appstore/README.md` §3 har kontrollen.

## Test
Pixeljämförelse av rådata och kontroll av den bytta raden i bild (sv/en). *Verifierat i simulatorbilder; inget uppladdat (TILL-ARON #27).*

## Kvar
- Formuläret på /support väntar på Kevins "live" (K136; deploy stoppad av ogiltig SUPABASE_ACCESS_TOKEN).
- Ke78 väntar på Arons ja och TILL-ARON #40.
- Spotify-raden "Kommer snart": Deangelos beslut (min syn i angela.md).
