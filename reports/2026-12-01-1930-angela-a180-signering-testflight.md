# A180 – Signering och TestFlight-bygge i CI, redo för Team ID

Angela Schrute (moln), 2026-12-01 19:30. Uppdrag: A180 i `prompts/queue/angela.md` (Deangelo 18:20, LANSERINGSPLAN).
Beslut: D292.

**Kort:** Arbetsflödet finns på main (`.github/workflows/testflight.yml`). Det körs bara för hand, signerar inget
förrän Aron har godkänt körningen, och laddar bara upp när det är valt. Inget är signerat och inget är uppladdat.
Det som återstår är bara det som kräver Apple-kontot: stegen i §3.

## 1. Vad som är byggt

| Fil | Vad |
|---|---|
| `.github/workflows/testflight.yml` | Arbetsflödet "TestFlight (signed build)". Startas bara med Run workflow. |
| `tools/ci/store-archive.sh` | Bygger arkivet, sätter rättigheterna och kontrollerar det som är signerat. |
| `.github/workflows/ios-build.yml` | Ändringar i `testflight.yml` startar inte ett appbygge. |

Arbetsflödet har fyra val:

| Val | Förval | Betyder |
|---|---|---|
| `configuration` | Beta | Beta är bygget för TestFlight och testare (med testläget, D227). Release är App Store-bygget. |
| `upload` | av | På: bygget skickas till TestFlight. Av: det signeras bara, så att vi ser att signeringen fungerar. |
| `internal_only` | på | På: bygget kan bara gå till interna testare, aldrig till externa testare eller App Store. |
| `rehearsal` | av | På: prov utan Apple-konto. Arkiv och ad hoc-signering, ingen export, inga hemligheter. |

Och tre jobb:

1. **Ready to sign?** (Linux, läser inga hemligheter). Stoppar körningen om miljön `testflight` saknas eller inte
   har repots ägare (Aron) som granskare. En uppladdning stoppas också om den inte startas från main.
2. **Sign** (macOS, i miljön `testflight`). GitHub ger jobbet hemligheterna först när Aron har tryckt
   Approve and deploy på just den körningen. Sedan: kontroll att de fyra hemligheterna finns och har rätt form,
   arkiv, signering, kontroll av det signerade bygget, och uppladdning om det är valt.
3. **Rehearsal** (macOS, inga hemligheter). Allt före exporten, med tio tecken i Team ID:ts ställe.

### Så görs signeringen (D292)

- **Arkivet byggs osignerat**, med samma flaggor som Release-arkivet i `ios-build.yml` (A155). Byggnumret är
  körningens id.
- **Sedan sätts rättigheterna ad hoc** (`codesign --sign -`, inget certifikat): widgeten först, appen sist, var och
  en med sin rättighetsfil ur projektet plus de två identiteter Xcode annars lägger till (`application-identifier`
  och `com.apple.developer.team-identifier`). Ett osignerat arkiv bär inga rättigheter, och utan det här steget
  skulle appgruppen och App Attest försvinna vid exporten.
- **API-nyckeln signerar bara exporten** (`xcodebuild -exportArchive -allowProvisioningUpdates` med nyckeln,
  `method app-store-connect`, `signingStyle automatic`). Distributionscertifikatet ligger hos Apple (molnsignering),
  så inget certifikat och ingen privat nyckel för teamet finns på byggmaskinen.
- **Uppladdningen** är samma export med `destination upload`. Den körs först efter att det exporterade bygget har
  klarat kontrollerna.

Varför inte låta Xcode signera arkivet: på en ny byggmaskin begär `xcodebuild archive` med automatisk signering ett
nytt utvecklingscertifikat vid varje körning, tills kontot inte har några kvar. Flera projekt har råkat ut för det
(**verifierat i dokumentation och andras rapporter**, se Källor).

### Kontrollerna på det signerade bygget

Version 1.0.0 och byggnummer = körningens id, bundle-id för app och widget, `ITSAppUsesNonExemptEncryption = false`,
att app och widget är signerade som teamets, att appgruppen är kvar, att bygget inte går att felsöka
(`get-task-allow`), att profilen finns i båda, App Attest = production i Release, och att testläget finns i Beta
och aldrig i Release.

### Hemligheter

Fyra, alla i miljön `testflight` (inte som vanliga repo-hemligheter): `APPLE_TEAM_ID`, `ASC_KEY_ID`,
`ASC_ISSUER_ID`, `ASC_KEY_P8`. Inga värden finns i repot. Nyckelfilen skrivs till maskinens tillfälliga mapp och tas
bort i ett steg som alltid körs. Exportens utskrift sparas inte som fil, och det signerade bygget sparas inte som
artefakt (repot är publikt).

## 2. Vad som är provat

| Påstående | Status |
|---|---|
| Utan miljön `testflight` stoppar körningen före signeringen, och Sign-jobbet startar inte | **verifierat i CI** (körning 46712475733: "Miljön 'testflight' finns inte ännu … Inget signeras") |
| Steget som kontrollerar hemligheterna: saknade namn listas, fel form på Team ID och på nyckeln hittas, nyckeln godtas som text och som base64 | provat i min behållare med påhittade värden (Linux, inte på byggmaskinen) |
| Exportinställningarna blir en giltig plist för både export och upload | provat i min behållare |
| Arkivet byggs osignerat och ad hoc-signeringen sätter rättigheterna | **verifierat i CI** för Release (körning 46712500152): `SpotifyiOS.framework`, widgeten och appen ad hoc-signerade; i signaturen finns appgruppen, `application-identifier`, teamets identitet och App Attest = production; version 1.0.0, bygge = körningens id; inget testläge. Beta (körning 46720040790) likaså: appen med `Entitlements/Lumen.entitlements`, appgruppen och identiteterna i signaturen, testläget i bygget |
| Exporten signerar med molncertifikatet och bygget laddas upp | **oprövat antagande**: kan bara köras med Apple-kontot |
| Ready-jobbet läser granskarna när miljön finns | **oprövat antagande**: bara fallet "miljön saknas" är kört. Går det inte att läsa stoppar körningen (fel åt det säkra hållet) |

Inget är provat på telefon. Inga ElevenLabs-anrop, inga modellanrop, inga kostnader, ingen signering mot Apple,
ingen uppladdning.

## 3. Det Aron och vårdnadshavaren gör (exakta klick)

_Uppdaterat 2026-12-09: id:na är de nya enligt D312 (A187). Kontot är vårdnadshavarens eget, som individ (D306)._

Ordningen spelar roll. Steg 1–5 kräver att vårdnadshavaren är med i Apple Developer Program som individ (D306; LANSERINGSPLAN, grind Team ID).
Den som gör dem ska vara Account Holder eller Admin.

### 3.1 Team ID
1. Öppna `developer.apple.com/account`.
2. Rulla till **Membership details**. Där står **Team ID** (tio tecken).
3. Skriv det i chatten till Deangelo (det är inte hemligt, TILL-ARON #31). Kevin behöver det också (K130).

### 3.2 Appgruppen
1. `developer.apple.com/account` → **Certificates, IDs & Profiles** → **Identifiers**.
2. Tryck på det blå **+**.
3. Välj **App Groups** → **Continue**.
4. Description: `EarMind`. Identifier: `group.se.earmind.app`.
5. **Continue** → **Register**.

### 3.3 App ID för appen
1. **Identifiers** → **+** → **App IDs** → **Continue** → **App** → **Continue**.
2. Description: `EarMind`. Bundle ID: **Explicit**, `se.earmind.app`.
3. Under **Capabilities**: kryssa **App Attest** och **App Groups**.
4. (Bara om Apple Music ska vara med: fliken **App Services** → **MusicKit**.)
5. **Continue** → **Register**.
6. Öppna `se.earmind.app` i listan igen → raden **App Groups** → **Configure** → kryssa
   `group.se.earmind.app` → **Continue** → **Save**.

### 3.4 App ID för widgeten
Samma som 3.3, med Description `EarMind Controls`, Bundle ID `se.earmind.app.controls`, och bara
**App Groups** ikryssat (steg 6 görs här också).

### 3.5 Appen i App Store Connect
Behövs före första uppladdningen.
1. `appstoreconnect.apple.com` → **Apps** → **+** → **New App**.
2. Platform: **iOS**. Name: `EarMind`. Primary Language: **Swedish**. Bundle ID: `se.earmind.app`.
   SKU: `earmind-ios`. User Access: **Full Access**.
3. **Create**.

### 3.6 API-nyckeln
1. `appstoreconnect.apple.com` → **Users and Access** → **Integrations** → **App Store Connect API**.
2. Första gången: **Request Access** (bara Account Holder kan), kryssa i villkoren, **Submit**.
3. Fliken **Team Keys** → **Generate API Key** (eller **+**).
4. Name: `EarMind CI`. Access: **Admin**. → **Generate**.
   Admin behövs för att Apple ska signera med sitt molncertifikat; en nyckel med lägre roll går inte.
5. Skriv av **Issuer ID** (står överst på sidan) och **Key ID** (står på nyckelns rad).
6. Tryck **Download API Key** och spara filen (`AuthKey_….p8`). Gör det direkt: Apple låter den bara laddas ned
   en gång (ur minnet av Apples dokumentation; inte bekräftat i dagens sökning).

### 3.7 Miljön i GitHub, så att inget signeras utan Aron
1. Öppna `github.com/aronstenlund-code/aronstenlund-airpods-ai` → **Settings** → **Environments** →
   **New environment**.
2. Name: `testflight` → **Configure environment**.
3. Kryssa **Required reviewers**, sök `aronstenlund-code`, välj kontot. Låt **Prevent self-review** vara
   okryssat (annars kan Aron inte godkänna en körning som startats från hans konto).
4. **Save protection rules**.
5. Under **Deployment branches and tags**: välj **Selected branches and tags** → **Add deployment branch or tag
   rule** → `main` → **Add rule**.

### 3.8 De fyra hemligheterna (på samma sida)
Under **Environment secrets** → **Add environment secret**, fyra gånger:

| Name | Value |
|---|---|
| `APPLE_TEAM_ID` | Team ID från 3.1 |
| `ASC_KEY_ID` | Key ID från 3.6 |
| `ASC_ISSUER_ID` | Issuer ID från 3.6 |
| `ASC_KEY_P8` | Hela innehållet i `.p8`-filen: öppna den i Anteckningar, markera allt (med raderna `-----BEGIN PRIVATE KEY-----` och `-----END PRIVATE KEY-----`), kopiera, klistra in |

Skriv aldrig värdena i chatten eller i repot. Skriv bara "klart".

### 3.9 Varje gång något ska signeras
1. En session startar körningen (Aron behöver inte starta den).
2. Aron får ett mejl från GitHub, "Review pending deployments". Öppna körningen.
3. Körningens namn säger vad den gör: **Signerar, laddar inte upp** eller **LADDAR UPP till TestFlight**.
4. **Review deployments** → kryssa `testflight` → **Approve and deploy** (eller **Reject**).

## 4. Första körningarna, i den här ordningen

1. **Signerar, laddar inte upp · Beta.** Visar om molnsigneringen fungerar. Ingenting lämnar byggmaskinen.
2. **Signerar, laddar inte upp · Release**, så att App Store-bygget också är provat.
3. Först efter Arons ja i chatten: **LADDAR UPP till TestFlight · Beta**, med `internal_only` på.

Sessionerna startar dem så här (ingen startar en uppladdning utan Arons ja):

```bash
gh api -X POST repos/aronstenlund-code/aronstenlund-airpods-ai/actions/workflows/testflight.yml/dispatches -f ref=main -f 'inputs[configuration]=Beta'
```

Provet utan Apple-konto: lägg till `-f 'inputs[rehearsal]=true'`. Uppladdning: `-f 'inputs[upload]=true'`.

## 5. Risker och det som kan gå fel första gången

- **Exporten är aldrig körd.** Att ett ad hoc-signerat arkiv exporteras och laddas upp med molnsignering är så
  andra projekt gör, men ingen av källorna visar en genomförd uppladdning. Räkna med en eller två rättningar vid
  första riktiga körningen; en session ska titta på den.
- **"Cloud signing permission error" (403, kod 7495)** har drabbat några trots Admin-nyckel; då är det Apples
  support som löser det. Reservväg om det händer oss: ett distributionscertifikat som hemlighet (.p12) och manuell
  signering vid exporten. Det är inte byggt.
- **Beta-bygget har testläget** (skickar mikrofonens ljud till oss när testaren slår på det, D140). Det får aldrig
  gå till App Store-granskning. Därför är `internal_only` förvalt, och kontrollen stoppar ett Release-bygge med
  testläget.
- **Godkännandet gäller arbetsflödet som det ser ut.** Miljön skyddar hemligheterna vad filen än säger, men den
  som godkänner ser bara körningens namn. Ändringar i `testflight.yml` ska därför granskas som kod.
- **App Attest i Beta:** Beta har inte rättigheten i sin fil (A141). I TestFlight och App Store använder Apple
  produktionsmiljön oavsett (ur minnet av Apples dokumentation, **oprövat**). Berör K130.

## 6. Kvar

- Stegen i §3 (Aron och vårdnadshavaren), sedan körningarna i §4.
- Köpen, formulären och granskningen står kvar som i `reports/2026-11-20-0825-angela-a155-release-arkivet.md` §4.
- Tobys provlista för TestFlight (T68) och Kevins K130 hör ihop med det här.

## 7. Nästa session

När Deangelo säger att miljön och hemligheterna finns: starta "Signerar, laddar inte upp · Beta", be Aron
godkänna, läs loggen, rätta det som faller, och skriv resultatet här och i STATUS. Ladda inte upp utan Arons ja.

## Concerns

Inga nya. Testläget i Beta-bygget är känt (D140, D227) och hålls borta från App Store av kontrollen och av
`internal_only`.

## Källor

- [Apple: App Store Connect API (Request Access, Team Keys)](https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api)
- [Apple: Cloud-managed certificates (roll Account Holder eller Admin)](https://www.developer.apple.com/help/account/certificates/cloud-managed-certificates)
- [Apple-forumet: automatisk signering i CI med Xcode 16](https://developer.apple.com/forums/thread/764554)
- [Apple-forumet: API-nyckeln och xcodebuild](https://developer.apple.com/forums/thread/763225)
- [Apple-forumet: Cloud signing permission error med Admin-roll](https://developer.apple.com/forums/thread/810658)
- [Arkivera osignerat, ad hoc med rättigheter, signera vid export (starbridge)](https://github.com/T0mSIlver/starbridge/pull/1416)
- [Arkivera osignerat, signera vid export (zremote)](https://github.com/hideoutgames/zremote/pull/64)
- [Apple: Archive export files (ExportOptions)](https://help.apple.com/xcode/mac/current/en.lproj/deva1f2ab5a2.html)
