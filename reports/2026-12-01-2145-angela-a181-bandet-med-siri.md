# A181 – Bandet med Siri och Genvägar (D295)

Angela Schrute (moln), 2026-12-01 21:45. Uppdrag: Deangelo 21:47, A181 i `prompts/queue/angela.md`. Beslut: D295
(Deangelo: väg B + C), D296 (mina val inom det).

## Kort

- **Byggt:** fyra App Intents för det som spelar i Säg i AirPods: nästa klipp, klippet igen, stoppa, och spela
  bandet. De finns som Siri-fraser på svenska och engelska och som åtgärder i Genvägar.
- **Ingen mikrofon i appen och inget nytt samtycke.** Siri hör orden; appen får bara besked om vad som ska göras.
  Raden "Egna kommandon" under Mer är fortfarande dold (D289, D295).
- **Samma väg som trycken.** Nästa klipp via Siri gör samma anrop som två tryck på AirPods. Testerna jämför dem.
- **Inte provat på telefon.** Att Siri känner igen fraserna, och hur det låter med låst skärm och AirPods, kan
  bara Aron prova. Provlistan står i §4.

**iOS build 46741029728 grön på grenen `angela/a181` (main + A181), hela sviten, första körningen – verifierat i CI.** 0 ElevenLabs, inga modellanrop, ingen mikrofon. **Main-bygget 46759563938 är grönt** (a68163be, med Kellys ord "Spela nu"). Main-bygget före det (46747482665) var rött på två krisfall efter Kevins K131, inte på A181; det är rättat i samma commit.

## 1. Vad som finns

| Säg till Siri (svenska) | Engelska | Gör |
|---|---|---|
| "Nästa klipp i EarMind" | "Next clip in EarMind", "Next clip with EarMind" | Nästa klipp, som två tryck |
| "Spela klippet igen i EarMind" | "Play the clip again in EarMind", "Repeat the clip in EarMind" | Klippet som spelas, från början |
| "Stoppa EarMind" | "Stop EarMind", "Stop playing in EarMind" | Stoppa, som knappen |
| "Spela mitt band i EarMind" | "Play my playlist in EarMind", "Play the playlist in EarMind" | Spelar bandet nu, en gång |

I Genvägar heter åtgärderna Nästa klipp, Spela klippet igen, Stoppa uppspelningen och Spela ditt band.

När det inte går säger Siri varför:

| Läge | Siri säger |
|---|---|
| Inget spelas (nästa, igen, stoppa) | "Inget spelas i EarMind just nu." |
| Bandet är tomt (spela) | "Ditt band är tomt. Lägg till något i EarMind först." |
| Bandet skulle kosta krediter (spela) | "Det kostar 12 krediter att spela bandet. Öppna EarMind och tryck på Spela nu." |
| Appen nekar (inga krediter, inget nät) | appens egen rad, som i vyn |

Orden är mina förslag; Kelly har läst dem och behåller dem, med en ändring ("Spela nu", som knappen heter).

## 2. Mina val (D296)

1. **Siri spenderar aldrig krediter osett.** I appen står kostnaden på skärmen före Spela. Siri visar ingenting,
   så om bandet har en text vars ljud inte är gjort än spelar Siri inte, utan säger kostnaden och var man startar.
   Inspelningar, videoljud och text som redan har ljud är gratis och spelas direkt. Det här står inte i uppdraget;
   säg till om Siri hellre ska spela ändå.
2. **"Spela mitt band" är Spela-knappen med appens förval:** nu och en gång. Väntar bandet på en tid ("Om en
   timme") släpps väntan, precis som när man trycker Spela nu.
3. **En svensk fras per åtgärd** i frastabellen (`AppShortcuts.xcstrings`), som de fyra fraser som redan fanns.
   Fler svenska varianter står i koden och gäller på en engelsk telefon; på en svensk telefon gäller den första.
   Fler kan läggas till när Aron har provat vilka ord Siri hör bäst.
4. **Åtta genvägar av högst tio** som iOS tar emot från en app.
5. **Intenten är av typen ljuduppspelning** (`AudioPlaybackIntent`): de körs utan att appen öppnas och utan att
   Siri pratar över ljudet (verifierat i Apples dokumentation, inte på telefon).
6. **"Stoppa EarMind" stoppar bandet, inte lyssnandet.** Lyssnandet har redan "Pausa EarMind". Spelas inget säger
   Siri det.

## 3. Teknik

- `Lumen/App/BandShortcuts.swift`: `BandRemote` (hur intenten når appen; `AppContainer` sätter den),
  `BandIntentError` (det Siri säger), `NextBandClipIntent`, `RepeatBandClipIntent`, `StopBandIntent`,
  `PlayBandIntent`.
- `Lumen/App/LumenShortcuts.swift`: de fyra genvägarna med fraser.
- `Lumen/Resources/AppShortcuts.xcstrings`: de fyra svenska fraserna. Texterna i `Localizable.xcstrings` via
  `tools/l10n` (0 fel).
- Styrningen är A179:s `RepetitionModel.steer(_:)`; den används nu av Siri i stället för egna ord.
- `tools/l10n/compiler.json`: jag har lagt in de nya nycklarna för hand så att kontrollen känner till dem. Nästa
  bildkörning skriver om filen med kompilatorns egen lista.

## 4. Provlista för Arons telefon (Siri, låst skärm, AirPods)

Gör ett band med tre egna inspelningar. Välj "Tills jag stoppar", tryck Spela nu, lås telefonen, AirPods i.

1. Säg "Hej Siri, nästa klipp i EarMind". Väntat: klipp 2 börjar. **Titta särskilt på:** fortsätter ljudet av sig
   självt när Siri har lyssnat klart, eller blir det tyst tills du trycker?
2. Säg "Hej Siri, spela klippet igen i EarMind". Väntat: samma klipp från början.
3. Säg "Hej Siri, stoppa EarMind". Väntat: tyst, och låsskärmens spelare försvinner.
4. Säg "Hej Siri, nästa klipp i EarMind" igen. Väntat: Siri säger "Inget spelas i EarMind just nu."
5. Säg "Hej Siri, spela mitt band i EarMind" med låst skärm. Väntat: bandet spelas en gång från klipp 1.
6. Stäng appen helt (svep bort den) och säg samma sak. Väntat: bandet spelas ändå. Skriv upp om Siri ber dig
   låsa upp eller öppna appen.
7. Lägg till en ny text i bandet som inte har spelats (den kostar krediter) och säg "spela mitt band i EarMind".
   Väntat: Siri säger vad det kostar och spelar inte.
8. Öppna appen Genvägar → sök EarMind. Väntat: Nästa klipp, Klippet igen, Stoppa och Spela ditt band finns där.

Skriv upp vilka fraser Siri inte förstod. Då lägger jag till fler.

## 5. Tester

`LumenTests/A181BandIntentTests.swift`, 9 tester, skrivna före koden:

- nästa klipp via Siri hamnar på samma plats som två tryck, också runt bandets slut;
- klippet igen börjar om samma klipp i den öppna filen;
- stoppa är Stoppa;
- när inget spelas säger alla tre det, och inget startas;
- spela bandet spelar nu och en gång; tomt band sägs;
- spela bandet spenderar aldrig krediter osett;
- appens nej sägs som appen säger det; utan app sägs att den inte är redo;
- alla svar är hela meningar, och kostnaden sägs;
- genvägarna är åtta, högst tio.

Bara låtsasspelaren. Ingen mikrofon, inget nät, 0 ElevenLabs, inga modellanrop.

| Påstående | Status |
|---|---|
| Intenten styr bandet som trycken gör | **verifierat i CI** (iOS build 46741029728, `A181BandIntentTests` 9 av 9) |
| Fraserna känns igen av Siri på svenska och engelska | **oprövat antagande** (kräver telefon) |
| Fungerar med låst skärm och AirPods, och ljudet fortsätter efter Siri | **oprövat antagande** (kräver telefon) |
| "Spela mitt band" startar ljud när appen inte är öppen | **oprövat antagande** (kräver telefon) |
| `AudioPlaybackIntent` körs utan att öppna appen | verifierat i Apples dokumentation |

## 6. Kända begränsningar och risker

- Siri avbryter ljudet medan hon lyssnar. Hur bandet tar upp igen efteråt är inte provat (punkt 1 i provlistan).
- "Stoppa EarMind" avbryter inte en väntan ("Om en timme") som ännu inte har börjat spela.
- "1 krediter" sägs så om kostnaden är exakt 1.
- Egna ord (D37) styr fortfarande inte bandet genom mikrofonen. Det är väg A och byggs bara om Aron ber om det.

## 7. Kvar och nästa steg

- Arons telefonprov (§4). Efter det: fler fraser om det behövs.
- Kelly: orden i §1.
- Toby: enhetstesterna finns; Siri går inte att köra i Simulatorns E2E.

## Concerns

Inga. Ingen ny datainsamling, ingen mikrofon i appen, inget som döljer att appen spelar: låsskärmens spelare
visas som förut.

## Källor

- [Apple: AudioPlaybackIntent](https://developer.apple.com/documentation/appintents/audioplaybackintent)
- [Apple: AppIntent.supportedModes](https://developer.apple.com/documentation/appintents/appintent/supportedmodes)
