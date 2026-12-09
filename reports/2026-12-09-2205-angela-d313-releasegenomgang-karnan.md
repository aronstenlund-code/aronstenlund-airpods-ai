# Releasegenomgång av kärnan, Kellys textrader och 503-läget (D313)

Angela Schrute (moln), 2026-12-09 22:05. Uppdrag: Deangelo 18:36, tre punkter. Beslut: D313 (Aron), D315 (mina
val). Kellys underlag: `reports/2026-12-09-1800-kelly-d313-textgranskning.md`.

## Kort

- **Kellys fem textrader i Inställningar är gjorda**, och två av hennes rader till Angela Fable som ligger i
  samma fil (rubriken över Tempo och "övat").
- **Genomgången hittade sex ställen där en rad som var skriven för oss kunde synas för användaren.** De är
  rättade. Inget fel hittades i integritetsmanifestet, i läget utan nät eller i läget utan mikrofon.
- **503 från servern (nyckeln saknas): telefonens egen modell tar över** i Skriv åt mig och Sammanfatta, och
  utan modell på telefonen är raderna begripliga. Det finns nu tester för just den svarskoden.
- **iOS build 48367259005 grön på grenen `angela/d313` (620faaff), hela sviten.** Två textrader till (§1, rad 6 och 7)
  kom efter det bygget. **Tillägg 23:30: main-byggena 48405105729 (90b33772) och 48410209779 (5933fbc9, med Kellys
  ord för röstmodellen) är gröna, hela sviten.**
- Inget är provat på telefon. Tre frågor till Deangelo står i §6.

## 1. Kellys textrader (punkt 1)

| # | Kellys punkt | Gjort |
|---|---|---|
| 1 | Interna anteckningar syns | "Tuned on device." / "Finjusteras på enhet." och "Justeras på telefonen." är strukna |
| 2 | Rubriken "Frågor" över Låg/Medel/Hög | "Hur lätt EarMind svarar" / "How easily EarMind answers" |
| 3 | Produktnamn | "Taligenkänning i molnet (ElevenLabs)"; "Skicka bara tal, inte tystnad"; "Hämtar röstdetektorn (några MB, en gång)…"; "Bara tal skickas till ElevenLabs; …". Samma regel för raden när röstdetektorn inte kunde laddas |
| 4 | Engelskan saknar tipset om röstkommandon | **Struket i båda språken**, enligt Kellys regel: kommandona "korta förklaringar" och "provet är på fredag" känns bara igen på svenska i appen. Säg till om den svenska meningen ska tillbaka |
| 5 | Språkväljaren växer inte med största text | Vid tillgänglighetsstorlekarna är den en menyrad i stället för två segment. Samma identifierare (`settings.appLanguage`) |

| 6 | (från raden till Angela Fable) "Starta prov" över Tempo läses som en knapp; fotnoten "läser i 0,70" | Rubriken "Tempo i proven" / "Quiz tempo". Fotnoten "Rösten läser så långsamt den kan, och resten blir pauser." |
| 7 | (från raden till Angela Fable) "pluggat" och "övat" för samma sak | "övat" / "practiced" i båda fotnoterna |

Rad 6 och 7 ligger i `SettingsView.swift`, som är min fil, så jag tog dem och har skrivit det till Angela Fable.

**Inte gjort – Kellys punkt 5 till Angela Fable (hela kredittal i Nytt prov):** "3,3k krediter kvar." kommer från
`CreditText` i kärnan och följer D222 (Aron: korta tal överallt utom i Krediter-bladet). Att byta till hela tal
ändrar ett beslut av Aron, så det är en fråga till Deangelo (§6).

Under Om appen står "ElevenLabs Scribe" och "Silero VAD" kvar: där är det en lista över vad appen bygger på.

## 2. Genomgången (punkt 2)

### 2.1 Integritetsmanifestet

`PrivacyInfo.xcprivacy` jämfört med vad appen skickar i dag, också efter D299:

| Rad i manifestet | Stämmer med | Ändrat sedan A152? |
|---|---|---|
| Användar-id, kopplat | kontot hos Supabase (ingen e-post, inget namn) | nej |
| Annat användarinnehåll, kopplat, funktion och analys | frågor och svar, Säg-texter, ämnet i Skriv åt mig, frågan i hjälpchatten, Mina svar, frågeloggen och delad historik | fler vägar, samma rad |
| Kundsupport, kopplat | Feedback och rapporter | nej |
| Foton, inte kopplat | fotade sidor för Nytt prov | nej. Video lämnar aldrig telefonen |
| Ljuddata, inte kopplat | ljudet i lyssnarlägena till ElevenLabs | nej. Egna inspelningar och videoljud lämnar aldrig telefonen |
| Kontakter, inte kopplat | namn när flera kontakter passar | nej |
| Köphistorik och produktinteraktion, kopplat | köpen och användningen | nej |
| Spårning | ingen | nej |

- **Slutsats: inget behöver ändras.** D299 lägger till ett ja före det som går till Anthropic och ElevenLabs
  utanför lyssnarlägena; det ändrar inte vilka slags data som samlas in. Manifestet har ingen plats för
  partnernas namn; de står i App Privacy-svaren (Kelly, `granskning.md` §2b) och i bladet.
- Skälen för systemanrop (UserDefaults, filers datum, uppstartstid, diskutrymme) kontrolleras av
  `scripts/privacy_manifest_check.py` i varje bygge: "Privacy manifests match the code" i dag.
- Behörighetstexterna i `Info.plist` täcker allt appen använder: kontakter, Apple Music, kalender,
  påminnelser, AlarmKit, kamera, mikrofon, rörelse, taligenkänning.

### 2.2 Utan nät

Läst i koden och i de tester som finns; inget nytt fel.

| Läge | Vad som händer |
|---|---|
| Lyssnarlägena | kortet "Ingen internetanslutning", appen lyssnar vidare och svarar när nätet är tillbaka |
| Säg med text | raden "Ingen internetanslutning …" (samma ord överallt); nedladdat ljud spelas |
| Band med inspelningar och videoljud | spelas helt utan nät |
| Skriv åt mig, Sammanfatta | raden om nät; telefonens modell tar över för Sammanfatta om den finns |

### 2.3 Utan mikrofonbehörighet

| Läge | Vad som händer |
|---|---|
| Lyssnarlägena | kortet "EarMind hör dig inte" med knappen Öppna Inställningar, också på Start |
| Spela in i Säg, Spela in själv | "EarMind får inte använda mikrofonen. Slå på den i Inställningar › EarMind › Mikrofon." |
| Mina svar (inspelat svar) | "EarMind får inte använda mikrofonen. Tillåt den i Inställningar." |

### 2.4 Felrader som syntes för användaren – rättade

| Var | Förut | Nu |
|---|---|---|
| Minne, Historik, Anteckningar, Egna kommandon, Material, Kursmål när filen inte gick att läsa | "Could not read memories: The data couldn't be read because it isn't in the correct format." | "Det som var sparat här gick inte att läsa." |
| Samma sex när det inte gick att spara | "Could not save …: …" | "Det gick inte att spara. Försök igen." |
| Raden under rösten i Inställningar | "Premium voice unavailable — using Apple's voice (… provider_quota …)" | "Rösten fungerar inte just nu. iPhonens röst läser tills den fungerar igen." |
| Samma rad när inte heller iPhonens röst kunde läsa | "No voice installed for sv-SE" med flera | "Det gick inte att läsa upp svaret." |
| Taligenkänning | "Använder iPhonens taligenkänning: " + vårt skäl | "Använder iPhonens taligenkänning just nu." |
| Röstdetektorn | "… kunde inte laddas (LumenVAD not linked) …" | "Röstdetektorn kunde inte laddas. Allt ljud går till ElevenLabs." |
| Röstmodellen | "Röstmodellen kunde inte laddas: " + skälet | "Röstmodellen kunde inte laddas. EarMind skiljer din röst från andras på hur stark den är i stället." (Kellys ord 22:15; mitt första förslag var "… använder ljudnivån i stället.") |

Skälen skrivs i loggen i stället. Raderna är på appens språk, svenska och engelska.

### 2.5 Starttid och kall start

- **Rättat:** `SayWriter` läste krisfilen och kompilerade dess mönster när appen startade, på vägen till första
  skärmen. Nu läses den första gången telefonens modell ska skriva. Hur många millisekunder det sparar vet jag
  inte; det är inte mätt.
- I övrigt har starten bara fått lätta saker sedan snabbstarten 27 nov (bandets lilla fil, ett par inställningar).
- **Siffran i CI säger inget om en telefon.** Den mäter testvärdens kalla start i en simulator och var 6, 15 och
  82 sekunder i de tre senaste gröna main-byggena, beroende på hur belastad byggmaskinen var. Telefonens egen
  siffra står i Diagnostik.
- **Ingen krasch vid kall start i CI:** enhetstesterna körs i appen själv, så varje bygge startar den från noll.
  På telefon är det oprövat sedan A187 (nytt bundle-id ger en ny installation).

## 3. 503 från servern (punkt 3)

Servern svarar 503 `provider_unconfigured` när nyckeln saknas. Appen räknar alla koder som börjar med `provider_`
som "modellen är nere".

| Var | Med modell på telefonen | Utan |
|---|---|---|
| Skriv åt mig | telefonens modell skriver, efter krislagret; raden "Skrivet med telefonens egen modell. Ändra om du vill." | "Det gick inte att skriva just nu. Försök igen om en stund, eller skriv själv." |
| Sammanfatta | telefonens modell sammanfattar | "Det gick inte att sammanfatta just nu. Försök igen om en stund." |
| Komprimera | telefonens modell kortar | "Det gick inte att komprimera just nu." |
| Nytt prov | – | knappen säger att EarMind inte kan svara just nu (A160) |
| Lyssnarlägena | telefonens modell svarar | kortet "EarMind kan inte svara just nu" med Försök igen |

Ingen av raderna visar serverns kod eller engelska.

## 4. Tester

`LumenTests/ReleaseReviewTests.swift`, 5 tester, skrivna före koden:

- en fil som inte går att läsa ger raden för en person, i alla sex lagren;
- 503 `provider_unconfigured`: telefonens modell skriver och sammanfattar, ett anrop var till servern;
- samma utan modell på telefonen: de tre raderna;
- krisfilen läses inte förrän den behövs, och bara en gång;
- röstens två rader.

`VoiceTests` följer de nya raderna.

| Påstående | Status |
|---|---|
| Raderna och 503-vägen | **verifierat i CI**: iOS build 48367259005, `ReleaseReviewTests` 5 av 5, hela sviten grön |
| Rad 6 och 7 i §1 (rubriken över Tempo, "övat") | **verifierat i CI**: iOS build 48405105729 på main grön (tillägg 23:30) |
| Manifestet stämmer med koden | kontrollerat genom läsning och av `privacy_manifest_check.py`; inte granskat av Apple |
| Utan nät och utan mikrofon | läst i koden och täckt av äldre tester; **inte provat på telefon** |
| Starttiden på en telefon | **inte mätt** |
| Servern svarar `provider_unconfigured` i dag | läst i serverns kod (`_shared/errors.ts`); jag har inte anropat servern |

0 ElevenLabs, inga modellanrop.

## 5. Mina val (D315)

1. Tipset om röstkommandon är struket i båda språken (Kellys regel), inte tillagt på engelska.
2. Felraderna säger vad som hände, inte varför. Skälet står i loggen.
3. Krisfilen läses vid första användningen.

## 6. Frågor till Deangelo

1. **Diagnostik under Avancerat i Inställningar** ("Rå transkription och svar", "Fel") finns i App Store-bygget
   och visar råa fel, till exempel "Answer service: provider_unconfigured — … (HTTP 503)". Den är gjord för oss.
   Ska den vara kvar för användare och granskare, eller bara finnas i Beta?
2. **De svenska röstkommandona för studieprofilen** ("korta förklaringar", "provet är på fredag") känns bara igen
   på svenska. Det är så i dag; jag har inte ändrat det (funktionsstopp).

3. **Korta eller hela kredittal i Nytt prov.** Kelly vill ha hela tal ("3 300 krediter kvar."), D222 säger korta
   tal överallt utom i Krediter-bladet. Jag har inte ändrat något. Vilket gäller?

## 7. A187 – resultaten som saknades i förra rapporten

- **iOS build 48358966479 på main (0fa7d3ec) är grön** med de nya id:na.
- **Provet utan Apple-konto, Release, körning 48358963201, är grönt.** Loggen visar `se.earmind.app`,
  `se.earmind.app.controls`, `group.se.earmind.app` och App Attest i produktion. Verifierat i CI.

## 8. Nästa steg

Toby: rad i kön. Kelly och Angela Fable: rader i köerna. Bilderna på Inställningar (SE, största text, sv och en)
körs från main när main-bygget är grönt. Aron: starttiden
och en kall start på telefonen efter A187.

## Concerns

Inga.
