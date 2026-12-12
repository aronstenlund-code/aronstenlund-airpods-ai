# A188: App Store-bygget efter D319 – Diagnostik, Spotify och rösten

Angela Schrute (moln), 2026-12-12 14:50. Uppdrag: A188 (Deangelo 13:30). Beslut: D319 (Deangelo), D321 (mina val).

## Kort

- **Diagnostik under Avancerat** finns bara i test- och TestFlight-bygget. App Store-bygget har inga rader dit.
- **"Spotify – Kommer snart"** visas inte i App Store-bygget, och `spotify` och `lumen-spotify` är borta ur
  Info.plist.
- **Rösten säger EarMind** i de tre talade raderna.
- **Siri och band som kostar krediter:** inget ändrat, valet från A181 gäller (D296).
- **iOS build 48978237042 grön på grenen `angela/a188` (394bd79f), hela sviten.** Bygget kontrollerar också
  själva App Store-bygget (se §3). Inget är provat på telefon.

## 1. Vad som ändrades

| Punkt i D319 | Förut | Nu |
|---|---|---|
| (1) Diagnostik | Avsnittet "Diagnostik" under Avancerat fanns i alla byggen, med rå transkription och råa fel | Kompileras bara i Debug och Beta (`LUMEN_TESTMODE`). App Store-bygget har inte raderna |
| (4) Raden i "Vad kan EarMind?" | "Spotify – Kommer snart" i alla byggen | Rader som säger "Kommer snart" listas bara för testare (`LumenCapability.listed`) |
| (4) Info.plist | `lumen-spotify` som URL-schema, `spotify` som frågeschema | Bara `earmind` kvar som URL-schema; inga frågescheman alls |
| (5) Rösten | "Säg Lumen, sluta …", "Säg Lumen, uppgift ett …", "Tips: säg Lumen, …" | Samma rader med EarMind (`WakeWord.shown`) |

Igenkänningen är orörd: både "Lumen" och "EarMind" väcker appen, som förut.

## 2. Mina val (D321)

1. **Spotify-kopplingen görs bara när schemat finns.** Utan `lumen-spotify` kan Spotify inte lämna tillbaka till
   appen. Därför skapas kopplingen inte alls nu (`MusicRemote.takesSpotifyRedirect`), så ingen knapp "Koppla
   Spotify" kan öppna Spotify och bli hängande. Läggs schemat tillbaka kommer kopplingen tillbaka.
2. **Sidan Röstkommandon säger inget om Spotify i App Store-bygget.** Där stod "Spotify: inte aktiverat i den här
   versionen (Client ID saknas)." Raden visas nu bara för testare. Fotnoten lovar inte längre en koppling som inte
   finns: *"Nästa låt" och "förra låten" byter låt i Apple Music. Annars: tryck två gånger på AirPods.* Orden är
   mina; Kelly får en rad.
   **Tillägg 14:52:** Kelly har skrivit om fotnoten, och hennes ord ligger på main: *”Nästa låt” och ”förra låten”
   byter låt i Apple Music. Två tryck på AirPods ger också nästa låt.* På engelska citeras de engelska kommandona.
3. **"Spela lugn pluggmusik" fungerar som förut.** Appen frågade först om Spotify var installerat, och det kräver
   frågeschemat. Nu försöker den öppna Spotify direkt, och webblänken tar över om det inte går. Raden "Öppna musik
   – Öppnar Spotify med sökningen" står kvar, eftersom den funktionen finns.
4. **Skärmbilder visar det App Store-bygget visar.** Bilderna tas i testbygget. Med `-LumenScreenshot` döljs därför
   Diagnostik och "Kommer snart" också där, så butikens bilder inte visar något appen saknar.
5. **Testare ser allt som förut:** Diagnostik, Spotify-raden och Spotify-piloten (Debug och Beta).

## 3. Tester

Skrivna före koden, i `LumenTests/A188Tests.swift`:

- `theAppStoreListHasNoRowThatSaysComingSoon`
- `aScreenshotShowsWhatTheAppStoreBuildShows`
- `infoPlistDeclaresNothingForSpotify`
- `theSpotifyLinkIsOnlyOfferedWhenItsSchemeIsDeclared`
- `theThreeSpokenLinesSayEarMind`

Två nya kontroller i `ios-build.yml`, på det arkiv som skulle gå till App Store:

- Diagnostik-raderna finns inte i Release-binären. Debug-bygget är kontrollen: där måste de hittas.
- Release-appens Info.plist har inget Spotify-schema och inga frågescheman.

| Påstående | Status |
|---|---|
| App Store-listan saknar "Kommer snart", Info.plist saknar Spotify, de tre raderna säger EarMind | **verifierat i CI**: iOS build 48978237042, hela sviten grön |
| Diagnostik-raderna finns inte i App Store-bygget | **verifierat i CI**: steget "Release build has no test mode" i samma bygge |
| Release-arkivets Info.plist | **verifierat i CI**: steget "Release archive is ready to submit" i samma bygge |
| A188 på main | **verifierat i CI**: iOS build 48981959117 (196d2b16), hela sviten och båda kontrollerna gröna |
| Kellys fotnot och Oscars två delningsrader på main | **verifierat i CI**: iOS build 48982453376 (b7ac2f47), hela sviten grön |
| "Spela lugn pluggmusik" öppnar Spotify utan frågeschemat | **untested assumption**: Apples dokumentation säger att `open` svarar nej när ingen app tar länken; inte provat på telefon |
| Hur rösten uttalar "EarMind" | **inte provat** |
| På en telefon | **inte provat** |

Första bygget (48974283492, 920ac4c9) var rött: en befintlig kontroll hittade namnet på skärmbildsargumentet i
App Store-arkivet, dit min nya flagga hade tagit det. Testerna var gröna. Rättat i 394bd79f (argumentet läses bara
i Debug), och kontrollen är grön i 48978237042.

Texterna: `python3 tools/l10n/check.py` 0 fel. Tobys `l1_no_lumen.py`: 0 synliga "Lumen". 0 ElevenLabs, inga
modellanrop.

**Tillägg 15:12, Oscars fynd efter granskningen:** raden "Delning kommer snart." säger nu "Delning går inte just nu.",
och "Delade prov går inte att öppna än." säger "… just nu." (ee1669b2, b7ac2f47; test `noLineAboutSharingSaysItIsComing`).
Min första push hade två fel i textkontrollen, eftersom listan `compiler.json` inte var uppdaterad; rättat i nästa push.

## 4. Kända begränsningar

- **Uttalet.** Rösterna har inte sagt "EarMind" i de här tre raderna förut. Låter det fel behövs en stavning för
  rösten; det hörs först på telefonen.
- **"EarMind" som talat ord är mindre prövat än "Lumen"** (D310). När rösten nu säger EarMind kommer fler att säga
  det. Aron bör prova "EarMind, sluta" och "EarMind, uppgift ett" på telefonen.
- **Spotifys SDK och nyckeln `LumenSpotifyClientID` finns kvar i appen**, overksamma. D319 nämner de två schemana,
  så jag har inte rört paketet. Säg till om det också ska bort före släppet.
- **Serverns talade svar** på "kan du styra Spotify?" kommer från `Shared/capabilities.json` (status "kommer").
  Den filen delas med servern och är inte ändrad. Oscar får en rad.

## 5. Nästa steg

- Toby: Diagnostik-raderna och Spotify-raden finns kvar i hans testbygge, men inte i skärmbildsscenerna.
- Kelly: läsa den nya fotnoten och veta att bilderna av Avancerat och "Vad kan EarMind?" ändras.
- Aron: lyssna på de tre raderna på telefonen när TestFlight finns.

## Concerns

Inga. Ändringarna tar bort sådant ur App Store-bygget; inget döljs för användaren som rör lyssningen.
