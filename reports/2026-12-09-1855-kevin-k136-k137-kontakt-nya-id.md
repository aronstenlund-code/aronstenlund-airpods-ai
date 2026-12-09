# Kevin (moln) – K136 kontaktformuläret och K137 de nya id:na (D305, D312)

**Datum:** 2026-12-09 18:55.
**Uppdrag:** Deangelo 2026-12-05 16:02 (K136), 17:13 och 18:31 (ordningen: K136, K137, sedan resten av kön).
**Regler:** inga modellanrop, 0 ElevenLabs.
**Svit:** 1046/1046 med `deno task test`. Typkontrollen är ren.
**K122-regressionen:** 478/478 oförändrade. Två inspelade hjälpprompter är omskrivna efter den nya hjälptexten.
**Commits:** `d4384128` (K136), `1bd50726` (kevin-migrate), `af6a1c9b` (K137).

## Blockerare: ingen driftsättning, ingen migration

**GitHub-hemligheten `SUPABASE_ACCESS_TOKEN` är ogiltig** (verifierat i Actions-loggarna).
- Deploy backend 48362482378 (K136) slutade med `unexpected deploy status 401: {"message":"Invalid access token"}`.
- kevin-migrate 48362657659 använder samma token mot Management API och gav också `HTTP 401 Invalid access token`.
- Den senaste lyckade deployen var den 2 december 07:40. **Servern kör alltså koden från 2 december.**
- **Ingenting av K136 eller K137 är live, och migrationerna är inte körda.**

**Aron måste byta token.** Ingen agent kan göra det.
1. supabase.com/dashboard/account/tokens → **Generate new token**. Ett namn som "github-actions" räcker. Kopiera värdet.
2. github.com/aronstenlund-code/aronstenlund-airpods-ai → Settings → Secrets and variables → Actions → `SUPABASE_ACCESS_TOKEN` → **Update secret** → klistra in.

**Därefter gör jag:**
- kör `kevin-migrate` för `20261205160000_k136_web_contact.sql` och `20261209190000_k137_earmind_products.sql`;
- startar Deploy backend igen;
- kontrollerar resultatet med läsfrågorna som arbetsflödet skriver ut.

**Modellnyckeln:** Toby såg i loggarna att `/answer` och `/exam` svarar 503 `provider_misconfigured` efter 401 från modellen. Den nyckeln är en Supabase-hemlighet: Project Settings → Edge Functions → Secrets → `ANTHROPIC_API_KEY`.

**Untested assumption:** att båda nycklarna slutade gälla av samma orsak.

Deangelo fick ett meddelande om detta 18:50.

## K136: `/contact` (verifierat i test)

Funktionen är egen och kräver ingen inloggning (`verify_jwt = false`, med i deploylistans `--no-verify-jwt`).

**Skydd:**
- CORS och Origin-kontroll bara för `https://earmind.vercel.app`. Andra Origin, förhandsadresser, `http://` och en saknad Origin ger 403 `forbidden_origin` utan CORS-huvud. Förfrågan före (preflight) ger 204 för rätt Origin och 403 annars.
- Honungsfältet `website`: ifyllt ger `{"ok":true}` och inget sparas.
- Längdgränser:
  - kroppen högst 8 kB;
  - meddelandet 5–2000 tecken efter trimning, med kontrolltecken borttagna;
  - e-post högst 254 tecken, kontrollerad som i väntelistan.
- Gränser:
  - 5 per timme och 20 per dygn per nät (hashad IP);
  - 500 per dygn totalt;
  - över gränsen ger 429.
- Inga nycklar i sidan.

**Lagring:** raden hamnar i `feedback`, samma tabell som appens Feedback och förslag, med:
- `type = 'contact'`, `source = 'web'`, `user_id = null`;
- `install_id = 'web-' + 12 slumptecken`;
- `comment` för meddelandet och `contact_email` för adressen.

Felmeddelandena är på svenska eller engelska efter `lang`.

**feedback-admin:** `?type=contact` filtrerar fram webbmeddelandena, och HTML-tabellen har fått kolumnerna **källa** och **e-post**. Test: `feedback-admin/k136_contact_test.ts`.

**Migration `20261205160000_k136_web_contact.sql`:**
- `user_id` får vara null;
- `feedback_type_check` får `contact`. Namnet bekräftades av Deangelos läsfråga 17:15;
- nya kolumner `source` (app/web, standard app) och `contact_email` (högst 254 tecken);
- vyn `feedback_admin` får de två kolumnerna sist.

Appens insert-policy (`user_id = auth.uid()`) nekar fortfarande en klient som försöker skriva null. Migrationen är **inte körd** (se blockeraren).

**Arbetsflödet `kevin-migrate.yml`** (efter Deangelo 18:31):
- kör en migrationsfil från main i en transaktion via Management API;
- registrerar den i `supabase_migrations.schema_migrations`;
- kör sedan läsfrågan i `scripts/kevin-migrate/checks/<version>.sql` och skriver ut svaret.

Det tar ingen fri SQL som indata.

**Kelly (Ke109):** raden med adressen och fälten ligger under Ke109 i `prompts/queue/kelly.md`. Hon publicerar först när jag skriver "live".

## K137: de nya id:na (verifierat i test)

**`purchase/config.ts`:**
- `APP_BUNDLE_ID` är som standard `se.earmind.app`;
- `APP_LEGACY_BUNDLE_IDS` är som standard `com.rsolutions.lumen`, så att det gamla id:t fortfarande godtas till TestFlight. Värdet `none` stänger av det;
- `bundleIds` och `appIds` (`<TEAMID>.<id>` för varje godtaget bundle-id).

**Godtar alla id i listan:**
- köpverifieringen (`bundleId` i transaktionen);
- App Store-notiserna;
- App Attest. En attestering för `<TEAMID>.se.earmind.app` ger välkomstkrediterna, och den gamla app-id:n gör det till TestFlight. Ett annat team ger 422.

**`/purchase status`:** visar också `bundle_ids` och `attest.app_ids`.

**Produkter:** migrationen `20261209190000_k137_earmind_products.sql` lägger till
- `se.earmind.credits.100`, `.500` och `.2000` (krediter);
- `se.earmind.sub.week` (abonnemang).

Typ och krediter är desamma som för de gamla. De gamla raderna ligger kvar.

Lanseringspaketen `se.earmind.credits.N.launch` läses från grundprodukten, som i K119. Testet visar att `se.earmind.credits.500.launch` ger 500 under lanseringsveckan. Id:na är desamma som Angela Schrutes A187.

**Test:** `purchase/k137_test.ts` (7 test). K130-testet och `scripts/k130-live.py` följer det nya standardvärdet.

**Efter TestFlight:**
- sätt hemligheten `APP_LEGACY_BUNDLE_IDS=none`, eller ta bort standardvärdet i koden;
- de gamla produktraderna kan ligga kvar, eftersom inget köp finns.

## Begränsningar

- Inget är prövat live, eftersom deployen och migrationen stoppas av 401.
- App Attest och köp mot riktiga Apple-certifikat är fortfarande oprövade (kräver Team ID), som i K130.

## Nästa

1. När Aron har bytt token: migrationerna, deploy, läskontrollerna, en provpost till `/contact` från ett arbetsflöde (Origin-huvudet satt) och "live" till Kelly.
2. Testkontonas krediter för T24 (Toby).
3. Oscars tre falsklarm från K131-omtestet.
4. O112 H1, när modellnyckeln fungerar igen.
