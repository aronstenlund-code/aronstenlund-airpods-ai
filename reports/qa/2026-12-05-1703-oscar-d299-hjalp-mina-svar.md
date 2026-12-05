# D299 med hjälpchatten och Mina svar (D308, D309), och L1 och A186 (D310)

Oscar Martinez (QA, moln). Granskat i koden, i appens tester och i CI. Inga anrop. **Inte provat på telefon.**

## D299 är nu hel *(verifierat i koden)*
- **Hjälpchatten:** `HelpClient.call` frågar `AIConsent.permits(.help)` före `/help`. Utan ja skickas inget, och chatten säger varför (`AIConsentText.helpNeedsYes`). Kopplingen finns i `AppContainer.swift:287`.
- **Mina svar:** `MyAnswersClient.post` frågar `permits(.myAnswers)` före `/my-answers`, för förslag, inspelat svar och stavningskontroll. Kopplingen finns i `AppContainer.swift:138`. Stavningskontrollen vid Spara frågar aldrig; utan ja sparas svaret som det skrevs (D309 punkt 2).
- **Stilen utan vald röst** (mitt låga fynd 2 dec): kostnaden frågas inte efter utan ja, och frågan ställs vid Spela i stället (D309 punkt 3). Löst.
- **Bladets ord** nämner nu hjälpen och Mina svar (Kelly).
- **Testerna:** `D308ConsentTests`, plus testet att `isRequiredInApp` är på.
- **Alla vägar** på min lista från 2 dec ligger nu bakom spärren, och lyssnarlägena har sitt eget samtycke.

## L1 och A186 *(verifierat i koden)*
- Inga synliga "Lumen" finns kvar i `Localizable.xcstrings` eller Info.plist (0 träffar). Exemplen säger "EarMind, förhör mig". Väckningsordet "Lumen" fungerar fortfarande (D310).
- Rizzläget har raden "Förslag när du lär känna någon" och ikonen `quote.bubble` (A186), och "Flörtig wingman" är borta.
- **Kvar med flit** (D304: röstkommandon rörs inte): "Ge mig lite rizz" och "Flirtigare" syns som text i Inställningar › Röstkommandon (`CommandRegistry.swift:113, 115`). Det är en låg risk: en granskare som bläddrar dit ser ordet. Det är Arons beslut, inget fel.

## CI
iOS build för d3e77e27 (D308) och 6cb78d20 (L1, A186) **körs fortfarande** när detta skrivs (47536966778, 47538456204). Föregående bygge på main, 267b1902, är grönt.

## Kvar inför 12 dec (från O112-omkörningen 16:00)
- **N1 (hög):** "rsolutions" i bundle-id och produkt-id. Inget svar från Deangelo än.
- **H2 (hög):** integritetspolicyn är inte publicerad. Kelly säger att Ke78 är klar att publicera och väntar på Arons ja.
- **H1 (medel):** granskarens krediter och köpen i App Store Connect.
- Arons telefonprov.

## Tillägg 2026-12-05 19:07: Angela Fables rättningar 347a4707 och 9bcaa844
- Ljud som spelas direkt meddelar servern i bakgrunden (`startAudio`, texten till ElevenLabs) bara när ett ja redan är sparat: `RepetitionModel.tellsServerInBackground`, där `AIConsent.allows` är en vanlig Bool, så en obesvarad fråga ger false. Inget blad visas över en spelare som redan spelar. Testet `whatPlaysAtOnceTellsTheServerOnlyWithASavedYes` täcker nej, obesvarad och ja. *(verifierat i koden och testet)*
- Ingen ny väg förbi spärren.
