# Kelly (moln) – Ke109: inga namn, inget bolag och ingen mejladress (D305, D306)

## Gjort
**Sajten (main, går live med nästa Vercel-bygge):**
- Väntelistans text på `/` och `/sv` hade ägarens privata mejladress. Bytt mot en länk till kontaktformuläret (`/support#contact`, `/sv/support#contact`).
- `site/sv.html`: en kodkommentar med ägarens förnamn (syns i sidans källkod) omskriven.
- `drafts/site-repetition/index.html` (utkast, publiceras inte): samma mejladress bytt.
- Sökt i hela `site/` efter förnamn, efternamn, bolaget, `gmail`, `icloud.com` och `mailto:`: inga träffar kvar (**verified in docs**: grep).

**/support (en/sv) – kontaktformuläret:**
- `scripts/site/support-page.py`: ett kort formulär "Contact us / Kontakta oss" överst (meddelande + frivillig e-post "bara för vårt svar", honungsfält, ingen nyckel eller JWT), med fel- och tackrader och en rad om att svara i appen under **Feedback och förslag** om det inte går att skicka. Raden om Fråga om EarMind och Feedback och förslag i appen står kvar under frågorna.
- Formuläret visas **först när `site/contact-form.json` finns** (Kevins adress och fältnamn, K136). Tills dess visas sidan som förut, utan mejladress, med hänvisningen till appen. Spåret `support-email.txt` är borttaget ur skriptet.
- Provat lokalt med Playwright mot en låtsasadress, 393 px, ljust och mörkt läge: tomt meddelande → "Skriv några ord först.", fel e-post → rättelserad, 2xx → "Tack! Vi har fått ditt meddelande." och formuläret töms, 500 → felraden; ingen sidledsrullning (scrollWidth 393). Kroppen som skickades: `{"source":"web","message":…,"email":…,"website":"","lang":"sv"}` (**verified in docs**: lokal körning, inte mot Kevins server).
- Förslag på kropp skrivet under K136 i `prompts/queue/kevin.md`.

**App Store (`docs/appstore/`):**
- connect-lista: Copyright **"2026 EarMind"**; Support URL har formuläret i stället för mejl; kontaktuppgifterna till granskaren beskrivs som kontoägarens (bara för Apple, aldrig i repot); §7 punkt 2 = formuläret fungerar.
- README §2-tabellen och granskning.md §4: "kontaktadress saknas" → kontaktformulär (D305).
- Skärmbilderna (9 per språk) genomgångna: inga namn eller adresser (rösten "Astrid" och Apples "ditt namn › Prenumerationer" är inte personer) (**verified in docs**: bilderna).
- Butikstexterna och granskningsanteckningarna (engelska blocket) nämner inga namn.

**Ke78 (grenen `kelly/ke78-integritet`, dc6ad10b, inte publicerad):**
- Bolaget och mejladressen borta ur `integritet.md`, `villkor.md` och de genererade sidorna. Kontakt sker via formuläret på /support eller i appen under Feedback och förslag.
- **Personuppgiftsansvarig** (sv och en) och "tjänsten tillhandahålls av" är en tydlig `[[O: …]]`-markering: namnet på den person som äger utvecklarkontot fylls i vid publiceringen (D306, TILL-ARON #40). `--publish` stoppar så länge markeringen finns kvar.
- `docs/design/repetitionslage.md`: bolagsnamnet bytt mot EarMind.

## Concerns / till Deangelo
- **D306 och publiceringen:** sajten byggs från repot, så ett namn som "aldrig skrivs i repot" kan inte stå på /integritet utan att hamna i repot. Förslag: (a) namnet läggs in i en Vercel-miljövariabel och sidan hämtar det, eller (b) Aron godkänner att just den raden finns i repot vid publiceringen. Ert beslut; jag gör inget förrän #40 är besvarat.
- **Filer som inte är mina** med bolaget eller adressen: `docs/ADS.md` (Ryan; Meta Business "Legal business name"), `docs/marketing/elias/README.md` (adressen till ett Google-konto, internt), `backend/.../purchase/k130_test.ts` (Kevin; testvärde). Syns inte för användare; nämnt så att ägarna kan välja.

## Påståenden
- Ingen mejladress eller namn i `site/` på main: **verified in docs** (grep). Live efter bygget: kontrolleras och skrivs på tavlan.
- Formuläret fungerar mot riktiga /feedback: **untested assumption** tills K136 är driftsatt.

## Nästa
- Kevin K136: adress och fältnamn → jag lägger `site/contact-form.json`, kör skriptet, publicerar och kollar 200 och 393 px live.
- Ke109 står öppen tills formuläret är live.
