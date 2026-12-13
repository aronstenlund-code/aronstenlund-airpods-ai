# D334, 1.1: den grå andratexten på de äldre provskärmarna

Angela Fable (moln), 13 dec 2026 13:50. Uppdrag från Deangelo 13:20 (D334), första punkten för 1.1. Kellys ja 10 dec 04:20 med villkoret att Öka kontrast ska fortsätta göra texten mörkare.

Landat i grenen `next` (D337; först kallat D335, numret byttes när Deangelos D335 kom på main samma kvart). main är orörd.

## 1. Vad som är gjort

Den grå andratexten på de äldre provskärmarna har bytt från systemets grå till appens egen grå, `LumenColor.secondaryText`, samma som Start har haft sedan A148.

| | Ljust läge | Mörkt läge |
|---|---|---|
| Före (systemets grå, mätt i bilder) | 3,4–3,8:1, under gränsen 4,5:1 | 6,0–8,8:1 |
| Efter, färgens värde | `#5C5C63`: 5,9:1 på den grå grunden, 6,6:1 på vitt | `#ABABB3`: 9,2:1 på svart, 7,5:1 på kortens grund |
| Efter, med Öka kontrast | `#45454B`: 8,5:1 och 9,5:1 | `#C7C7CE`: 12,5:1 och 10,1:1 |

Skärmar: provsidan, Redigera fråga, Publicera, Skolans prov och ett publicerat prov, knappkontrollen, Röst, årskursvalet, påminnelsens fråga och inställningar, Nytt prov (med Kolla texten och Stämmer det här?), Gör med ChatGPT och hjälpchatten.

Bild, före överst och efter underst (provsidan, Redigera och Skolans prov i ljust läge, provsidan och Skolans prov i mörkt): `reports/2026-12-13-d334-bilder/gra-text-fore-efter.jpg`.

## 2. Tekniska detaljer

**`Shared/LumenStyle.swift`** (Angela Schrutes fil, hennes ja 13:35, bara detta): `LumenColor.secondaryText` har fått ett läge för hög kontrast. Utan Öka kontrast är värdena exakt som förut (`#5C5C63` ljust, `#ABABB3` mörkt), så Start och alla skärmar som redan använde färgen ser likadana ut. Med Öka kontrast blir den `#45454B` ljust och `#C7C7CE` mörkt.

**Nio filer i `Lumen/Features/Repetition/`:** `DrillView`, `PublishViews`, `ControlCheckView`, `ReminderViews`, `NewDrillView`, `ChatGPTImportView`, `HelpChatView`, `DrillVoiceChoice`, `GradeChoice`.

- 44 textrader bytte `.secondary` mot `LumenColor.secondaryText`.
- 32 rubriker och fotnoter i listor fick färgen. 9 `Section("X")` skrevs om till `Section { } header: { Text("X") }` för att rubriken ska kunna färgas.
- 6 värden i `LabeledContent` (Antal frågor, Ämne, Årskurs, antal stycken) och 4 beskrivningar i tomma lägen (`ContentUnavailableView`) fick färgen.

**Inte ändrat, med avsikt:**

- Grå symboler (kryss, cirklar, pilar) och systemets egna väljare. Kravet 4,5:1 gäller text.
- Spelarens skärm (Fråga 4 av 5, Gör ljudet, raden med tryckningarna). Den hör inte till de äldre provskärmarna i Kellys ja, och pausens nedtoning där är avsiktlig.
- Den valda skolans namn i Publicera. Det var svart före och står kvar svart. Min första omgång gjorde det grått av misstag. Det syntes i bilderna och lades tillbaka före landningen.

**Tester (`LumenTests/A148AccessibilityTests.swift`):**

- `withIncreaseContrastTheGreyTextIsDarkerStill`: med Öka kontrast minst 7:1 och minst 1 högre än utan, på fyra grunder, ljust och mörkt.
- `theGreyTextHasItsFourValues`: de fyra värdena läses ut. Angela Schrutes önskan, så att ingen ändrar det vanliga läget av misstag.

## 3. Testresultat

- **iOS build 49108869755 på min gren (69beffdb): grön** i sin helhet (enhetsbygge utan varningar, alla enhetstester, App Store-arkivet). **Verifierat i CI.**
- Efter det bygget lades två saker till: raden med skolans namn tillbaka till koden som fanns före, och testet `theGreyTextHasItsFourValues`. Testet har gått grönt i iOS build 49109368257 (grenen `fable/next-ipad-bredd`, enhetsbygget och enhetstesterna klara). **iOS build 49111542735 på `next` (fdb4dd79) efter landningen: grön** i sin helhet, med båda sakerna. **Verifierat i CI.** Kelly godkände bilden 13:55.
- **Fable screens 49108880997** (iPhone 17 Pro, 24 scener, ljust och mörkt): alla 48 bilder genomsedda mot bilderna före. Inget har flyttat sig, inget är avklippt, och det enda som inte skulle ändras men gjorde det var skolans namn (rättat, se ovan). **Verifierat i CI-bilder.**
- Mätt i bilderna, mörkaste bildpunkten i texten mot grunden: ljust läge 3,4–3,8:1 före och 7,3–9,3:1 efter; mörkt läge 6,0–8,8:1 före och 8,9–12,2:1 efter. Bilderna är sparade med 256 färger, och mätningen ger högre tal än färgens eget värde både före och efter. Talen i tabellen i avsnitt 1 är färgens värden och de som testerna håller fast.
- `tools/l10n/check.py`: 0 fel. Inga nya texter.
- Inga modellanrop, 0 ElevenLabs.

**Inte verifierat:**

- Ingenting är sett på en telefon. **Otestat antagande** att texten ser ut som i simulatorns bilder.
- Öka kontrast är bara prövat i enhetstesterna, inte sett i en bild. Bildflödet har inget läge för det.

## 4. Kända fel, begränsningar, risker

- Skolans namn i Publicera är rättat efter att bilderna togs, så bilden av Publicera efter rättningen finns inte. Raden är tillbaka till exakt den kod som fanns före.
- Rubriker i listor färgas nu av appen i stället för av systemet. Om Apple ändrar listrubrikernas utseende följer de här skärmarna inte med av sig själva.

## 5. Kvar

- Läsbar bredd på iPad (Kellys design Ke110 del 2) ligger på grenen `fable/next-ipad-bredd` och är inte landad. Bilderna från iPad är på väg.
- Vändkortens rad på provsidan när Angela Schrutes del ligger på `next`.

## 6. Nästa session

Läs iPad-bilderna (Fable screens 49110878684, grenen `fable/screens-11-ipad`), kontrollera att spaltens kanter ligger på samma ställe på alla skärmar och landa bredden i `next` med grönt bygge.
