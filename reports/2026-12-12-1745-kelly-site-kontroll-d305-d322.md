# Kelly (moln) – site/ och earmind.vercel.app mot D305, D306, D319 och D322 (2026-12-12)

## Vad som gjordes
Deangelo (D313, effort låg): samma kontroll som för `docs/appstore`, nu för `site/` och den publicerade sajten (alla sidor sv/en, metadata, bildtexter).

Sökt i alla filer under `site/` (sidor, `beta/` med dess skript, `robots.txt`, `sitemap.xml`, `vercel.json`) efter namn, bolaget, mejladresser/`mailto:`, Spotify, "kommer snart"/"coming soon", "Lumen" och kreditsiffror; titlar, `description`, `og:description` och `alt`-texter lästa. *Verifierat i filerna.*

| Regel | Resultat |
|---|---|
| D305/D306 namn, bolag, mejl | Inga träffar. Inga `mailto:` på /support, /sv/support, /start, /sv/start (live-kontrollen räknar 0). |
| D319 Spotify, "kommer snart" | **/sv hade fyra rader under Fler lägen med "Kommer snart": Kalender, Timer och påminnelser, Spotify, Sömn. Borttagna.** Den engelska sidan hade inga. /start säger "The iPhone app is coming soon to the App Store" / "iPhone-appen kommer snart till App Store" – det gäller appen före släppet, inte en funktion, så den står kvar tills appen finns. |
| D322 / krediter som i appen | 1 500 i månaden, paketen 100/500/2 000 för 10/39/110 kr, veckokortet 79 kr/vecka, Bjud in 2 000, "ett prov ≈ 6 000" – samma som appen och `.storekit`. Välkomstkrediterna nämns inte på sajten, som i butikstexten (läggs till när de är på, TILL-ARON #31). Granskarens 6 500 hör till granskningsanteckningen, inte sajten. |

## Publicerat
Bara ändringen i `site/sv.html` (redan publicerad sida), main `79a06637`. Live-kontrollen `kelly-site-check.yml` (körning 48998884060): alla sidor 200, byte live = lokalt (/sv 89 674, / 44 215, /support 15 449, /sv/support 15 499, /start 9 793, /sv/start 9 768), 0 `mailto:`. *Verifierat live.*

Inte publicerat: Ke78 (integritet, villkor) och formuläret på /support (`kelly/ke109-formular`), som förut.

## Kvar
- Formuläret när Kevin skriver "live" (K136, token).
- Ke78 när Aron säger ja (TILL-ARON #40).
- Välkomstkrediterna på sajten och i butikstexten när App Attest ger dem.
