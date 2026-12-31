# App Store Connect: allt som ska klistras in (Kelly (moln), Ke105, 2026-12-01)

**Inget här är inlagt.** Allt görs av Aron i App Store Connect efter hans ja (LANSERINGSPLAN, TILL-ARON #27, #34).
Varje rad säger var texten finns och om något väntar. Engelska är primärt språk (English (U.S.)), svenska är lokalisering.

## 1. Appens information (App Information)
| Fält | Värde | Var | Väntar på |
|---|---|---|---|
| Name | EarMind | README §2 | – |
| Subtitle (en / sv) | Listen to your notes / Lyssna på dina anteckningar | README §2, §2b | – |
| Primary category / Secondary | Education / Productivity | README §2 | – |
| Age rating | Svar enligt README §4 (förslag 13+) | README §4 | **Aron** svarar ärligt i formuläret |
| Content rights | "Does your app contain, show, or access third-party content?" – **Yes** (användarens egna texter, videor och inspelningar; AI-skrivna texter) | – | **Aron** bekräftar |
| Privacy Policy URL | https://earmind.vercel.app/integritet | Ke78 | **Arons ja till Ke78** (TILL-ARON #30), inte publicerad |
| License agreement | Apples standard-EULA | README §2 | – |

## 2. Versionen 1.1.0 (per språk: English (U.S.), Swedish)
| Fält | Var | Väntar på |
|---|---|---|
| Screenshots 6.9" (10 per språk) | `docs/appstore/en/`, `docs/appstore/sv/` (README §1) | att Fables Ke104-ändringar är byggda, sedan tas bilderna om (Ke105) |
| App Preview (video) | `preview-plan.md` (plan, inte inspelad) | valfri; Arons ja |
| Promotional text | README §2 / §2b | – |
| Description | README §2 / §2b | stryk raderna som inte finns i bygget (README §5, kontrolltabellen) |
| Keywords | README §2 / §2b | – |
| Support URL | https://earmind.vercel.app/support (sv: /sv/support) | sidan har ett kontaktformulär (Ke109, D305) som skickar till /feedback (Kevin K136); ingen mejladress visas |
| Marketing URL | https://earmind.vercel.app | – |
| Version / Copyright | 1.1.0 / "2026 EarMind" (D305) | – |
| What's New | visas inte för första versionen (otestat antagande); texten i `whats-new.md` används som TestFlight-text | – |

## 3. App Privacy
Svaren att klicka in: `granskning.md` §2b (engelska som i formuläret). Tracking: No. Ändras inte av D280–D287
(inspelningar och videoljud stannar på telefonen; telefonens modell skickar inget).

## 4. App Review Information
| Fält | Värde | Var | Väntar på |
|---|---|---|---|
| Sign-in required | No (anonymt konto skapas av appen; inget demokonto, inget lösenord, D322) | granskning.md §3 punkt 4 och 5 | – |
| Contact (namn, telefon, e-post) | kontoägarens uppgifter (bara för Apple, syns inte för användare) | – | **Aron**; skrivs bara i App Store Connect, aldrig i repot |
| Notes | punkt 1–13 | granskning.md §3 | punkt 9 (telefonens modell) och 11 (Om en timme) bara om Arons prov på telefon har gått igenom |
| Attachment | skärminspelning av "Om en timme" med låst skärm | granskning.md, punkt 11 | Arons iPhone (D281) |
| Krediter för granskaren | D322: välkomstkrediterna, 6 500 vid ny installation (punkt 4); köp i sandlådan som reserv | granskning.md, punkt 4 och "Före inskickning" | kräver Team ID (TILL-ARON #31); kontrollera 6 500 på en ny installation före inskickning |

## 5. Köp (In-App Purchases)
Produkterna och klicken: TILL-ARON #27 och #33 (paketen, veckokortet och lanseringsveckan). **Aron** lägger in dem och
priserna.

## 6. Export compliance
"Does your app use encryption?" – bara HTTPS från systemet → **No** på egen kryptering (granskning.md §4).

## 7. Före "Submit for Review"
1. Ke78 (integritet och villkor) publicerad efter Arons ja – annars fungerar inte länkarna i beskrivningen.
2. Kontaktformuläret på /support fungerar (Kevin K136, Ke109).
3. Bygget är det som bilderna och texten beskriver (README §5: inget lovas som inte finns).
4. Arons prov på telefon: låst skärm, "Om en timme", telefonens modell (morgonprov-2026-12-01.md).
