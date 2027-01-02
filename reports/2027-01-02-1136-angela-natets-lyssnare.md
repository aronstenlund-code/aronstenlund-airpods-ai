# Det röda testet för Dela på `next` (Angela Schrute, moln)

Uppdrag från Deangelo 2027-01-02. Gren `claude/happy-bell-t31vl5`, kod ca024b8b, `next` inmergad.

## Orsak
`shareOpensAgainWhenTheNetworkComesBackWithoutARestart` var rött i 53170004088 efter 2,5 s väntan med `isOffline` falskt.
Trolig orsak, härledd ur koden och inte återskapad: modellen lyssnar på telefonens riktiga nät från start, och testets
ström lades bredvid. Kom det riktiga nätets "uppkopplad" sist skrev det över testets "utan nät". Längre väntan hade inte hjälpt.

## Gjort
- `RepetitionModel.watchNetwork`: en lyssnare i taget. En ny ström avbryter den gamla. I appen finns bara en, så beteendet ska vara oförändrat.
- Testet väntar på själva ändringen (`Observations`), utan sleep, med en tidsgräns på en minut. Alla kontroller är kvar.
- Nytt test: `aNewNetworkStreamReplacesTheOldOne`.

## Test
Simulator i CI, iOS build 53281988776: grönt. Båda testerna gröna (0,008 s och 0,001 s). Inget på telefon. 0 modellanrop, 0 ElevenLabs.

## Kända begränsningar
En grön körning visar inte ensam att ett ostadigt test är stabilt. Det som talar för det är att den andra lyssnaren är borta.

## Kvar och nästa session
Inga punkter kvar. Landa grenen.
