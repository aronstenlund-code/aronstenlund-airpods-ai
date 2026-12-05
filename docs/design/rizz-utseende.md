# Rizzläget: bara utseendet (Kelly (moln), Ke108, D304, 2026-12-05)

Aron 15:44: ändra bara det som syns, ingen logik. **Namnet Rizz, funktionen och 18+-spärren står kvar.** Röstkommandona,
serverns prompter och Socialt läge ändras inte. Underlag för Angela Schrute (A186).

## 1. Beskrivningen (saklig, inga flörtord)
| Var | Svenska | English |
|---|---|---|
| Raden under namnet (Byt läge / Fler lägen) | Förslag när du lär känna någon | Suggestions when you get to know someone |
| Längre text (sajten, hjälp) | Rizz (18+). Förslag på vad du kan säga när du lär känna någon ny. | Rizz (18+). Suggestions for what to say when you get to know someone new. |
| Granskningsanteckningen | – | se `docs/appstore/granskning.md` §3 punkt 3 |

Ord som inte används om Rizz i appen, på sajten eller i butiken: flört/flirt, charm, wingman, dejt, kärlek, pickup.

## 2. Ikonen
SF Symbol **`quote.bubble`** i stället för `heart`. Systemets egen, samma vikt och färg som de andra lägena
(`questionmark.circle`, `briefcase`, `bubble.left.and.bubble.right`, `graduationcap`). Den säger "något att säga" och
liknar inte Socialt (två bubblor). Inget nytt eget bildmaterial.

## 3. Butiken och skärmbilderna
- **Skärmbilderna (Ke105):** ingen av de nio visar Fler lägen eller Rizz (kontrollerat i README §1; **verified in docs**).
  Så ska det förbli: Rizz tas inte med i nya bilder eller i förhandsvideon.
- **Beskrivningen (README §2/§2b):** nämner inte Rizz. Ändras inte.
- **Sajten:** `/sv` Fler lägen-listan, sista raden: *Rizz (18+). Förslag på vad du kan säga när du lär känna någon ny.*
  `/` (engelska) nämner inte Rizz.
- **Åldersfrågorna (README §4):** omskriven saklig rad; förslaget 13+ står kvar, Aron svarar ärligt i formuläret.
- **Granskningsanteckningen (§3 punkt 3):** ny saklig rad om 18+-frågan, att användaren själv bestämmer vad hen säger och
  att serverns instruktion utesluter press, manipulation och sexuellt innehåll (`answer/rizz.ts`, **verified in docs**).

## 4. Strängarna som ska bytas (A186) – exakt lista
`Lumen/Resources/Localizable.xcstrings` (källspråk sv) och `Lumen/Features/Design/Theme.swift`:

| # | Var | Nu | Ska bli |
|---|---|---|---|
| 1 | `Theme.swift` `tagline`, `case .rizz` och nyckeln i xcstrings | `"Flörtig wingman"` (en *Flirty wingman*) | ny nyckel `"Förslag när du lär känna någon"` (en *Suggestions when you get to know someone*); den gamla nyckeln tas bort ur xcstrings |
| 2 | `Theme.swift` `symbol`, `case .rizz` | `"heart"` | `"quote.bubble"` |

**Står kvar oförändrade** (sakliga redan, eller 18+-spärren): `Rizz`, `Rizzläge` (*Rizz mode*), `Rizzläge (18+)`,
`Rizz är för 18 år och äldre`, `Jag är 18 år eller äldre` / `I am 18 or older`,
`Rizzläge is only for people aged 18 or older`, `Set up Rizzläge`, `Rizzläge and Socialt läge`, röstprofiltexten
("Rizzläge vet vem som pratar"), startskärmens text och fält (delas med Socialt).

**Rörs inte (D304: röstkommandon):** `Ge mig lite rizz`, `Flirtigare` (titlarna är samma ord som man säger, och
syns i listan Röstkommandon i Inställningar), `Kaxigare`, `Mindre cringe`, de talade fraserna och `spokenKeyterms`.
Ingen identifierare, lagringsnyckel (`mode.rizz…`) eller kodkommentar ändras.

## 5. Not till Deangelo
`Flirtigare` syns som text i Inställningar › Röstkommandon (alla kommandon listas där). Det är ett röstkommando, så
jag har lämnat det enligt D304. Vill ni att inget flörtord syns alls är det enklaste att låta raden stå men byta den
synliga titeln till *Mer personlig* medan frasen "flirtigare" fortsätter att fungera; det är en ny sträng men ingen
logik. Ert beslut; inte med i A186.
