# Toby (moln): "Lägg till" med tangentbordet uppe på iPad (Fables rättning av T82-noteringen)

2026-12-24 03:10. Simulatorn i CI, inte enhet. 0 ElevenLabs, inga modellanrop.

Körning 51483543267, iPad Pro 11" och 13" (M5), iOS 26.5, bandet med två klipp, en tredje text skrivs: **grön, 0 fynd**.
*Verifierat i CI.*

| Läge | Knappen som gick att trycka | Texten i bandet |
|---|---|---|
| 11" liggande | "Lägg till" i raden ovanför tangentbordet (kortets ligger bakom) | ja |
| 11" stående | kortets "Lägg till" | ja |
| 13" liggande och stående | kortets "Lägg till" | ja |

I körningen före (51478390633) öppnades inget textfält efter trycket på Skriv i 11" liggande; testet trycker nu en
gång till om det händer. Bilder: `toby/ipad82-shots`.
