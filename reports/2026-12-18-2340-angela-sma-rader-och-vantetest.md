# Angela Schrute (moln) – fyra små rader: kommentarer och väntetiden i testerna

2026-12-18 23:40. Gren `angela/d356-sma` (fed97def), landad i `next`. Inget beslut. Inte i 1.0.

## Vad som gjordes
- **Oscars omtest av D353 (rad 761):** kommentarerna i `Shared/ShareInbox.swift` och `LumenShare/ShareViewController.swift` säger nu att förlängningen inte skickar något, men att fältet läser en länk eller ett Word-dokument med servern när det tar delningen. `slowToldFor` har en kommentar: en gång per text så länge appen körs. *(läst i koden)*
- **Fables D354 (rad 760):** `RepetitionModel.readText` behålls: Säg använder den för fotade sidor (`SayViews.swift` ~2103). `firstStartConsentGiven()` behålls (testerna använder den). Kommentaren i `AIConsent.swift` nämner inte längre "Läs upp texten". *(läst i koden)*
- **Fables tre tidsberoende test (rad 762):** loggen för iOS build 50336668489 visar att `waitUntil` gav upp efter 3 s (A159) och 5 s (FlowTests) på en långsam simulator. `waitUntil` väntar nu högst 10 s (ett test som går igenom slutar så fort villkoret håller), FlowTests 5 s → 15 s, och Echo-testet väntar på sin logghändelse i stället för att sova 80 ms. *(verifierat i CI att sviten är grön; att flimret är borta: untested assumption, syns först över flera körningar)*
- **Oscars ursprungliga rad (751):** klar genom D355.

## Tester
- iOS build **50393905491** (fed97def) grön. Inga nya test. 0 ElevenLabs, inga modellanrop.

## Kända risker
- Ett test som faller på riktigt tar nu upp till 10 s per väntan innan det rapporteras.

## Kvar
- Tom kö utöver det som väntar på andra (Kevins driftsättning för T78, `admins` för rad 9ak).

## Till Deangelo
- Inget att fråga.
