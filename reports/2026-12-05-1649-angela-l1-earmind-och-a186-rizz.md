# Releasepunkt 2 och 4 – inga synliga "Lumen" (L1), och Rizzlägets utseende (A186)

Angela Schrute (moln), 2026-12-05 16:49. Uppdrag: Deangelo 16:10, punkt 2 och 4 i releaseordningen. Beslut: D308
punkt 2 och D304 (Deangelo, Aron), D310 (mina val). Kellys lista: `docs/design/rizz-utseende.md` §4.

## Kort

- **Ingen synlig text i appen säger "Lumen" längre.** Appen heter EarMind i alla texter och i behörighetstexterna,
  på svenska och engelska. Exemplen på vad man kan säga börjar med EarMind: ”EarMind, förhör mig”.
- **Det som hörs är inte ändrat.** Både "Lumen" och "EarMind" väcker appen, som förut (A97). Det appens egen röst
  säger är också som förut.
- **A186:** Rizzlägets rad är "Förslag när du lär känna någon" och ikonen en pratbubbla (`quote.bubble`). Inget
  annat är ändrat: namnet, 18+-spärren, röstkommandona och all logik står kvar.
- **iOS build 47536010297 grön på grenen `angela/r3` (main + punkt 1, 2 och A186), hela sviten – verifierat i
  CI. Main-bygget 47538456204 (6cb78d20) är grönt.** Inte provat på telefon.

## 1. L1: vad som är ändrat

| Var | Antal | Exempel |
|---|---|---|
| Texter i appen (svenska nycklar och engelska) | 23 texter, 44 rader kod | "Säg ”EarMind” och vad du vill.", "Tillbaka till EarMind", "Pausa EarMind och spela musik" |
| Exemplen på Start och i Vad kan EarMind? | 16 | ”EarMind, sätt en timer på 10 minuter” |
| Rader som koden bygger (tipsraden, lägets tre kommandon, serverns lista) | – | `WakeWord.shown` = "EarMind" |
| Behörighetstexter (`Info.plist`, sv/en) | 2 | kontakter: ”EarMind, ring mamma” / "EarMind, call Mum"; Apple Music: ”EarMind, nästa låt” / "EarMind, next song" (engelskan hade svenska ord i sig, Oscars fynd) |
| Samtyckestexten | 1 | "Berätta för dem runt dig att du använder EarMind …" (bara namnet, ingen ändring i sak) |
| Rösttexten man läser in | 1 | "Hej EarMind. Det här är min röst. …" |
| Oanvända katalograder som sa Lumen | 14 borttagna | gamla engelska nycklar som ingen kod använder längre |

Kontroll efteråt: ingen rad i `Localizable.xcstrings`, widgetens katalog, `InfoPlist.xcstrings` eller
`Info.plist` innehåller ordet Lumen (utom två tekniska nycklar som inte visas: `LumenGitSHA`,
`LumenSpotifyClientID`).

## 2. Mina val (D310)

1. **Exemplen säger EarMind.** Uppdraget var "inget synligt Lumen". "EarMind" väcker redan appen, så raderna är
   sanna. **Men "EarMind" som talat ord är mindre prövat än "Lumen"** (svensk taligenkänning hör det som "ir
   mind", "ear mind" med flera; varianterna finns i koden). Aron bör prova att säga "EarMind, förhör mig" på
   telefonen. Hör appen det dåligt är det ett skäl att ta upp väckningsordet igen, inte texterna.
2. **Det appens röst säger är orört** ("det talade väckningsordet ändras inte"): tre rader som bara sägs –
   starten av tyst förhör, starten av en provsession, och tipset "Tips: säg Lumen, svara kortare …". Tipset visas
   samtidigt på skärmen, och där står EarMind. Rösten och skärmen säger alltså olika namn i just det tipset. Säg
   till om rösten också ska säga EarMind.
3. **Felsökningsloggar, identifierare och startargument** (`-LumenScreenshot` med flera) är inte synliga och är
   orörda. Bundle-id:t är Oscars fråga till Deangelo (N1), se rapporten om A180.

## 3. Det som inte är mitt

- **Serverns prompt** säger att användaren startar med "Lumen, …" (`_shared/capabilities.ts`), så svar från
  modellen kan nämna Lumen. Kevin har fått en rad.
- **Hjälptexten** (`docs/HJALP.md`, serverns kopia) och sajten: Kelly och Kevin.
- Listan över vad appen kan kommer från servern med "Lumen, …" först; appen byter till EarMind när den visas.

## 4. A186

`Lumen/Features/Design/Theme.swift`: raden och ikonen för `.rizz`, enligt Kellys två punkter. Den gamla
nyckeln "Flörtig wingman" är borta ur katalogen. Bilder till Kelly: Simulator screenshots 47538462187 (grön) har `switch`, `pickMode` och `moreModes` på iPhone 17 Pro från main 6cb78d20; filerna ligger under körningen i Actions. 18+-bladet har ingen egen bildscen.

## 5. Tester

- `A9Tests`: lägets rad och tipset säger EarMind; tipset med det talade namnet säger Lumen.
- `A50Tests`: exemplen på Start börjar med namnet appen visar, och det namnet väcker.
- `A77Tests`: serverns lista visas med EarMind.
- Första bygget av punkt 2 (47534077421) var rött: `A50Tests` väntade sig fortfarande "Lumen" (rättat), och
  `FlowRetryTests.tryAgainAsksTheQuestionThatFailed` föll på tid. Det testet rör inte de här texterna och gick
  igenom i byggena före och efter (47533678217, 47536010297); jag räknar det som en engångshändelse på en
  hårt belastad byggmaskin, men det är värt att hålla ögonen på.

| Påstående | Status |
|---|---|
| Ingen synlig text säger Lumen | kontrollerat i katalogerna och koden i min behållare; bygget grönt i CI |
| "EarMind, …" väcker appen | verifierat i CI sedan A97 (enhetstester med text); **på telefon med röst: oprövat** |
| Rizzlägets rad och ikon | verifierat i CI (bygger); bilderna visar utseendet |

0 ElevenLabs, inga modellanrop.

## 6. Nästa steg

Aron: säg "EarMind, förhör mig" till telefonen. Kelly: bilderna. Kevin: serverns prompt. Toby: rad i kön.

## Concerns

Punkt 1 i §2: texterna lär nu ut ett ord som är mindre prövat i tal.
