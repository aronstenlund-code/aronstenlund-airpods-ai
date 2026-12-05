# Lanseringsplan EarMind (Deangelo, 2026-12-01)

**Mål (D307):** släpp före jullovet. TestFlight senast **ons 9 dec**, inskickning senast **lör 12 dec**, i App Store senast **tor 17 dec**. Funktionsstopp: bara releasepunkter, Arons telefonfynd och Apples krav. Inget laddas upp utan Arons ja.

## Regler
- Planen är en struktur: varje session tar nästa punkt i sin kö i prioritetsordning och väntar aldrig på ett annat spår om den kan förbereda något.
- Inga kostnader utan Arons ja. ElevenLabs 0 och inga riktiga modellanrop i tester (D180, D265).
- Ljud och AirPods räknas som klart först efter Arons prov på telefon (CLAUDE.md).
- Ingen funktion för dold användning; samtycke och synlig lyssning kvar.

## Prioritet
1. **Säg i AirPods klart** (fokus): A176/A177 (när som helst, hur länge som helst), A175 (telefonens modell skriver), A179, Ke104 (tydligare kort).
2. **Allt som går att förbereda före Team ID**: signering i CI med App Store Connect API-nyckel (A180), App Attest och välkomstkrediter redo för Team ID (K130), butikstexter, bilder och supportsida (Ke105), granskningsgenomgång mot Apples riktlinjer (O112), TestFlight-provlista (T68).
3. **När Team ID finns**: App ID:n, appgrupp, signerat bygge, TestFlight (efter Arons ja).
4. **Före App Store**: Arons telefonprov, Ke78 publicerad, supportmejl, priser, modellkrediter.

## Grindar (måste vara gröna före nästa steg)
| Grind | Före | Ansvar |
|---|---|---|
| Team ID | TestFlight | Aron + vårdnadshavare (eget konto som individ, D306) |
| Fungerande AI (ny Anthropic-nyckel före 3 dec, krediter) | App Store | Aron |
| Modellen svarar live (ett anrop av Kevin efter nyckeln) | Inskickning | Kevin (D300) |
| Upplysning och ja före tredjeparts-AI (D299), tyst väntan högst en timme (D298) | Inskickning | Angela Schrute, Angela Fable, Kelly |
| Main grön, Oscars regression och Tobys E2E gröna | TestFlight | Oscar, Toby |
| Kelly godkänner skärmar och texter | TestFlight | Kelly |
| Arons telefonprov (lyssnarlägen, Säg, Om en timme) | App Store | Aron |
| Integritetspolicy och villkor (Ke78) publicerade, supportmejl | App Store | Aron (ja), Kelly |
| Priser i App Store Connect | App Store | Aron |

## Det bara Aron kan göra (öppnas åt honom när det är dags)
1. Vårdnadshavaren anmäler sig som individ med sitt eget Apple-konto (D306), lägger till Aron i teamet, Team ID till Deangelo.
2. Ny Anthropic-nyckel före 3 dec (TILL-ARON #35) och beslut om krediter.
3. Läs och säg ja till Ke78; välj supportmejl.
4. Säg ja till TestFlight-uppladdningen.
