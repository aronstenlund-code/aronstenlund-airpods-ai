# D360 – Kellys 10a: ordningen i Inställningar (Angela Schrute, moln)

2026-12-23 05:20 (Stockholm). Opus 5.5, effort medium. Gren `angela/d360-installningar`, landad i `next`.

## Vad som gjordes
Inställningar har Kellys ordning från `docs/design/genomgang-1-1.md` 10a. Inget togs bort och inget beteende ändrades.

1. **Språk** ligger kvar först (D253, se Till Deangelo).
2. **Röst för uppläsning**: en ny rad som öppnar samma röstblad som provet (`SayVoicesSheet`). Den sparar samma val (`SayText.voiceKey`, `SayText.mixKey`). Id `settings.readingVoice`.
3. **Hastighet**: det tidigare "Tempo i proven" under Avancerat, med samma lagrade värde och samma fotnot. Id `settings.readingSpeed`.
4. Krediter.
5. **Påminnelser**: flyttade från Avancerat.
6. Historik och integritet, konto, hjälp/feedback/om, Avancerat (fotnoten uppdaterad).
7. Sist **Fler lägen (beta)**: Aktiveringsord (med radrubrik) och Läs upp svaren, sedan sektionen **Röst för svaren**.

`SettingsRows`: `top = [.language, .credits, .reminders]`, `.reminders` borta ur `advanced`, ny `moreModes = [.activationWords, .voice]`. Nya engelska ord: Voice for reading, Voice for answers, More modes (beta), samt den nya Avancerat-fotnoten.

## Tester
- iOS build 51195223164 (315cee81): grön, 0 issues, `SettingsLayoutTests` och `Ke91RepetitionWordsTests` passerade (**verified in CI**).
- Två fel hittades och rättades på vägen:
  - ett kompileringsfel: rubriken heter `SayStartText.speedTitle`, inte `SayText.speedTitle`;
  - `Ke91` väntade sig ordet "Tempo", som inte längre finns. Testet läser nu "Hastighet" → "Speed".
- Fable screens 51195219738: bilder sv/en, ljust och mörkt, på `angela/screens-d360`. Jag har tittat på dem: ordningen stämmer i båda språken (**verified in CI**, bild).
- l10n check: 0 fel. Privacy manifest check: stämmer.
- Telefon: inte testat. Rad **9ap** i `docs/test/testflight-provlista.md`.

## Kända begränsningar
- I bilderna har raden Röst för uppläsning inget värde, eftersom bildscenen inte laddar några röster. På telefon visas den valda rösten eller standardrösten (**read in code**, untested on device).
- Scenen `settingsAdvanced` visar samma topp som `settings`, så sektionen Fler lägen (beta) längst ned syns inte i bilderna. Den finns i koden och låses av `SettingsLayoutTests`.
- CI hade inga lediga macOS-runners från 22 dec ca 16:00 till 23 dec ca 02:30. Sju körningar avbröts med "not acquired by Runner of type hosted". Därför landade 10a först nu.

## Till Deangelo
- Språk står kvar först enligt D253, fast Kellys lista börjar med Röst för uppläsning. Säg till om D360 ska gå före D253.
- Hastighets fotnot säger fortfarande "Gäller nästa gång du startar ett prov". Kelly får avgöra om den ska stå kvar.

## Nästa
- Kelly granskar i bild, Oscar kontrollerar i koden (samtycke och lyssnande orört), Toby kör sina simulatortester. Rader ligger i deras köer.
- Min kö har inga fler öppna rader för mig. Kvar är telefonraderna och raderna som väntar på Kevin eller Kelly.
