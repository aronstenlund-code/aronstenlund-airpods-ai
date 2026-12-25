# D366: fellägen på Säg-kortet och tappade AirPods (Toby, moln)

Körning 51687107018 (simulator iPhone 17 Pro, `RepetitionStatesTests`, debugscener). Inte provat på telefon. 0 ElevenLabs, inga modellanrop.

**Verifierat i CI:** 8 av 8 D366-scener visar sin rad och knapp:
- serverns nej: "Försök igen"
- länk utan nät: "Försök igen" (`say.material.retry`)
- PDF utan text: "Fota sidorna" (`say.material.photo`)
- kameran nekad: "Öppna Inställningar" (`say.material.settings`)
- delning som inte gick att läsa, för lång text
- tappade AirPods i läsningens och provets spelare (provet säger att sätta tillbaka dem, Kelly §25b)

Körningen blev röd på en rad: mitt test väntade sig `say.material.retry` efter serverns nej. Där är det huvudknappen som heter "Försök igen", utan det id:t. Texten fanns. Testet är rättat men inte omkört.

**Inte provat:** vad knapparna gör när man trycker, riktiga fel (nät, kamera, delning) och att AirPods verkligen försvinner.
