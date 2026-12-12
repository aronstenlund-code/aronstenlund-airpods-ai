# Kevin (moln) – K140: granskarens krediter (D320, Oscars H1)

**Datum:** 2026-12-12 15:10.
**Uppdrag:** Deangelo 14:31.
**Regler:** inga modellanrop, 0 ElevenLabs, inget lösenord i repot.
**Svit:** 1055/1055 med `deno task test`.
**K122-regressionen:** 478/478 oförändrade.
**Driftsatt:** nej. Det väntar på token, och migrationen finns i listan.

## Konflikt i uppdraget: appen har ingen inloggning (verifierat i koden)

Appen skapar bara anonyma konton. `SupabaseAuth.swift` och `BackendConfig.swift` anropar bara `auth/v1/signup` med tom kropp, plus `token?grant_type=refresh_token`. Det finns ingen inloggning med e-post och lösenord. Två dokument säger samma sak:
- granskningsanteckningen (`docs/appstore/granskning.md`) säger "No sign-in or password is needed";
- `connect-lista.md` säger "Sign-in required: No".

**Ett demokonto med lösenord kan alltså inte användas av granskaren.** En inloggningsskärm vore en ny funktion, vilket funktionsstoppet förbjuder (D307, D313). Jag har därför inte skapat något konto och inget lösenord. Granskarens anonyma konto finns inte förrän granskaren startar appen, så det kan inte markeras i förväg.

**Vägar, som Deangelo väljer bland:**
1. **Välkomstkrediterna (rekommenderas).**
   - När `APPLE_TEAM_ID` är satt ger App Attest varje ny installation 5 000 krediter (K98, K130), alltså även granskarens. Med 1 500 i månaden blir det 6 500.
   - Det räcker till det minsta provet (cirka 1 926) och till ett vanligt prov (cirka 6 000 enligt anteckningen).
   - Det kräver ingen ändring utöver det som redan står i K130-listan.
   - **Untested assumption:** att App Attest fungerar på granskarens enhet. Om det inte gör det kan appen fortfarande köpa i sandlådan (upp till 2 000).
2. **Sandlådeköp** som anteckningen redan beskriver: 2 000-paketet i sandlådan.
3. **En verklig inloggning för ett demokonto.** Det är en ny funktion i appen, och den bryter mot funktionsstoppet.

## Det som är gjort (verifierat i test)

**Markeringen finns på servern**, så att vilket konto som helst kan få granskarkrediter när vi vet vilket konto det är. Det kan vara ett konto som Deangelo väljer, eller ett som hittas i loggarna under granskningen.

**Migration `20261212150000_k140_review_accounts.sql`:**
- tabellen `public.review_accounts` med `user_id`, `credits` (standard 20 000, högst 100 000) och `note`;
- bara servicerollen når tabellen, som `credit_admins` (K93);
- funktionen `review_credits(uuid)` får bara anropas av servicerollen;
- inga inloggningsuppgifter.

**Plånboken (`_shared/wallet.ts`, `wallet_db.ts`):**
- ett granskarkonto ser 20 000 krediter, och inget dras, som K138;
- `/drill` bokför ingen `charged_chars`;
- en administratör har fortfarande företräde;
- en funktion som saknas läses som "inte granskare".

**Köpen spärras inte,** eftersom granskningen måste kunna pröva dem (riktlinje 2.1).

**`store_products` med D312-id:na:** finns redan i K137-migrationen `20261209190000_k137_earmind_products.sql`, med test.

**Test:** `_shared/k140_review_credits_test.ts` (3 test). Det kontrollerar också att migrationen inte innehåller lösenord eller hemligheter.

## Så markeras ett konto (efter deployen)

Kör i `kevin-migrate` eller som läsfri SQL med servicerollen:

```sql
insert into public.review_accounts (user_id, note) values ('<uuid>', 'App Review') on conflict do nothing
```

Gör det aldrig med ett lösenord i repot.

## Tillägg i driftsättningslistan (rapporten 12 dec 14:20)

Efter K137 i steg 1: kör `kevin-migrate` med fil `20261212150000_k140_review_accounts.sql`. Kontrollen ska visa `table true`, `rls true`, `rows 0` och att bara `service_role` får anropa funktionen.
