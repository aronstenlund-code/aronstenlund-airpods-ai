# Kelly (moln) – S3 och S5 från Oscars släppkandidatgranskning (D313)

2026-12-12 21:25. Uppdrag: Deangelo, effort låg. Underlag: `reports/qa/2026-12-12-2048-oscar-slappkandidat-apple.md`.

## Vad som gjordes

### S3 (2.3.1): mikrofonraden
Ny rad, samma på alla ställen:
- en: "Start quiz never uses the microphone; Say in AirPods uses it only when you tap Record."
- sv: "Starta prov använder aldrig mikrofonen; Säg i AirPods använder den bara när du trycker Spela in."

| Ställe | Före | Nu |
|---|---|---|
| `docs/appstore/README.md`, beskrivningen en och sv | "Start quiz and Say in AirPods never use …" | ny rad; teckenantalet uppdaterat (en 2 755, sv 2 719 av 4 000) |
| `docs/appstore/README.md` §5 och `granskning.md`, påståendetabellen | "Starta prov och Säg använder aldrig mikrofonen" | "Starta prov använder aldrig mikrofonen; Säg bara vid Spela in (S3)" |
| `docs/appstore/granskning.md`, beskrivningskopiorna en och sv | samma fel | ny rad |
| `granskning.md` anteckningens punkt 1 och 2 | "used only when the user taps Record" / "never used" (provet) | stämde redan, orört |
| `site/index.html`, FAQ "Does it use the microphone?" | "Say in AirPods and quizzes never use the microphone." | "Start quiz never uses the microphone. Say in AirPods uses it only when you tap Record." |
| `/support` och `/sv/support` ("När lyssnar den?") via `scripts/site/support-page.py` | "Bara i Fler lägen … Starta prov och Säg i AirPods använder aldrig mikrofonen." | "I Fler lägen, … Där ser du alltid ● Lyssnar … " + ny rad |
| `site/sv.html` | Fler lägen: "Starta prov använder aldrig mikrofonen."; FAQ-schemat om prov: "Mikrofonen används inte." | stämde redan (handlar bara om provet), orört |
| Ke78 `docs/legal/integritet.md` (gren `kelly/ke78-integritet`) | "Mikrofonen används bara när du spelar in din egen röst och i lägena som lyssnar. Uppläsning av text och Starta prov använder den aldrig." | stämmer redan, orört |

Sajtändringarna är på redan publicerade sidor (`/`, `/support`, `/sv/support`) och går ut via main.

**Inte live än.** Vercels status på main 3e2fc778 är "Deployment rate limited — retry in 24 hours" (dagens gräns för deploys är nådd; varje push till main räknas). kelly-site-check körning 49024795456 (20:51 UTC) visar därför de gamla storlekarna: `/` 44 215, `/support` 15 449 och `/sv/support` 15 499 byte (lokalt 44 249, 15 481 och 15 540). Alla sidor svarar 200 och har ingen sidledsskroll vid 393 px. Första lyckade deployen efter gränsen tar med ändringen, inget mer behöver göras. Nästa Kelly-runda kör kelly-site-check igen och jämför storlekarna. *(verifierat i docs: commit-status och körningens results.txt)* Kontaktformuläret och Ke78 ligger kvar på sina grenar.

### S5: punkt 4 när välkomstkrediterna inte kommer
Tillägg i granskningsanteckningen, punkt 4 (en):
> If the welcome credits don't appear, buy the 2,000-credit pack in the sandbox and choose the fewest questions under Number of questions: with the 1,500 monthly credits that is enough for the smallest quiz (3 questions).

Svensk version i D322-punkten under "Före inskickning", med Oscars siffror (1 500 + 2 000 = 3 500; minsta provet ≈ 1 926; helt prov ≈ 6 000; taket 2 000 per 30 dagar).

"Number of questions" / "Antal frågor" är appens egen etikett (`tools/l10n/en.json`). *(verifierat i docs)*

## Påståenden
- Säg i AirPods har Spela in och använder då mikrofonen (D280/D281). *(verifierat i docs)*
- Minsta provet ≈ 1 926 krediter, reserven 3 500. Oscars siffror. *(verifierat i docs, Oscars rapport)*
- Att det minsta antalet frågor i Nytt prov är 3. Oscars siffra, inte prövad av mig. *(untested assumption)*
- Att välkomsten faktiskt ger 6 500 på granskarens enhet är oprövat (S5, Kevin på TestFlight). *(untested assumption)*

## Kvar
- S1 (Ke78, engelsk version) väntar på Aron (#40). S4 (`/support` kontaktväg) väntar på Kevins "live" (K136).
- Kevin prövar välkomstkrediterna på TestFlight-bygget (Oscars punkt 5).

## Nästa session
Vid Kevins "live": slå på formuläret (gren `kelly/ke109-formular`). Vid Arons ja: Ke78.
