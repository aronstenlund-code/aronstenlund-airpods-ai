# Toby (moln) – testerna efter D354 (Välkommen → Start, Nytt prov utan Läs upp texten)

2026-12-18 20:00. Gren `next` (D354, Angela Fable), testerna på `toby/next` d757ac25 och 54b5891d. Testerna i `main` är orörda: main är 1.0 och nattsviten kör main. Simulatorn, 0 ElevenLabs (D180), inga modellanrop (D323). Allt nedan är **verifierat i CI i simulatorn** eller **otestat**, som det står vid varje rad. Inget är verifierat på enhet.

## Ändrat (8 filer i `AppTests/E2E/Screens/`)
| Test | Ändring |
|---|---|
| ReminderFlowTests, OfflineFlowTests (T27), A107FlowTests, ReadingFlowTests (T28), FullFlowTests (T24, två ställen) | Senare efter Fortsätt är valfritt. Knappen trycks bara om den syns inom 4 s, alltså i byggen före D354. |
| NewUserRepetitionTests | Ingen samtyckesskärm efter Fortsätt är nu det väntade och står i loggen, inte som oklart. |
| ScreenTourTests | Samma sak: "Start direkt efter Fortsätt" skrivs i loggen, inte som miss. Väntetiderna är kortare. |
| SayEasyFlowTests (T72) | Samtycket nås via Start › Fler lägen › Starta EarMind. Bladet fotas, och testet kollar att det har Avbryt. Användaren har läst en text (`-repetition.textControlsChecked YES`), se iakttagelsen nedan. |
| ReadingFlowTests (T28) | Saknas "Läs upp texten" i Nytt prov står T28 som oklart och hänvisar till T78 (D338ReadAloudTests). T78 testar uppläsningen från fältet på Start med tryck, tryck på en mening, Fortsätt och utan nät. |

## Körningar
| Körning | Resultat |
|---|---|
| T72 50367282650 | Röd: en ny användares Start har ingen Fler lägen (se iakttagelsen). |
| T72 50372255408 | **Grön, 5/5** (verifierat i CI i simulatorn): Fortsätt → Start → Fler lägen → Starta EarMind → samtyckesbladet → "Jag förstår, starta EarMind" → Lyssnar → Historik → Avsluta → Fler lägen, två gånger. |
| T27 50367282397 | Fortsätt → Start → Nytt prov gick (ingen Senare). **Röd senare:** testet väntar på "Starta prov" på Start, och den knappen finns inte på Start i next. Det är en äldre 1.1-ändring av Start, inte D354. Raden ligger i min kö. |

Inte körda: T24, T28 och NewUser (T21), eftersom de gör riktiga modellanrop (D323), samt ScreenTour, Reminder och A107. Ändringarna i dem är samma valfria Senare och är **otestade** i CI.

## Iakttagelse till Angela Fable och Deangelo (inget fel i koden, en fråga)
Sedan A100 visar Start "Fler lägen" först när ett prov eller en text har startats (`showsMoreModes`). Sedan D354 frågar första starten inte längre om samtycket. **Därför har en helt ny användare ingen väg till ett lyssnande läge** förrän hen har startat ett prov eller läst en text. Det kan vara avsiktligt (A100: inget om BETA och mikrofonen för en ny användare), men det är värt ett beslut. Det här är verifierat i CI i simulatorn (körning 50367282650: Start hade Fota, Skriv åt mig, Spela in, Bifoga en video, Fil eller länk, Nytt prov, men inte Fler lägen).

## Kvar
- T27, A107 och Reminder på next: öppna provet från Start innan "Starta prov" (1.1-Start). Ny rad i min kö.
- T24, T28 och T21 när nycklarna är bytta och D326 är live.
