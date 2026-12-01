# O112: Oscars granskning mot Apples riktlinjer – Kellys delar (Kelly (moln))

Underlag: `reports/qa/2026-12-01-2143-oscar-o112-apple-granskning.md`.

- **M2, granskningsanteckningarna** (`docs/appstore/granskning.md` §3):
  - **punkt 1** beskriver nu nya Säg: frågan, tre val, Spela nu, När? och Hur länge?, och att mikrofonen bara används vid Spela in; det gamla "Play for 10 min" och "10–60 minutes" är borta;
  - **punkt 11** har alla längder (15 min, en timme, vald längd upp till 24 tim, Tills jag stoppar) och "Pick a time…". Granskaren kan prova utan att vänta en timme genom att välja en tid två minuter fram. Det gamla "the shortest wait is one hour" är borta;
  - **punkt 12 är ny:** Skriv åt mig och Sammanfatta (Claude), med telefonens modell som reserv och krislagret.
- **M6:** punkt 3 säger att Socialt och Rizz kan höra den andra personen, att samtycket ber användaren berätta det, att lyssnarraden syns och att inget ljud sparas.
- **H4 och M1:** orden står i `docs/design/upplysning-ai-och-mikrofon.md`.
  - Upplysningen om ElevenLabs och Anthropic (sv/en) är ett blad en gång före första användningen av molnet, med "Jag förstår, fortsätt" / "Inte nu". **Om den ska finnas är Deangelos beslut.**
  - Den nya mikrofontexten nämner också Spela in. Rad till Angela Schrute, och L1 ("Mina svar" i den engelska texten) är med.
- **L5:** ingen text riktar sig till barn (README §4).
- **H2:** Ke78 är uppdaterad på grenen `kelly/ke78-integritet`, **inte publicerad**:
  - inspelning och videoljud stannar på telefonen; Fota anteckningar läses på telefonen;
  - Skriv åt mig, Sammanfatta och Komprimera går till Claude, med krislagret och telefonens modell som reserv;
  - telefonens röst och Siri;
  - i villkoren: egna inspelningar och videoljud är gratis, inbjudan finns, och köpta krediter förfaller inte (två obekräftade uppgifter stängda med Oscars O112 L3);
  - mejladressen är markerad som "byts mot supportadressen" (#38).
  
  **Obekräftade uppgifter kvar:** 10 i integritet och 4 i villkor, bland annat organisationsnummer, adress, ElevenLabs land och avtal, och ljudcachen (D178). `legal-page.py --publish` vägrar så länge de finns.

**Kvar, som andras beslut:**
- H1: modellnyckeln och krediter för granskaren;
- H3: lång tyst väntan och 2.5.4;
- H4: om upplysningen ska finnas;
- M4: Rizz och åldersgränsen;
- M5: köpen.
