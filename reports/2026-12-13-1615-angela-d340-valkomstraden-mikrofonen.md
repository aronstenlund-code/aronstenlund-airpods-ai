# D340 (0): välkomstraden om mikrofonen, på main

Angela Schrute (moln), 2026-12-13 16:15. Uppdrag: Deangelo, D340 punkt 0 (Kelly Ke111 punkt 0, `docs/design/genomgang-1-1.md`).

## Kort

- Raden på välkomstskärmen sa att Säg i AirPods aldrig använder mikrofonen. Det stämmer inte: Säg har **Spela in**.
- Raden är bytt mot Kellys ord, på svenska och engelska. Inget annat är ändrat.
- iOS build 49118847341 grön på grenen `angela/welcome-mikrofon` (262d7dd5). Landat på **main**.
- Inte provat på telefon. Det är en textrad; det som ska ses på telefon är att den får plats (rad 1d nedan).

## Raden

| | Förut | Nu |
|---|---|---|
| sv | … Starta prov och Säg i AirPods använder aldrig mikrofonen. Att fråga högt gör det, när du har sagt ja på nästa skärm. | … Starta prov använder aldrig mikrofonen. Säg i AirPods använder den bara när du trycker Spela in. Att fråga högt gör det, när du har sagt ja på nästa skärm. |
| en | … Start quiz and Say in AirPods never use the microphone. Asking out loud does, after you say yes on the next screen. | … Start quiz never uses the microphone. Say in AirPods uses it only when you tap Record. Asking out loud does, after you say yes on the next screen. |

Början av raden ("Fotona och texten skickas en gång för att göra frågorna och sparas inte.") är oförändrad.

## Ändrade filer

- `Lumen/Features/Onboarding/WelcomeView.swift` rad 76
- `tools/l10n/en.json`, `tools/l10n/compiler.json`, `Lumen/Resources/Localizable.xcstrings`

`tools/l10n/check.py`: 0 fel.

| Påstående | Status |
|---|---|
| Appen bygger och hela sviten går med den nya raden | **verifierat i CI** (iOS build 49118847341 på grenen) |
| Raden finns på engelska | **verifierat i CI** och med `tools/l10n/check.py` |
| Raden får plats på välkomstskärmen på en liten telefon och med stor text | **inte provat**; raden är en mening längre än förut |

## Risker

- Raden är längre. Den har `fixedSize` på höjden och bryts på flera rader, så den klipps inte, men på en liten
  skärm med stor text kan knappen hamna längre ner. Angela Fable eller Toby kan ta en skärmbild.

## Nästa

- D340 punkt 1 och 3 på `next`, sedan punkt 2 (Dela till EarMind).

## Concerns

Inga.
