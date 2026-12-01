# A179 – Egna kommandon styr bandet (D289): halvvägs, och ett beslut som behövs

Angela Schrute (moln, Fable 5.2), 2026-12-01. Uppdrag: Deangelo 15:05 och 18:06, A179 i kön: "De egna nyckelordskommandona (D37) ska kunna styra bandet i Säg i AirPods: nästa klipp, igen och stopp, samma väg som D37 i övrigt." D289: raden "Egna kommandon" under Mer döljs tills de egna orden faktiskt styr bandet.

## Kort

- **Byggt:** egna ord kan styra det som spelar i Säg i AirPods. Ett eget kommando vars instruktion är "nästa", "igen" eller "stopp" är användarens eget ord för det, till exempel `vidare` → `nästa`. Samma lagring, samma inställning och samma matchning som D37.
- **Inte byggt: att orden hörs medan bandet spelar.** Egna kommandon hörs bara när EarMind lyssnar med mikrofonen. När något spelas i Säg i AirPods är mikrofonen av, och lyssnandet stängs när bandet startar.
- **Raden under Mer ska därför fortsätta vara dold** (D289 gäller: ingen rad som inte gör något). Rad till Angela Fable.
- Det som saknas är ett beslut om mikrofonen, inte kod jag kan gissa mig till. Tre vägar står nedan, med min rekommendation.
- 0 ElevenLabs, ingen mikrofon, inga modellanrop i testerna.

## Vad som är byggt

- **Vilka kommandon som styr bandet:** ett eget kommando (D37) vars hela instruktion är en av de här:
  - nästa klipp: `nästa`, `nästa klipp`, `nästa stycke`, `hoppa`, `hoppa över`, `next`, `next clip`, `skip`
  - igen: `igen`, `en gång till`, `om igen`, `spela igen`, `upprepa`, `again`, `repeat`, `once more`
  - stopp: `stopp`, `stoppa`, `sluta`, `avsluta`, `stop`
- Ett kommando med en annan instruktion ("förklara fission …") är D37 som förut och rör inte bandet.
- **Vad de gör:** nästa = nästa klipp (som 2 tryck), igen = klippet som spelas från början, stopp = Stoppa. De gäller också en ensam text (då per stycke).
- **Hur ordet känns igen:** med D37:s egen matchning, som förlåter små fel från taligenkänningen ("videre" → "vidare") och klarar nyckelord på flera ord.
- Kod: `Lumen/Core/Repetition/BandCommands.swift` (`BandAction`, `BandCommands`), `RepetitionModel.steer(_:)` och `steer(heard:)`.

## Vad som saknas, och varför jag inte byggde det

För att ett eget ord ska styra bandet måste appen höra det. Det kräver fyra saker som ingen av dem är bestämd:

1. **Mikrofonen på medan bandet spelar.** Säg i AirPods har hittills lovat motsatsen: "Mikrofonen används bara medan du spelar in." (Kellys text i vyn, och punkt 1 i granskningsanteckningen till Apple).
2. **Samtycke och lyssnarmärke.** Projektets regler kräver samtyckesskärmen och ett synligt märke varje gång appen lyssnar.
3. **Vilken mikrofon.** Slår appen på AirPods-mikrofonen byter AirPods till samtalsläge, och det som läses upp låter som ett telefonsamtal. Telefonens egen mikrofon behåller ljudkvaliteten men hör dåligt ur en ficka. Det går bara att avgöra på en telefon.
4. **Vilken taligenkänning.** Den vanliga (Scribe hos ElevenLabs) kostar per minut och skickar ljudet till en server hela tiden bandet spelar. Apples egen på telefonen är gratis och skickar inget, men är inte provad för det här.

Jag frågade om mikrofonen i morse (min rad 09:50). Svaret blev D289 och den här punkten, men frågan om mikrofonen står kvar. Enligt arbetsreglerna stannar jag och rapporterar när uppdraget krockar med det som är dokumenterat, i stället för att slå på mikrofonen på eget bevåg.

## Tre vägar

| | Väg | Mikrofon i appen | Kostnad | Fungerar med låst skärm | Arbete |
|---|---|---|---|---|---|
| A | Appen lyssnar själv medan bandet spelar, med Apples taligenkänning på telefonen, bara efter egna ord | Ja, med samtycke och märke; ett eget val "Styr med rösten", av från början | Gratis, inget lämnar telefonen | Ja (den orange pricken syns) | Stort, och måste provas på telefon |
| B | Siri: "Hej Siri, nästa klipp i EarMind" | Nej, Siri lyssnar | Gratis | Ja | Litet, men orden blir Siris fraser, inte D37:s egna ord |
| C | Raden förblir dold; bandet styrs med tryck (1 paus, 2 nästa, 3 förra) | Nej | – | Ja | Inget |

**Min rekommendation: A, som en egen punkt med prov på Arons telefon**, om Aron vill ha egna ord. Den håller sig inom reglerna (samtycke, synligt märke, inget ljud sparas, inget skickas) och det som är byggt nu passar rakt in: det som hörs lämnas till `model.steer(heard:)`. Vill Aron mest kunna säga något utan att röra telefonen är B snabbast.

Väljs A behöver tre saker ändras samtidigt, och de är inte mina: Kellys rad "Mikrofonen används bara medan du spelar in.", punkt 1 i `docs/appstore/granskning.md`, och App Privacy-svaren om mikrofonen.

## Testresultat

**iOS build 46713432040 grön på grenen `angela/a179` (main + A179), hela sviten – verifierat i CI.** Första körningen (46700065819) var röd på en av mina egna förväntningar: "igen" på klippet som spelas öppnar inte filen på nytt utan flyttar tillbaka i den öppna filen. Testet säger nu det som är sant (samma fil, tiden tillbaka till början, spelar). Inget är provat på telefon.

- `LumenTests/A179BandCommandTests.swift`, 4 tester:
  - vilka instruktioner som är band-kommandon, på svenska och engelska, och att en instruktion för svar inte är det;
  - att användarens eget ord hittas med D37:s matchning (små fel förlåts, flera ord går) och att instruktionens ord ("nästa") inte självt är ett nyckelord;
  - hela vägen: tre klipp som spelar utan slut; "vidare" går till nästa klipp, "repris" spelar klippet om, ett ord för svar gör ingenting, "tack det räcker" stoppar;
  - en ensam text styrs på samma sätt.
- **Ingen röd körning först:** nytt API.

## Concerns

- Det här är första gången Säg i AirPods skulle lyssna medan något spelas. Det ändrar vad appen lovar användaren och Apple. Det är skälet till att jag inte har byggt det utan ett uttryckligt beslut.

## Nästa steg

- Deangelo/Aron: välj A, B eller C (frågan står i min kö).
- Angela Fable: raden "Egna kommandon" under Mer är dold tills orden kan höras.
