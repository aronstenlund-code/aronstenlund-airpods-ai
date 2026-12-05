# Toby (moln) 2026-12-05: releaseordningen D307 – nattsviten, T68 och D308/L1

Uppdrag: Deangelo 2026-12-05 16:14 (D307, D308). Simulatorn i CI räknas aldrig som verifiering på enhet. 0 ElevenLabs,
inga modellanrop (D282).

## 1. Nattsviten mot main

Nattens körning 47509616068 (main, 12:59): T27, T28, T29, T30 gröna; T24 och T36 röda.

- **T36 (Säg i AirPods) skriven om för D284-vyn.** Testet kollade A132:s kort (M:SS kvar, Pausa på kortet, spelaren med
  Varv från kortets text) som A173 tog bort 12-01; därför rött sedan dess, och `field.value` på ett stängt skrivkort
  stoppade hela testet i "Stil och Skriv i takt" (sektionerna efter körde aldrig). Nu:
  - "Spela i en kvart: spelar på kortet, tryck, Stoppa (D284)" – Spelar i AirPods, Stoppa finns, 1/1/2 tryck loggas,
    Stoppa avslutar inom 6 s. Bandets varv och klipp är T65/T66.
  - Senaste står under de tre valen, inte under det öppna skrivkortet: testet stänger kortet (`say.choice.close`) före
    Senaste, Utan nät och städningen.
  - Stil, tempo och + ligger under Mer (`say.more`): testet öppnar Mer först.
  - Långsamt ljud: sedan T64 räknar appen 8 s och 25 s från serverns svar, inte från trycket (SayViews, "Say: the wait
    counts from now"). Mätt från trycket blev det 13,9 s och 30,3 s (47509616068), 10,5 s och 26,5 s 11-30. Gränserna
    från trycket är nu 6–17 s och 22–36 s. Inget appfel.
  - Resultat: se §5.
- **T24:** första provet stannar på kostnaden (1,6k mot testkontots 1,5k). D308 punkt 3: Kevin ger testkonton krediter;
  inte driftsatt när detta skrevs. Inget att ändra i testet.

## 2. T68 – provlistan klar för TestFlight (ons 9 dec)

`docs/test/testflight-provlista.md`, ca 40 min. Nytt:
- **6b Ett prov från foton** (6c–6g): Nytt prov › Fota sidor › Skapa frågor › Ser rätt ut › Starta prov, 1/2/3 tryck på
  låst skärm, provet kvar på Start. Appens huvudsak saknades i listan.
- **7b Hjälpen och namnet** (7e–7g): hjälpchatten med reglaget av (bladet, Inte nu), med ja (svar), och L1: inget
  "Lumen" någonstans (hemskärm, iOS behörighetsfrågor, låsskärm, Siri, Genvägar, iOS Inställningar).
- **8c Radera konto**, sist: appens egna ord före och efter (AccountDeletion.swift). Apple kräver det.
Ordning och ord är hämtade ur koden och CI-testerna; inget är provat på telefon.

## 3. L1 – inga synliga "Lumen"

`scripts/apptest/l1_no_lumen.py` (ingen Mac behövs): läser Localizable/InfoPlist/AppShortcuts.xcstrings, Info.plist
och synliga strängar i Swift. På main ed17ca80: **2 synliga** – `CommandRegistry.swift:74–75`, "Pausa Lumen och spela
musik" och "Tillbaka till Lumen" (sv) i Inställningar › Röstkommandon. **10 oanvända katalogposter** med Lumen (gamla
engelska nycklar). 64 texter lär ut det talade väckningsordet (tillåtet, D128). Till Angela Schrute (angela.md);
hon meddelade 16:35 att L1 bygger nu. (Verifierat i koden, inte i bild.)

## 4. D308 punkt 1 – hjälpchatten bakom bladet (T71)

Angela Schrute 16:35: på main d3e77e27. `/help` frågar den riktiga modellen även för testtrafik (handler.ts,
`deps.provider.stream`), så E2E trycker **aldrig** "Jag förstår, fortsätt" i chatten (D282). T71
(`SayEasyFlowTests.testHelpChatConsent`, `scripts/apptest/t71.sh`, `apptest-t71.yml`): ny installation utan sparat
svar → Inställningar › Fråga om EarMind → fråga → bladet före något skickas → Inte nu → raden "Svaret görs av en
AI-tjänst och behöver ditt ja." och inget svar på 8 s; samma igen med svep nedåt. Mina svar (förslaget) täcks av
Angelas enhetstester (D308ConsentTests) och 7e–7f i provlistan; E2E för det tar jag om tid finns.

## 5. Resultat

Allt i CI (simulator, fejkljud), **inte verifierat på enhet**. 0 ElevenLabs, inga modellanrop: `/help` hade inga anrop
19:15–21:00 UTC (Supabase-funktionsloggarna).

**T36 grön, 13/13** (47558777674, toby/t60 657ef490, på main 5097ec10 till nattens körning). Vägen dit, alla fel i
testet, inga appfel:
- 47543870116: "I en kvart" valdes aldrig (tangentbordet låg kvar över Hur länge?, trycken hamnade på tangenterna), så
  texten spelade en gång och kortet var borta; Senaste kraschade på ett Stoppa som försvann mellan sökning och tryck.
- 47549492015 / 47552838217: testet lägger nu ner tangenterna med fältets "Klar" och kollar `isSelected` innan Spela;
  "Spelar i AirPods med Adam, 14 minuter kvar", ett tryck pausar (", pausad"), ett till fortsätter, Stoppa avslutar.
- 47555028564: byggfel (snapshot-sökningen måste vara `@MainActor`), rättat.
- 47555779167: 9/13; Tempo och Nytt prov under tangenterna, `openMore` stängde ett redan öppet Mer ("Mindre"), och
  fältet lästes med skrivkortet stängt efter Lägg i fältet. Rättat → 13/13.
- Kvar som anteckningar (inte fel): ingen "Du kan låsa telefonen"-rad före första Spela; "Fota sidor" saknas i +-menyn;
  texten från länken började inte spela; inga priser i Krediter (StoreKit-filen når inte appen i CI).

**T71 4/5** (47567965199, toby/t60 5a7d6bbc, på main):
- OK: ny installation utan ja → Inställningar › Fråga om EarMind → en fråga (förslagsraden) → **bladet före något
  skickas** → Inte nu → "Svaret görs av en AI-tjänst och behöver ditt ja.", inget svar på 8 s; samma igen med svep
  nedåt. Appens logg: "Third-party AI: the sheet is shown (help)" → "no" → "help: not sent". **D308 punkt 1 håller**
  (verifierat i CI och i serverns loggar).
- **FEL (appfynd, till Angela Schrute):** en *skriven* fråga blir kvar i fältet efter Skicka och efter returtangenten;
  ingen bubbla, inget blad, inget anrop. Skicka är aktiv och träffbar. Förslagsraden fungerar i samma chatt.
  Körningarna 47558711721, 47562229533, 47564185642, 47565994727, 47567965199. Orsak okänd (untested assumption: den
  inbäddade `NavigationStack` i en `NavigationLink`). På enhet: provlistans 7e–7g.
- Anteckning: "EarMind skriver" står under bladet medan det frågar, fast inget har skickats.

**L1:** skriptet på main 6cb78d20: 0 synliga "Lumen", 0 oanvända, talade väckningsord orörda (verifierat i koden,
inte i bild).

**T68:** 3b har bladets nya ord efter D308 (Angela Fable 17:55); 3c2 "EarMind, förhör mig …" och samma med "Lumen".

## Kvar / nästa
- Nattsviten 03:00 med nya T36: läs `reports/apptest/nightly/2026-12-06.md`. T24 röd tills Kevins krediter för
  testkonton är ute (D308 punkt 3).
- T71:s femte sektion grön när Angela Schrute har rättat den skrivna frågan; kör `apptest-t71.yml` igen då.
- Lägg T71 i nattsviten efter att den är grön.
- L1 i bild (skärmturen).
- Påminnelse till Aron: testpubliceringen 3afc21d0 tas bort bara på hans ja.
