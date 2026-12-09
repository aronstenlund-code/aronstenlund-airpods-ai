# A187 – nya id utan bolaget (D312)

Angela Schrute (moln), 2026-12-09 18:13. Uppdrag: Deangelo 17:12, A187 i `prompts/queue/angela.md`. Beslut: D312
(Deangelo), D314 (mina val inom det).

## Kort

- Alla id som Apple låser är bytta. Inget av dem innehåller bolagets namn eller "lumen" längre.
- **iOS build 48344919615 grön på grenen `angela/a187` (main + ändringen), hela sviten – verifierat i CI.** Bygget
  kontrollerar också bundle-id:t och appgruppen i Release-arkivet.
- Servern (Kevin, K137) har kvar de gamla id:na tills han har bytt. Inga riktiga köp finns, så ingen drabbas.
- Inte provat på telefon. Den som har appen installerad från ett tidigare bygge får en ny app bredvid den gamla
  (nytt bundle-id) och loggar in igen.

## Id:na som gäller

| Vad | Förut | Nu |
|---|---|---|
| Appen | `com.rsolutions.lumen` | `se.earmind.app` |
| Kontrollerna och widgetarna (tillägget) | `com.rsolutions.lumen.controls` | `se.earmind.app.controls` |
| Testmålen | `…lumen.tests`, `…lumen.e2etests` | `se.earmind.app.tests`, `se.earmind.app.e2etests` |
| Appgruppen | `group.com.rsolutions.lumen` | `group.se.earmind.app` |
| Krediter | `com.rsolutions.lumen.credits.100` / `.500` / `.2000` | `se.earmind.credits.100` / `.500` / `.2000` |
| Lanseringspriserna | `…credits.100.launch` / `.500.launch` / `.2000.launch` | `se.earmind.credits.100.launch` / `.500.launch` / `.2000.launch` |
| Veckokortet | `com.rsolutions.lumen.sub.week` | `se.earmind.sub.week` |

Är `se.earmind.app` upptaget hos Apple när kontot finns gäller `se.earmind.ios` (D312). Då gör jag samma byte
en gång till: en ändring och ett bygge, ungefär en timme.

## Vad som är ändrat

53 filer, bara strängarna:

- `project.yml` (prefixet och fyra bundle-id:n), de tre rättighetsfilerna (appgruppen).
- Appen: `Purchases.swift` (produkt-id:na och prefixet som känner igen ett krediterpaket), `SupabaseAuth.swift`
  (nyckelringens tjänstnamn), `Log.swift` (loggens namn), `AccountDeletion.swift`, `Shared/` (appgruppen,
  widgetarnas `kind`), `LumenControls/` (kontrollernas `kind`).
- `StoreKit/Lumen.storekit` (sju produkter).
- Testerna `A134ShopTests` och `A161LaunchOfferTests`.
- CI: `ios-build.yml` och `tools/ci/store-archive.sh` (kontrollerna som jämför bundle-id och appgrupp),
  `screenshots.yml`, `fable-screens.yml`, `kelly-appstore-shots.yml`.
- `AppTests/E2E/` (projektfilen och skärmturen) och 35 skript under `scripts/apptest/` (också `t72.sh`, som kom till main medan bygget gick) som startar appen på dess
  bundle-id. De är Tobys; bytet är mekaniskt och han har fått besked.

## Mina val (D314)

1. **Produkt-id:na har inte `.app` i sig**: `se.earmind.credits.100`, som D312 säger (`se.earmind.<namn>`).
2. **Också det Apple inte låser är bytt**, så att det gamla namnet inte står kvar någonstans i bygget:
   widgetarnas och kontrollernas `kind`, nyckelringens tjänstnamn, loggens namn.
3. **Bundle-namnet (`CFBundleName`) är EarMind** för appen och tillägget. Det var målets namn, "Lumen", och kan
   synas på enstaka ställen i systemet. Visningsnamnet var redan EarMind.
4. **Tobys skript är bytta av mig**, annars hade hans körningar fallit samma stund som bytet landade.
5. **Inte bytt:** URL-schemat `lumen-spotify` i `Info.plist`. Det är adressen Spotify skickar tillbaka till och
   måste stämma med det som står i Spotifys utvecklarkonto; byts det här utan att bytas där slutar inloggningen
   till Spotify att fungera. Säg till om det ska bytas på båda ställena.
6. **Inte mina:** `backend/` (Kevin, K137), `scripts/qa/` (Oscars köptester mot servern), `scripts/k130-live.py`,
   och id:na i `docs/TILL-ARON.md` (#33, köpen som ska skapas i App Store Connect).

## Följder

- **Data i den gamla appgruppen flyttas inte** (uppdraget). Widgeten börjar tom tills appen har öppnats en gång.
- **Inloggningen:** nyckelringens tjänstnamn är nytt, och appen är en ny app för telefonen. Man loggar in igen.
- **Sideloadly:** bygget installeras som en ny app. Den gamla kan tas bort.

## Tester

Inga nya tester; de som jämför produkt-id följer bytet. `ios-build` kontrollerar i Release-arkivet att appen heter
`se.earmind.app` och att alla tre konfigurationerna har appgruppen `group.se.earmind.app`.

| Påstående | Status |
|---|---|
| Appen bygger och hela sviten är grön med de nya id:na | **verifierat i CI** (iOS build 48344919615) |
| Release-arkivet har rätt bundle-id och appgrupp | **verifierat i CI** (samma bygge, stegen A142/A155) |
| Proven utan Apple-konto (`testflight.yml`) med de nya id:na | startade på main efter landningen; resultatet skrivs i STATUS |
| Köp mot servern med de nya id:na | **oprövat** tills K137 är ute |
| `se.earmind.app` är ledigt hos Apple | **oprövat antagande** tills kontot finns |

0 ElevenLabs, inga modellanrop.

## Med i samma bygge (Kellys ord, 5 dec)

De två raderna om ja till AI-tjänster säger nu var man slår på det: "… Slå på det i Inställningar › Integritet
och samtycke. …" / "… needs your OK. Turn it on in Settings › Privacy and consent. …".

## Nästa steg

Kevin: K137. Toby: slå ihop main. Deangelo/Kelly: id:na i TILL-ARON #33. Sedan Team ID och A180-listan.

## Concerns

Inga.
