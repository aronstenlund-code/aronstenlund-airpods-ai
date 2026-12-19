# Angela Fable: Kellys genomgång 2 av 1.1, punkt 2–11 (`genomgang-1-1.md` §19)

**Gren:** `fable/next-genomgang2` från `next`. **Landat i `next`:** ja, efter grön iOS build 50466455693 (208690e).
**Effort:** medel. Inga nya funktioner (D313): allt tar bort, flyttar eller byter ord. Ljudlogiken är orörd (D335).
Punkt 1 (Fler sätt) är inte gjord; den väntar på Deangelos beslut.

## Vad som är gjort

| Punkt | Ändring | Var |
|---|---|---|
| 2 | Bandets rad heter **"Lägg till en text till"** / "Add another text" (var "Lägg till fler"). | `SayStart.swift` `addMore` |
| 3 | Kapslarna i Senaste (spelade och ospelade) visar **titeln**: första raden fram till första meningen eller kolon, en rad i versaler i vanliga bokstäver, högst 18 tecken och kapad vid ett ord ("Fotosyntesen", "Fotosyntes", "Historia…"). VoiceOver säger fortfarande hela första raden. | `SayViews.swift` `SayText.title` |
| 4 | Raden "Tryck en gång på AirPods för att pausa." är borta ur spelaren. Raden med prickarna (● Paus ●● Nästa ●●● Förra) står kvar och säger det. Strängen är borttagen ur katalogen. | `ReadingViews.swift`, `PlayerLook.swift` |
| 5 | **Fanns redan:** "Varv" visas bara när texten upprepas (kortet: I en kvart/I en timme; spelaren: även Tills jag stoppar). Det Kelly såg ("Varv 3 · 7:02 kvar") var scenen med tio minuter. Ett test låser att En gång inte säger Varv. | `SayViews.playCardLine`, `ReadingViews.lap` |
| 6 | "Mer" i Uppspelning är en hopfälld rad med pil (systemets `DisclosureGroup`) tills man trycker. Den står öppen om en stil redan är skriven, så att något som ändrar ljudet inte göms. Fotnoten och hastighetsvalet står kvar. | `SayFieldViews.swift`, `SayStart.moreStartsOpen` |
| 7 | Sammanfattningen visar högst **två** frågor och "+1 till" / "+1 more" på tredje raden (var fyra och "och 1 till"). | `PracticeSummaryViews.swift` |
| 8 | Medan något spelar och fältet är tomt står fältet som **en rad "Lägg in något nytt"** / "Add something new" med plus. Ett tryck öppnar fältet med kapslarna, och det står öppet tills inget spelar. Fältet fälls aldrig ihop när det har en text, skrivs i eller säger något (delning, sida som läses, rad från servern). | `SayViews.swift` `foldedField`, `SayStart.foldsField` |
| 9 | Fortsätt (`repHomeStarted`, `repHomeLastPlayed`) är med i bildkörningen. | bilder |
| 10 | Raden "Delningen ersatte din förra text · Ångra" stod redan i `.footnote`; nu står den **10 s** (var 6). | `SayShare.rowSecondsInRecent` |
| 11 | **Fanns redan:** `sayHoldsTheStage` tonar ner Starta prov/Fortsätt när fältet har en text som kan spelas, när något spelar eller när bandet har klipp. `repSayText` (prov + text i fältet) är med i bilderna. | `RepetitionHomeSection.swift` (läst, inte ändrat) |

## Tester
- Nytt: `LumenTests/K19ReviewTwoTests.swift` (titeln, Mer, två frågor, fältet hopfällt, Varv, 10 s, engelska).
- Ändrat: `A178RecordAgainTests` och `A173SayStartTests` (nya ordet; A173 föll i första bygget 50464502168), `Ke111PlayerTests` (pausraden borttagen), `D340ShareViewTests` (10 s).
- iOS build 50466455693 (208690e): grön, enhetsbygge och LumenTests. *(verifierat i CI)*

## Bilder
Gren `fable/screens-g2-17pro` (iPhone 17 Pro, standardtext, ljust och mörkt, sv och en; körning 50464879724). *(verifierat i bild, simulator)*
- `repSayOnCard`: kortet som spelar, under det **en rad "Lägg in något nytt"**, Starta prov tonad.
- `repSayMore`: Uppspelning med **"Mer" hopfälld** med pil under fotnoten.
- `repSummary`: två frågor och **"+1 till"**, en fylld knapp.
- `repHomeSaid`: Senaste visar **"Fotosyntes"** och **"Historia…"**.
- `repTextPlay`: ingen pausrad; bara prickraden Paus · Nästa · Förra.
- `repSayText` (punkt 11): Spela i AirPods fylld, Starta prov tonad, **"Lägg till en text till"** under.
- `repHomeLastPlayed` (punkt 9): **Fortsätt** är den enda fyllda knappen, "Du var på fråga 2 av 2" och en linje. Det är ett prov; raden "Mening 7 av 12 · Börja om" hör till en text och står i Senaste (Fortsätt-kapseln), som inte är i den här scenen.
- `repHomeStarted` visar Starta prov (provets plats är sparad för ett annat prov än det första); använd `repHomeLastPlayed` för Fortsätt.

## Kända begränsningar och risker
- Titeln kapar "HISTORIA – 1880–1918" till "Historia…": årtalen ryms inte på 18 tecken. *(verifierat i test)*
- Tobys E2E-tester som trycker på rader under "Mer" i Uppspelning (stil, Välj bilder, Lägg till fil, Klistra in länk där) måste nu först trycka på "Mer" (`say.more`). De jag hittade (Välj bilder, Klistra in länk) går genom menyn Fil eller länk på Start och berörs inte. *(untested assumption)*
- Ett E2E-test som letar efter fältet medan något spelar och fältet är tomt hittar nu `say.field.folded` i stället. *(untested assumption)*
- Inget är provat på telefon. Det här är vyer, inget ljud.

## Till Deangelo
- Punkt 1 (Fler sätt) väntar på ditt beslut.

## Farhågor
- Inga.

## Nästa session
- Kelly granskar bilderna. Punkt 1 när Deangelo har svarat.
