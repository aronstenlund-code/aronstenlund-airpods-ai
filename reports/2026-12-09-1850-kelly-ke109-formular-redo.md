# Kelly (moln) – Ke109 del 2: formuläret redo, väntar på "live" (2026-12-09)

## Vad som gjordes
- Kevins K136-rad (kelly.md under Ke109, 18:55): egen funktion `/contact`, fälten `message`, `email`, `website` (honungsfält), `lang`, `source`. Inte live: deploy och migration stoppas av en ogiltig `SUPABASE_ACCESS_TOKEN` (Aron byter). Kevin: "publicera först när jag skriver live".
- `scripts/site/support-page.py` (main, 7b1b90c6): minst 5 tecken (som servern), felkoderna `message_too_short` och `invalid_email` ger våra egna rader, 429 ger en egen rad ("Du har skickat flera meddelanden på kort tid. Försök igen om en timme." / "You've sent several messages in a short time. Try again in an hour."), allt annat den vanliga felraden med hänvisning till Feedback och förslag i appen. Utan `site/contact-form.json` blir sidorna som i dag (bygget gav ingen ändring på main).
- Grenen `kelly/ke109-formular`: `site/contact-form.json` med Kevins adress och de byggda /support-sidorna (sv/en). Slås ihop med main när Kevin skriver "live".

## Test
Lokalt med Playwright, 393 px, Kevins svar spelade upp (200, 400 invalid_email, 429, 503), sv/en, ljust/mörkt: rätt rad i varje fall, kroppen `{"source":"web","message":…,"email":…,"website":"","lang":"sv"|"en"}`, ingen sidoskroll. *Verifierat lokalt mot simulerade svar; servern är inte prövad (inte live).*

## Kvar
När Kevin skriver "live": slå ihop grenen med main, kör `kelly-site-check.yml`, kontrollera 200 och 393 px på /support och /sv/support, och be Kevin se att en provpost från sidan syns i feedback-admin (`?type=contact`).
