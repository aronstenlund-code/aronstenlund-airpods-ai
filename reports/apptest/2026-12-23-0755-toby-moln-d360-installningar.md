# Toby (moln): ordningen i Inställningar efter 10a (D360, rad 377)

Simulator, iPhone 17 Pro, iOS 26. **Inte enhet.** 0 ElevenLabs, inga modellanrop.

## Verifierat i CI
- **Ordningen i 10a stämmer** (körning 51256121724, appen före Kellys §22): Språk, Röst för uppläsning, Hastighet,
  Krediter, Påminnelser, Historik, Integritet, Radera konto, Feedback, Om appen, Avancerat, Fler lägen (beta),
  Aktiveringsord, Röst för svaren, Läs upp svaren. Språk, rösten, hastigheten och krediterna syns utan att rulla.
  Körningen blev ändå röd, på steget efter (röstbladet, nedan).
- **T30 (dagar i rad och påminnelse) grön 5/5** (51250534770): "Påminn mig att plugga" nås på sin nya plats, är på
  och har raden Tid.

## Inte klart
- **Röstbladet från "Röst för uppläsning":** bladet öppnades, men dess rubrikrad fanns inte längre när testet skulle
  trycka "Klar" en sekund senare (51256121724). Om appen stänger bladet själv eller om testet läser fel vet jag inte.
  Inget fynd till Angela förrän det är visat.
- Ordningen **efter Kellys §22** (sektionen "Studieplan" sist) och raderna under Avancerat i sin nya plats.
- Körning 51268359775 med omskrivet test (en skärmbild per steg, röstbladet som eget test) pågår; tillägg nedan.

## Övrigt
- Flera körningar fick ingen macOS-runner (GitHubs kapacitetsgräns).
- Två fel i mitt test rättade under vägen: ordningen "Röst för svaren"/"Läs upp svaren", och en rullning som frågade
  efter en rad i taget och tog slut på tid (51262810373).

## Tillägg 08:50
- **Ordningen efter Kellys §22 stämmer** (51271125785, `testSettingsLayout` grön): som ovan, och sist sektionen
  "Studieplan" med "Påminn mig varje dag". Raderna under Avancerat finns och fälls in igen. *Verifierat i CI, simulator.*
- Röstbladet: fortfarande inte provat. Testet kom inte fram (Inställningar öppnades inte efter ett tryck på nyinstallerad
  simulator), och nästa körning (51274367265) fick ingen macOS-runner.

## Tillägg 17:05: röstbladet öppnas inte (fynd till Angela Schrute)
- Körning 51370095016, iPhone-simulator: raden "Röst för uppläsning" gick att trycka på. Efter trycket syntes Start
  (navigeringsrad "Prov") i alla 6 sekunder: **varken Inställningar eller röstbladet**. *Verifierat i CI, simulator.*
- Körning 51256121724: bladet öppnades men rubrikraden "Röst" var borta före "Klar". Samma sorts fel.
- **Trolig orsak, inte bevisad:** `.sheet(isPresented: $showsReadingVoices)` sitter på en `Section` i
  `SettingsView.readingSection`. SwiftUI lägger då samma modifierare på varje rad. Jag får inte ändra appkod och har
  inte kunnat pröva en rättning. Telefon: inte prövat.
- I samma körning föll `testSettingsLayout` på att Avancerat inte hittades igen efter infällning. Den var grön i
  51271125785; orsaken är inte utredd.
