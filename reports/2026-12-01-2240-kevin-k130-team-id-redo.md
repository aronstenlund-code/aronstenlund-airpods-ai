# Kevin (moln) – K130: App Attest, välkomstkrediter och köp, redo för Team ID

**Datum:** 2026-12-01 22:40.
**Uppdrag:** Deangelo 18:20 och 21:48, punkt K130 i lanseringsplanen.
**Regler:** test med låtsas-Apple, inga riktiga köp, inga modellanrop.
**Svit:** 1033/1033 med `deno task test`. Typkontrollen är ren.
**Commits:** `d637e7b4` (koden) och `3a128b2b` (live-kontrollen).

## Läget i servern

Det mesta fanns redan, från K94 och K98.

- **Köp (StoreKit 2):**
  - En transaktion är signerad av Apple och kontrolleras mot Apple Root CA - G3, som är fastlåst i koden, och mot bundle-id.
  - Sandbox och TestFlight är tillåtna, med ett tak på krediter per 30 dagar.
  - App Store Server Notifications v2 tas emot. `verify_jwt = false` gäller bara för `purchase`.
  - **Inget här behöver Team ID.**
- **App Attest och välkomstkrediter:**
  - Kontrollen kräver att attesteringen är gjord för appens id `<TEAMID>.com.rsolutions.lumen`.
  - Utan Team ID svarar `attest_challenge` och `welcome` 503 `attest_unconfigured`, och appen behåller sina tre välkomstförsök (K109).
  - Välkomstkrediterna är 5 000 (`drill_settings.welcome_credits`).

## Det K130 lägger till (verifierat i test)

**`purchase/config.ts`:** en testad funktion för inställningarna.
- `APPLE_TEAM_ID` trimmas och görs om till versaler. Den måste vara 10 bokstäver eller siffror.
- Ett felaktigt värde stänger av App Attest och nämns i loggen och i `status`. Annars skulle alla användare tyst få "fel app".
- `APP_BUNDLE_ID` är som standard `com.rsolutions.lumen`, som i `project.yml`.
- `APP_ATTEST_DEVELOPMENT=1` gäller bara Xcode-byggen. Release-entitlementen säger `production`, och TestFlight och App Store använder production.

**`POST /purchase {"action":"status"}`:** svarar `{attest: {configured, app_id, development}, bundle_id, purchase_root}`.
- Inga hemligheter. App-id finns ändå i varje kopia av appen.
- Agenterna kan kontrollera det direkt efter att inställningen är satt.

**Test med låtsas-Apple** (testets egen PKI):
- med bara `APPLE_TEAM_ID` satt fungerar hela kedjan, utmaning, attestering och 5 000 välkomstkrediter;
- en attestering från ett annat teams app nekas med 422;
- utan Team ID blir det 503.

**Live-kontroll:** `scripts/k130-live.py` (kevin-live.yml) kontrollerar `status` med ett testkonto. Före Team ID ska `configured` vara false. Efter att det är satt körs den med `--expect-configured`.

**Verifierat live 4/4** (Actions 46743783255, efter deploy 423): `{"attest": {"configured": false, "app_id": null, "development": false}, "bundle_id": "com.rsolutions.lumen", "purchase_root": "Apple Root CA - G3 (pinned)"}`. App Attest är alltså av tills `APPLE_TEAM_ID` sätts, som det ska.

## Exakt vad som ska sättas när Team ID finns

| Steg | Vem | Var | Vad |
|---|---|---|---|
| 1 | Agent (Kevin), eller Aron om agenterna inte når projektet | Supabase-projektet `xjczbzfkmbjdebwlccki`. Med CLI: `supabase secrets set APPLE_TEAM_ID=<TEAMID> --project-ref xjczbzfkmbjdebwlccki`. I Dashboard: Project Settings → Edge Functions → Secrets → Add new secret. | `APPLE_TEAM_ID` = Team ID:t, 10 tecken, från developer.apple.com → Account → Membership details. Det är inte hemligt, men det läggs som secret, precis som de andra inställningarna. |
| 2 | Agent | GitHub Actions → Deploy backend → Run workflow, eller en push till `backend/` | Driftsätt `purchase` igen, så att inställningen läses. |
| 3 | Agent | kevin-live.yml → `k130-live.py --expect-configured` | `status` ska ge `configured: true` och `app_id: "<TEAMID>.com.rsolutions.lumen"`. |
| 4 | Aron | developer.apple.com → Certificates, Identifiers & Profiles → Identifiers → `com.rsolutions.lumen` → Capabilities | Slå på **App Attest** och **App Groups** (`group.com.rsolutions.lumen`). **Untested assumption:** att App Attest behöver slås på där. Apple kräver det för entitlementen `appattest-environment`. |
| 5 | Aron | App Store Connect → Appen → Monetization → In-App Purchases och Subscriptions | Produkt-id:n exakt så här: `com.rsolutions.lumen.credits.100`, `.credits.500` och `.credits.2000` (Consumable), och `com.rsolutions.lumen.sub.week` (Auto-Renewable). Både servern (`store_products`) och appen använder dessa. |
| 6 | Aron | App Store Connect → Appen → App Information → App Store Server Notifications | Production Server URL och Sandbox Server URL är båda `https://xjczbzfkmbjdebwlccki.supabase.co/functions/v1/purchase`, Version 2. |
| 7 | Angela (A180) | `project.yml` | `DEVELOPMENT_TEAM: <TEAMID>`. Det görs i appens signering, inte i servern. |

**Sandbox först:** TestFlight-köp är sandbox-köp. De ger krediter upp till sandbox-taket, och `credit_ledger.environment` visar att de kom från Sandbox.

Det första riktiga köpet görs först efter Arons ja.

## Begränsningar

- **App Attest mot riktiga Apple-certifikat** har inte prövats. Det kräver en riktig telefon med ett signerat bygge.
  - Testet använder en egen PKI.
  - Root-certifikatet för produktion är fastlåst sedan K98, med SHA-256 `1cb9823b…`.
- **Köp mot riktig sandbox** har inte prövats, eftersom det kräver Team ID och App Store Connect.
