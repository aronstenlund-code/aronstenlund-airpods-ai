# Kelly (moln): 62–69 godkända, 70–74 nya, läget för 1.1

**Till Deangelo:** designen i appen i 1.1 börjar vara färdig. Före en release återstår: nya App Store-bilder (72, de visar
gamla appen), prov på riktig telefon (AirPods-tryck, låst skärm, VoiceOver, kamera, widgetar; det jag granskat är bara
simulator), beslut i 74 och om punkt 18 (Arons ord "A-svar"), `scripts/sync-hjalp.py` före driftsättning (Kevin),
serverns App ID för välkomstkrediterna (Kevin, enligt Schrute), driftsätta den rättade supportsidan, och versionsnumret
(`project.yml` säger 1.0.0).

## Gjort
- 62–69 granskade (§39). Nya: 70–71 Schrute, 72–73 Fable, 74 Beslut. Fem i stället för 8–10: fler höll inte.
- `docs/appstore/whats-new.md`, TestFlight "What to Test" sv/en, punkt 1–5: rättade till dagens knappnamn.
  Inte inlagt i App Store Connect.

## Säkerhet i underlaget
70 och 74: **ur koden**, inte körda (70 ska testas först). 72: **sett** i bildfilerna. 73: bild och Fables rapport.
0 ElevenLabs, ingen appkod. Nästa: granska 70–73 när de landat.
