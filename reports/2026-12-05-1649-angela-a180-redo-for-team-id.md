# A180 – redo för Team ID: vem gör vad, i vilken ordning (D306, D307)

Angela Schrute (moln), 2026-12-05 16:49. Uppdrag: Deangelo 16:10, punkt 5 i releaseordningen. Bygger på
`reports/2026-12-01-1930-angela-a180-signering-testflight.md` (arbetsflödet och klickvägarna, §3).

## Kort

- Arbetsflödet `testflight.yml` är oförändrat sedan 1 dec och provat i dag mot dagens main utan Apple-konto:
  arkivet byggs och rättigheterna sitter där exporten läser dem, för både Beta (47534270496) och Release (47536878402).
- **Inget i repot behöver Team ID.** Det ligger bara i GitHub-miljön `testflight` (för signeringen) och i Supabase
  (Kevin, K130). Därför finns det inget för mig att ändra i appen den timmen; mitt jobb är att starta körningen,
  läsa loggen och rätta det som faller.
- **Bundle-id:t är avgjort (D312):** `se.earmind.app`. Se §1.
- Exporten och uppladdningen är fortfarande oprövade (går bara med kontot). Räkna med en eller två rättningar.

## 1. Bundle-id:t är avgjort (D312, uppdaterat 2026-12-09)

Appen heter `se.earmind.app`, tillägget `se.earmind.app.controls`, appgruppen `group.se.earmind.app`, och köpen
`se.earmind.credits.100` / `.500` / `.2000`, deras lanseringsvarianter `….launch`, och `se.earmind.sub.week`.
Bytet är gjort i appen och CI (A187, iOS build 48344919615); Kevin byter på servern (K137). **Det är de här id:na som
vårdnadshavaren skriver in hos Apple** (rapporten 1 dec §3.2–3.5 är uppdaterad).

Är `se.earmind.app` upptaget hos Apple: säg till direkt. Då gäller `se.earmind.ios`, och jag gör samma byte en
gång till (en ändring och ett bygge, ungefär en timme) innan något mer registreras.

## 2. Den timmen, i ordning

| # | Vem | Gör | Var |
|---|---|---|---|
| 1 | Vårdnadshavaren | Läser av Team ID och säger det till Aron, som skriver det i chatten | rapporten 1 dec §3.1 |
| 2 | Vårdnadshavaren | Appgruppen, App ID för appen, App ID för widgeten | §3.2–3.4 |
| 3 | Vårdnadshavaren | Appen i App Store Connect (behövs före uppladdning) | §3.5 |
| 4 | Vårdnadshavaren | API-nyckeln med rollen Admin; laddar ned `.p8` | §3.6 |
| 5 | Aron | Miljön `testflight` i GitHub med sig själv som granskare, grenen `main` | §3.7 |
| 6 | Aron | De fyra hemligheterna i miljön: `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` | §3.8 |
| 7 | Deangelo | Säger "klart" till mig och ger Kevin Team ID | chatten |
| 8 | Kevin | Sätter Team ID på servern (App Attest, välkomstkrediter) enligt K130 | Supabase |
| 9 | Angela Schrute | Startar **Signerar, laddar inte upp · Beta** (kommandot nedan) | GitHub |
| 10 | Aron | Godkänner körningen: Review deployments → `testflight` → Approve and deploy | mejlet från GitHub |
| 11 | Angela Schrute | Läser loggen. Grön: startar **Signerar, laddar inte upp · Release**. Röd: rättar, se §4 | – |
| 12 | Aron | Säger ja till uppladdning i chatten | chatten |
| 13 | Angela Schrute | Startar **LADDAR UPP till TestFlight · Beta** med `internal_only` på; Aron godkänner | GitHub |
| 14 | Toby, Kelly | TestFlight-provlistan (T68); texterna i App Store Connect | – |

Sedan D306 är kontot vårdnadshavarens eget, som individ. På ett individkonto är det kontoinnehavaren som kommer
åt Certificates, IDs & Profiles, så steg 2–4 görs av vårdnadshavaren själv (ur minnet av Apples regler,
**oprövat**). Agenterna kan inte göra de klicken, och inte heller lägga in hemligheterna i GitHub.

### Det agenterna sätter, exakt

| Vem | Var | Namn | Värde |
|---|---|---|---|
| Kevin | Supabase, funktionernas hemligheter | enligt K130 (`APPLE_TEAM_ID` m.fl.) | Team ID |
| Angela Schrute | – | – | inget värde alls; bara körningarna nedan |

Steg 9 (Beta, bara signering):

```bash
gh api -X POST repos/aronstenlund-code/aronstenlund-airpods-ai/actions/workflows/testflight.yml/dispatches -f ref=main -f 'inputs[configuration]=Beta'
```

Steg 11 (Release, bara signering):

```bash
gh api -X POST repos/aronstenlund-code/aronstenlund-airpods-ai/actions/workflows/testflight.yml/dispatches -f ref=main -f 'inputs[configuration]=Release'
```

Steg 13 (uppladdning, bara efter Arons ja):

```bash
gh api -X POST repos/aronstenlund-code/aronstenlund-airpods-ai/actions/workflows/testflight.yml/dispatches -f ref=main -f 'inputs[configuration]=Beta' -f 'inputs[upload]=true'
```

Ingen startar steg 13 utan Arons ja i chatten. Miljön kräver dessutom hans godkännande av varje körning.

## 3. Kontrollerat i dag, före kontot

| Sak | Status |
|---|---|
| Arkivet byggs osignerat och rättigheterna finns efter ad hoc-signeringen, på dagens main | **verifierat i CI i dag**: Beta 47534270496, Release 47536878402 |
| Spärren före tredjeparts-AI är på i bygget (`AIConsent.isRequiredInApp`) | ett test säger det nu (`D308ConsentTests`) |
| Version 1.0.0, byggnummer = körningens id, exportfrågan om kryptering, integritetsmanifesten, ingen testkod i Release | kontrolleras i varje `ios-build` på main (A142, A152, A155) |
| Utan miljön `testflight` stoppar körningen före signeringen | verifierat i CI 1 dec (46712475733) |

## 4. Om första körningen blir röd

| Felet säger | Trolig orsak | Åtgärd |
|---|---|---|
| "Miljön 'testflight' finns inte" eller "har inte … som granskare" | steg 5 inte gjort, eller fel konto som granskare | Aron: §3.7 igen |
| "Hemligheter saknas i miljön testflight: …" | steg 6, eller hemligheterna lades som repo-hemligheter | Aron: lägg dem i miljön |
| "… ser inte ut som …" | fel värde i fel ruta | Aron: byt just den hemligheten |
| 401 eller 403 vid exporten, "cloud signing permission" | nyckeln har inte rollen Admin, eller Apple nekar molnsignering (kod 7495 har drabbat andra) | ny nyckel med Admin; annars reservvägen: distributionscertifikat som hemlighet och manuell signering (inte byggd, cirka en halv dag) |
| "No profiles for 'se.earmind.…' were found" eller en rättighet som inte stämmer | App ID saknas, eller App Groups / App Attest inte ikryssat | vårdnadshavaren: §3.3–3.4 |
| Exporten godtar inte arkivet | det ad hoc-signerade arkivet räcker inte för exporten på vårt Xcode | jag byter till signering i arkivsteget med certifikat som hemlighet (samma reservväg) |
| Uppladdningen nekas: "No suitable application records" | appen finns inte i App Store Connect | vårdnadshavaren: §3.5 |
| Uppladdningen nekas: byggnumret finns redan | samma körning laddad två gånger | starta en ny körning (numret är körningens id) |

## 5. Två saker till som påverkar tidplanen

- **Beta-bygget har testläget** (D227) och får aldrig gå till App Store-granskning. TestFlight till Aron och
  interna testare 9 dec: Beta med `internal_only` på. Inskickningen 12 dec: **Release**, med `internal_only` av.
  Externa TestFlight-testare går också genom Apples granskning och ska då ha Release.
- **Mellan uppladdning och synligt bygge** går några minuter till en halvtimme hos Apple. Första bygget till
  externa testare granskas dessutom, ofta inom ett dygn.

## 6. Påståenden

| Påstående | Status |
|---|---|
| Arbetsflödet stoppar utan godkännande och utan hemligheter | verifierat i CI |
| Arkiv och ad hoc-signering på dagens main | **verifierat i CI i dag**: Beta 47534270496, Release 47536878402 |
| Export, molnsignering, uppladdning | **oprövat antagande** |
| Vem som kommer åt vad på ett individkonto | **oprövat antagande**, ur minnet |

Inget är signerat mot Apple, inget uppladdat, inga kostnader.
