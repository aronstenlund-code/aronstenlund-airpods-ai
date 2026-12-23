# Toby (moln): vändkorten (N6, D362/D364) och VoiceOver (D364)

2026-12-23 18:50. Simulatorn i CI, inte enhet. 0 ElevenLabs, inga modellanrop.

## Vändkorten (T83, `AppTests/E2E/Screens/FlashcardsFlowTests.swift`)
Körning 51335383667, iPhone 17 Pro och iPad Pro 13" (M5), iOS 26.5: **grön på båda**. *Verifierat i CI.*
- Raden Vändkort på provet, Visa svar, Inte än/Kan.
- Krysset mitt i: raden säger "1 kort att öva mer på", och samma kort (3 av 5) kommer när man öppnar igen.
- Slutet "Du kan 3 av 5.", "Öva på de 2 igen" med bara de två (i samma ordning), "Du kan alla 2.".
- Nästa gång kommer Inte än-kortet först.
- iPad stående och liggande: kortet 560 och knapparna 440 brett, centrerade. Telefon: 362 brett. Bilder: `toby/t83-shots`.

**Omstarten: grön** (20:15, körning 51410081525, iPhone 17 Pro och iPad Pro 13"). Appen stängdes halvvägs och
startades i vanligt läge; provet öppnades via "Frågor och svar", raden sa "1 kort att öva mer på" och samma kort
(3 av 5) kom. *Verifierat i CI, simulator.* (Det första försöket föll på testets väg in i provet.)

## VoiceOver (T84, `D364VoiceOverTests.swift`)
Körning 51383635452, iPhone 17 Pro. UI-test kan inte slå på VoiceOver, så bara det trädet visar är prövat.
- Kapslarna under Senaste: 106×44 och 120×44. **OK.**
- Vald röst (Elsa) har egenskapen *vald*. **OK.**
- En rad i bandet: testet ser fortfarande längden ("ca 15 s") som en egen text efter namnet, fast koden gömmer den
  (`SayBandViews.row`). Testet räknar det som fel. **Om VoiceOver stannar två gånger är inte prövat** → telefonrad 9ar.
- Dubbeltryck i spelaren och uppläsningarna "Spelar i AirPods"/"Spelar inte"/"Tillagt": kräver telefon → 9aq, 9as.
