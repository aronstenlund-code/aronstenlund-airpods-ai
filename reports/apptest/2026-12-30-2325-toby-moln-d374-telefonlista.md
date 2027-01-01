# 1.1 på riktig iPhone och AirPods: det simulatorn inte kan pröva (D374)

Toby (moln), 2026-12-30. Till Aron. Cirka 20 minuter, i den här ordningen. Svara med numret och **J** eller **N + vad
som hände**. Skriv telefonmodell, iOS-version, AirPods-modell och byggnummer överst.

Inget i listan är provat på telefon. Stegen kommer från appens kod och rapporterna. Att spela ny text med AI-rösten
kostar dina krediter; samma text en gång till kostar inget.

## Tryck på AirPods (AirPods i, appen framme)

| | Gör | Ska hända |
|---|---|---|
| 1 | Spela en text med minst fem meningar. Tryck en gång, och en gång till. | Paus, sedan fortsätter den. |
| 2 | Tryck två gånger. Tryck sedan tre gånger tidigt i en mening. | Nästa mening. Förra meningen. |
| 3 | Starta ett prov. Efter en fråga: tryck 1 gång, vid nästa 2 gånger. | 1: hela svaret. 2: bara första meningen. |
| 4 | Tryck 3 gånger, vänta, tryck 3 gånger igen. | Provet pausar och fortsätter. |
| 5 | Ta ut en AirPod medan den läser, sätt in den igen. | Pausar och fortsätter. |
| 5b | Spela in två korta klipp, välj **Ändra** › Hur länge? **Tills jag stoppar** och spela. | Klipp 1, 2, 1, 2 … (grönt i simulatorn i körning 52967724906). |
| 5c | Kopiera en lång lista (över 150 rader) och tryck **Klistra in** på start. | Texten kommer in i fältet och en rad säger att den kortades. (Testets tryck på systemknappen har inte gett någon text i simulatorn.) |

## Låst skärm

| | Gör | Ska hända |
|---|---|---|
| 6 | Skriv en ny text, tryck Spela och lås direkt. | Ljudet börjar ändå. |
| 7 | Titta på låsskärmen. Prova nästa och förra där, och tryck 2 gånger på AirPods. | Textens namn och vilken mening. Nästa mening varje gång. |
| 8 | Ring telefonen medan den läser. Lägg på. | Pausar. Fortsätter själv eller efter ett tryck (skriv vilket). |
| 9 | Pausa med ett tryck, vänta fem minuter, tryck igen. | Fortsätter från meningens början. |
| 10 | Under spelraden: tryck **Ändra** (När och hur länge), **Välj tid…**, ta en tid om några minuter, tryck Spela och lås. | Börjar av sig själv i AirPods. |
| 11 | Låst skärm: "Hej Siri, nästa klipp i EarMind", sedan "Hej Siri, stoppa EarMind". | Nästa klipp. Tyst. |

## VoiceOver (slå på i Inställningar › Hjälpmedel)

| | Gör | Ska hända |
|---|---|---|
| 12 | Spela en text på Säg-kortet tills den är slut. | "Spelar i AirPods" när den börjar, "Spelar inte" när den slutar. |
| 13 | Sätt markören på texten i spelaren. Svep upp och ned. | Nästa och förra mening. Dubbeltryck startar ingen ny läsning. |
| 14 | Samma text: sök åtgärden "Börja vid del …" och välj den. | Läsningen börjar vid den delen. |
| 15 | I ett prov, sätt markören på frågan och svep upp eller ned. | Långt svar, Kort svar och Paus (Fortsätt under paus) finns. |
| 16 | Dela ett prov med kompisar: stå på Dela-knappen när den är grå, och när ljudet blir klart. | VoiceOver säger varför den är grå, och säger till när ljudet är klart. |
| 16b | Lägg två texter i bandet och svep dig igenom en rad. | Namn och längd läses i ett stopp; längden kommer inte en gång till. (Simulatorns träd visar två.) |

## Utan nät

| | Gör | Ska hända |
|---|---|---|
| 16c | Flygplansläge: stäng appen, öppna den och starta ett prov som redan har ljud. Slå av flygplansläget, vänta en halv minut och öppna provet. | Provet spelar utan nät. Efteråt går **Dela** att trycka på. |

## Kamera

| | Gör | Ska hända |
|---|---|---|
| 17 | Ny installation: tryck Fota första gången och läs iOS fråga. | Frågan säger att i Säg i AirPods läses texten på telefonen och bilden inte skickas, men att bilden skickas en gång när du gör ett prov. |
| 18 | Säg i AirPods › Fota en sida ur en bok. | "Kolla texten" visar sidans text. |
| 18b | Fota en sida med två rubriker, tryck **Klar**, sedan **Ändra** › **Mer** › **Stycken**. Tryck på stycke 2. | Styckena listas med namn; läsningen börjar vid stycke 2. |
| 19 | Nytt prov › Fota sidor, två sidor. | Båda finns under Material och frågorna handlar om dem. |
| 20 | Bara om en skanning misslyckas: läs raden. | "Kameran kunde inte fota sidan. Försök igen, eller välj bilder ur bildbiblioteket." |

## Widgetar och Kontrollcenter

| | Gör | Ska hända |
|---|---|---|
| 21 | Lägg till widget på hemskärmen och sök EarMind. | Bara **Fortsätt öva**. "Nästa prov" finns inte. |
| 22 | Hade du "Nästa prov" sedan förut: titta efter den. | Den är borta eller tom (skriv vad du ser). |
| 23 | Spela en text, tryck Stoppa, tryck på widgeten. | Widgeten säger **Säg i AirPods**, inte själva texten. Startsidan öppnas. |
| 24 | Lägg till **Starta EarMind** i Kontrollcenter och tryck på den. | Appen öppnas. Har du inte sagt ja till att den lyssnar frågar den först. När den lyssnar syns det tydligt. |

**Till sist:** slå av VoiceOver. Skicka skärmbild på allt som såg fel ut.

Den längre listan finns i `docs/test/testflight-provlista.md` (delar av den beskriver 1.0).
