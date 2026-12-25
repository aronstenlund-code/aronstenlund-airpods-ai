# D365: bladet Röst för uppläsning öppnas igen (Toby, moln)

Körning 51711092344 (simulator), `SettingsLayoutFlowTests`: `testReadingVoiceSheet` och `testSettingsLayout` gröna. 0 ElevenLabs, inga modellanrop.

- **Verifierat i CI (simulator):** röstbladet öppnas (Schrutes rättning e4bfa0ee). Inte provat på telefon.
- Testerna som läste den borttagna frågekvoten är ändrade och kompilerar. `RepetitionStatesTests` har körts (51687107018). `NewUserRepetitionTests` (live, betald) och `SayFlowTests` har inte körts efter ändringen.
