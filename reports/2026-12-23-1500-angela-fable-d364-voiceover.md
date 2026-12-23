# D364: VoiceOver och Dynamic Type på 1.1-skärmarna (Angela Fable, moln)

Gren `fable/next-a11y` från `next` 6b5c182. Commit 5b37cee (D364) + merge 05d51be (vändkortens 598308d och 0e801a2 från `fable/next-vandkort`). Ljudlogiken orörd.

## Vad som gjordes

En genomläsning av koden för alla 1.1-skärmar (Välkommen, Start, Säg, spelaren, bandet, Dela, Fler sätt, vändkorten), varje fynd kontrollerat i koden före rättning.

**Spelaren (`ReadingViews.swift`)**
- `FollowingTextView.accessibilityActivate()` svarar `true`: dubbeltryck med VoiceOver på texten startar inte längre läsning från den mening som råkar stå mitt på skärmen.
- Textens etikett (aktuell mening) och åtgärderna "Nästa mening"/"Förra meningen" sitter nu direkt på texten, inte på knappen "Till meningen" som ligger över den.
- Platsraden ("Mening 12 av 40 …") radbryts vid största text i stället för att klippas (`lineLimit(1)` bara på den inre raden, `fixedSize(vertical)` utanför).
- Spelarens knappar har fast storlek; långtryck visar dem stort (`accessibilityShowsLargeContentViewer`), också Göm-knappen.

**Säg och Start (`SayViews.swift`, `SayStartViews.swift`)**
- Snurran i huvudknappen är tyst för VoiceOver (knappens etikett säger redan vad som händer).
- "Senaste" är rubrik.
- Kapslarna under Senaste går att trycka på inom 44 punkter (ser fortfarande 34 ut).
- VoiceOver säger "Spelar i AirPods" / "Spelar inte" när texten börjar och slutar spela på kortet, eftersom knappen man stod på försvinner.
- VoiceOver säger "Tillagt" när en inspelning eller video läggs till.

**Rösterna (`SayVoiceViews.swift`)**
- Vald röst får egenskapen *vald* i stället för att läsa ordet "Vald"; bocken är tyst. Strängen "Vald" borttagen ur l10n.
- Vid största text läses rösten och dess beskrivning som en knapp.

**Bandet (`SayBandViews.swift`)**
- Varje klipps namn och längd läses som ett stopp.
- Snurran i spelknappen är tyst. Kortets rubrik är rubrik.

**Redan bra, inget att ändra:** Välkommen, Fler sätt, vändkortens VoiceOver (id:n och etiketter från D362).

**Vändkorten vid största text (från `fable/next-vandkort`, Kellys §23/§23b):** se tillägget i `reports/2026-12-23-1240-angela-fable-n6-vandkort.md`.

## Inte gjort

- **Dela-förlängningen vid största text** (`LumenShare/ShareViewController.swift:80–98`): kortet har ingen rullning och kan klippas på liten iPhone, och "Lägger det i EarMind" postar ingen `layoutChanged`. Det är Angela Schrutes kod (D340) → rad i hennes kö.
- **Spelarens topprad:** VoiceOver läser titeln före Göm och Stoppa. Lämnat: titeln först är rimlig ordning och flytten skulle röra spelarens layout.
- Rubrikens kapade "V" på Start (22 dec) väntar fortfarande på Xcode.

## Testresultat

- iOS build 51340868436 (05d51be): **grön** (enhetsbygge med varningar som fel + LumenTests) — **verified in CI**.
- l10n `check.py`: 0 fel — **verified in CI/lokalt**.
- Bilder iPhone 17 Pro, största text (`accessibility-extra-extra-extra-large`), sv/en, ljus/mörk, alla 1.1-scener: gren `fable/screens-a11y-ax`. Standardstorlek: `fable/screens-a11y-std`. Se "Bildgranskning" nedan.
- VoiceOver på riktig enhet: **untested assumption** (dubbeltrycket i spelaren, uppläsningarna "Spelar i AirPods"/"Tillagt", vald-egenskapen, bandets rader). Ingen iPhone i molnet → Tobys kö.

## Bildgranskning

**Största text** (run 51351889095, commit 05d51be, iPhone 17 Pro, `accessibility-extra-extra-extra-large`, sv/en, ljust/mörkt, 19 scener; gren `fable/screens-a11y-ax`) — **verified in picture, simulator**:
- Spelaren: platsraden radbryts ("Mening 2 av 2 · Varv 3 / 7:04 kvar"), inget klipps; titeln kortas med … före Stoppa (avsiktligt).
- Vändkorten: sammanfattningens knappar ligger på egen bakgrund under listan, kortknapparna har tak, raden Vändkort utan ikonruta. Svaret som går under kortets kant rullar (kortet är en ScrollView).
- Start, Säg, tangentbordet, Fler sätt, Spela in, delat, rösterna och bandet: radbryts eller rullar; kapslarna under Senaste rullar i sidled.
- **Fel hittat:** engelska slutrubriken "End of the te…" kapades. Rättat i 5057273 (rubriken radbryts); iOS build 51377082109 grön (verified in CI), i `next`. Ny bild (run 51390457272, commit 73b870e, gren `fable/screens-a11y-end`): "End of / the text" på två rader, sv och en, ljust och mörkt — **verified in picture, simulator**.

**Standardstorlek** (run 51355140020, commit 05d51be, iPhone 17 Pro, sv/en, ljust/mörkt; gren `fable/screens-a11y-std`) — **verified in picture, simulator**: vändkortens bak, slut och tomt läge (Klar i botten, grå Inte än), Start, bandet (namn och längd på en rad) och rösterna (bock vid vald) ser ut som förut; inget nytt fel. Kvar sedan 22 dec: rubrikens kapade "V" på Start, väntar på Xcode.

## Farhågor

Inga nya. Inget av detta döljer appen; lyssningsindikatorn och samtyckesskärmen är orörda.

## Nästa session

- Kelly: granska `fable/screens-a11y-ax` och `-std`.
- Toby: VoiceOver på enhet enligt raden i hans kö.
- Angela Schrute: Dela-förlängningen vid största text.
