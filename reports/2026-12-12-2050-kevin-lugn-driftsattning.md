# Kevin (moln) 2026-12-12 20:50 – Lugn driftsättning: listan i en körning, och en plan för att backa

Uppdrag från Deangelo, inom D313.

Förutsättningar:
- **Inget är kört mot servern**, och inga modellanrop eller ElevenLabs-anrop är gjorda.
- Arbetsflödet är prövat lokalt med ett låtsas-API, se Tester.

## Arbetsflödet `.github/workflows/kevin-release.yml`

Jag startar det själv i Actions → Kevin release → Run workflow. Det stannar vid första fel (GitHubs vanliga stegordning) och skriver en tabell över stegen och deras utfall, både i körningens sammanfattning och som artefakten `kevin-release-<läge>`.

| Läge | Vad det gör |
|---|---|
| `dry-run` (förval) | token, ögonblicksbild och migrationsplan; ändrar inget. **Körs först.** |
| `release` | hela listan i ordning (nedan) |
| `rollback-functions` | driftsätter funktionerna som de var vid `rollback_ref`; förval `2e35c4b6` = senaste lyckade deploy, 2 dec 07:40 (körning 46834545923) |
| `rollback-migration` | kör `scripts/kevin-release/rollback/<version>.sql`, som vägrar om data skulle gå förlorad |

Stegen i läget `release`:

| # | Steg | Vad som kontrolleras |
|---|---|---|
| 1 | Token | `GET /v1/projects/xjczbzfkmbjdebwlccki` ska ge 200. Annars stannar körningen innan något har ändrats. |
| 2 | Ögonblicksbild | funktionernas version och tid före ändringen (`out/functions-before.json`), och namnen på serverns hemligheter (aldrig värden; visar att `ANTHROPIC_API_KEY` finns) |
| 3 | Migrationsplan | vilka av de tre som redan finns i `schema_migrations` |
| 4 | Backendtester | `deno task test`. Om ett test fallerar ändras ingenting. |
| 5 | Migrationer | i ordning K136 → K137 → K140, var och en i en transaktion, med sin kontroll. Redan gjorda hoppas över, så en ny körning är säker. |
| 6 | Deploy backend | `deploy-backend.yml`:s eget steg "Deploy functions", ord för ord (`scripts/kevin-release/step.py` läser det ur filen), så att listan med funktioner bara finns på ett ställe |
| 7 | Röktest | `deploy-backend.yml`:s eget "Smoke test" |
| 8 | `d326-live.py` | testtrafik får låtsasmodellen i de fem plus help |
| 9 | `k136-k138-live.py` | kontaktformuläret, nya id och testkrediterna |
| 10 | `k130-live.py` | köpstatus; App Attest av |

Om allt är grönt skriver sammanfattningen: **"Klart. Nu (först nu, D327) får Aron sätta den nya ANTHROPIC_API_KEY."** Annars skriver den att nyckeln inte ska sättas.

Arbetsflödet har samma `concurrency`-grupp som Deploy backend, så två driftsättningar kan aldrig köras samtidigt.

## Ordningen enligt D327 är kontrollerad

1. **Token.** Steg 1, och inget annat körs utan den.
2. **Deploy backend grönt.** Steg 6 och 7, efter test och migrationer.
3. **`d326-live.py` PASS.** Steg 8, direkt efter deployen.
4. **Först då Anthropic-nyckeln.** Arbetsflödet rör aldrig nyckeln. Aron sätter den när sammanfattningen säger det, och Deangelo har sagt det till honom.

Det arbetsflödet inte kan se är om Aron redan har satt nyckeln före körningen. Steg 2 visar bara att nyckeln finns, inte om den är ny. Kontrollen i steg 8 fungerar ändå: låtsasmodellen svarar innan något skickas, oavsett nyckel.

## Plan för att backa

| Vad gick fel | Åtgärd | Anmärkning |
|---|---|---|
| Steg 1–4 | inget att backa | ingenting är ändrat |
| En migration (steg 5) | körs i en transaktion; vid fel rullas den tillbaka av sig själv och körningen stannar. De tidigare migrationerna ligger kvar och är ofarliga, se nedan | |
| En migration är fel i sig (upptäckt senare) | `rollback-migration` i omvänd ordning: `20261212150000` (K140), sedan `20261209190000` (K137), sedan `20261205160000` (K136) | Varje fil vägrar om data skulle gå förlorad: rader i `review_accounts`, ett köp med `se.earmind.*`, eller webbmeddelanden i `feedback`. Då behövs Arons ja innan något raderas. |
| Deploy avbröts halvvägs (steg 6) | kör `release` igen (migrationerna hoppas över), eller `rollback-functions` | |
| Röktest eller livekontroll röd (steg 7–10) | **ingen Anthropic-nyckel.** Rätta framåt om felet är litet, annars `rollback-functions` (2 dec) | |
| Något är fel efter att nyckeln är satt (`ALARM anthropic_blocked_test` eller oväntade kostnader) | Aron spärrar nyckeln i Anthropics konsol (gäller direkt), sedan `rollback-functions` eller en rättning | |

**Migrationerna behöver normalt inte backas.** Alla tre lägger bara till saker: en kolumn som får vara tom, nya kolumner med förval, nya rader och en ny tabell. Koden från 2 dec läser inget av det nya och fungerar med dem (**verifierat i koden**: K136-kolumnerna läses bara av den nya `contact` och `feedback-admin`, K137-raderna bara av den nya `purchase`, K140-tabellen bara av den nya plånboken). Att backa funktionerna räcker alltså.

**Funktionen `contact` finns inte i listan från 2 dec**, så `rollback-functions` lämnar den driftsatt. Med migrationen kvar fungerar den. Att ta bort den kräver `supabase functions delete` och Arons ja.

## Tester

- Arbetsflödets YAML parsas, och stegen ligger i rätt ordning.
- `scripts/kevin-release/step.py` hittar Deploy backends två steg.
- `migrate.sh` är prövat lokalt mot ett låtsas-API, både som torrkörning och på riktigt: en redan gjord migration hoppas över, de andra två körs i ordning med sina kontroller.
- Backfilerna parsas av Postgres egen parser (pglast). De är inte körda mot en databas (**untested assumption** att de går igenom på servern).
- Backendens kod är oförändrad, så suiten och K122-regressionen är som förut: 1087/1087 och 478/478.

## Två saker Deangelo bör veta

1. **Arons nya token behöver behörighet för Edge Functions (skriva) och Database (SQL)**, annars stannar steg 3. Att läsa hemligheter är valfritt. Torrkörningen visar det innan något ändras.
2. **`deploy-backend.yml` startar av sig själv vid push till `backend/supabase/functions/**`.**
   - Så fort token fungerar skulle en sådan push driftsätta funktionerna *före* migrationerna. Jag pushar ingen backendkod mellan token och `release`.
   - Dess jobb `regress` gör riktiga Sonnet-anrop (cirka 0,3 USD) vid varje push som rör svarskoden, när nyckeln väl är satt. Det är ett flöde som når den riktiga modellen utan schema, och D327 tog bara upp schemalagda flöden. Förslag: stäng av `regress` eller gör den handstartad. Inte gjort, eftersom det ligger utanför uppdraget.

## Nästa

När Aron säger att token är bytt:
1. `kevin-release` i läget `dry-run`.
2. `kevin-release` i läget `release`.
3. Klartecken till Aron för nyckeln.
4. Mina högst 3 kontrollanrop med `kevin-d300-real`, för hand.
