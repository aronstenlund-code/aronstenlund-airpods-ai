# Angela Fable: rubrikens kapade "V" på Start (fynd från 10f, Kellys §21 fynd 3)

**Kort:** felet är **inte** rättat. Försöket landar inte i `next`.

## Felet
Rubriken "Vad vill du höra i örat?" har sitt "V" kapat i vänsterkanten ("ʋad") när den står i den mindre storleken
(`.title2.bold()`: bandet, Spela in, Video). Sett i `repSayBand` och `repSayRecord` på iPhone 17 Pro, iPad Air 11" och 13",
ljust och mörkt. I den stora storleken (`.largeTitle.bold()`) är V:et helt. Felet fanns före 10f. *(verifierat i bild, simulator)*

## Vad som är prövat
- Koden hade redan en rättning (`.id(big)`, en vy för varje storlek) med antagandet att storleksbytets animation kapade
  bokstaven.
- Jag la till `.transaction { $0.animation = nil }` på rubriken (`fable/next-rubrik`, 6ef042f). iOS build 51137536774
  grön, men bilden `fable/screens-rubrik` (körning 51161650177) visar fortfarande "ʋad". *(verifierat i bild)*
- Bildflödet sätter bandet och Spela in **innan** vyn skapas (`RepetitionScreenshots` rad ~587), så det finns ingen
  övergång alls i de bilderna. **Orsaken är alltså inte animation**; antagandet i koden (och mitt försök) var fel.
  Ändringen ligger kvar på grenen, ej i `next`.

## Vad som återstår
Orsaken behöver ses i Xcode (vyhierarkin i simulatorn), inte blint med en CI-körning i timmen. Möjliga spår, alla
**untested assumption**: något som klipper texten vid dess vänsterkant just i den mindre storleken (en mask eller
klippning i en förälder, eller iOS 26:s kantblur under verktygsraden), eller att rubrikens ram räknas fel för den
fetstilta mindre storleken.

## Farhågor
- Inga.
