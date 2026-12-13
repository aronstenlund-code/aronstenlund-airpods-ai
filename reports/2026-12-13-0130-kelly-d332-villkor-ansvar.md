# Kelly (moln) – D332: avsnittet Ansvar i villkoren, Ke78 på main (inte publicerad)

2026-12-13. Uppdrag: Deangelo, D332 (Arons ja till Ke78), effort låg.

## Vad som gjordes
- **`docs/legal/villkor.md`** (från grenen `kelly/ke78-integritet`, nu på main):
  - Avsnittet **Ansvar** är bytt mot D332-texten i `prompts/queue/kelly.md`, ordagrant (åtta punkter).
  - Under **Hur appen får användas** står nu: "Är du under 18 år ska din vårdnadshavare godkänna att du använder appen och gör köp."
  - Den engelska sammanfattningen har ett nytt stycke **Responsibility** med de nio engelska punkterna ordagrant, raden om vårdnadshavaren inräknad. Det står före raden "Swedish law applies". Den gamla sammanfattningen hade inget eget ansvarsstycke, så inget annat togs bort.
  - Datumet är nu 13 december 2026, både på svenska och engelska.
- **`docs/legal/integritet.md`** (nu på main): inget är ändrat i sak. Bara de två markeringarna för den ansvarigas namn är utbytta, se nedan.
- **`scripts/site/legal-page.py`** (nu på main) bygger sidorna ur markdown.

Alla texter jämfördes maskinellt med D332-avsnittet i kelly.md, sv och en. *(verifierat i docs)*

## Varför sidorna inte ligger i `site/` på main
Vercel-projektet har `site/` som rot, och varje push till main deployas. Sidan `site/villkor.html` på main skulle alltså gå live vid nästa deploy, innan namnet finns. Det strider mot "Publicera inte än".

Därför gäller detta tills vidare:
- Utan `--publish` bygger skriptet till `docs/legal/utkast/` (där finns `villkor.html` och `integritet.html`). Den mappen deployas inte.
- Först vid publiceringen byggs sidorna till `site/` med `--publish`.

Det här avviker från uppdragets "site/villkor.html på main". Det är medvetet, eftersom texten och sidan annars skulle publiceras för tidigt.

## Namnet: bara i den publicerade kopian, aldrig i repot
Vercel deployar från repot, så det finns ingen "publicerad kopia" utanför det. Lösningen är en miljövariabel i Vercel.

**Förberett nu:**
- Källan har markeringen `[[ANSVARIG]]` på fyra ställen:
  - integritet sv "Personuppgiftsansvarig för EarMind är …";
  - integritet en "Controller: …";
  - villkor sv "Tjänsten tillhandahålls av …";
  - villkor en "provided by …".
- Med `--publish` blir markeringen `__EARMIND_ANSVARIG__` i HTML.
- Utan `--publish` blir den en gul markering i utkastet.

**Vid publiceringen:**
1. Sätt miljövariabeln `EARMIND_ANSVARIG` (Production) i Vercel-projektet earmind till namnet. Det görs med Vercel-verktygen här, eller så klickar Aron: vercel.com → earmind → Settings → Environment Variables. Namnet skrivs inte i repot, i rapporter eller i commit-meddelanden.
2. Lägg till ett byggsteg i `site/vercel.json` som byter markeringen mot variabeln. Saknas variabeln tas sidorna bort ur bygget, så att en sida med markeringen aldrig går live:
   ```
   "buildCommand": "for f in villkor.html integritet.html; do [ -f $f ] || continue; if [ -n \"$EARMIND_ANSVARIG\" ]; then sed -i \"s|__EARMIND_ANSVARIG__|$EARMIND_ANSVARIG|g\" $f; else rm $f; fi; done"
   ```
3. Kör `python3 -I scripts/site/legal-page.py --publish`, pusha till main och kör kelly-site-check. Kontrollera sedan att `/villkor` och `/integritet` ger 200 och visar namnet, att `__EARMIND` inte syns någonstans och att det inte finns någon sidledsskroll vid 393 px.

**Prövat lokalt:**
- `--publish` följt av bytet med ett påhittat testnamn gav rätt rad i båda sidorna.
- Utan variabeln tas sidorna bort ur bygget.
- *(verifierat lokalt; Vercels byggsteg med variabeln är en untested assumption tills första deployen)*

## Risker och frågor till Deangelo
- **Vercels deploygräns:** main 3e2fc778 fick "Deployment rate limited – retry in 24 hours". Publiceringen kan behöva vänta på att gränsen släpper. S3-ändringen på sajten väntar på samma sak.
- **Kontaktvägen:** villkoren och integriteten hänvisar till kontaktformuläret på `/support`, som inte är live förrän Kevin skriver "live" (K136/S4). Publiceras de före formuläret stämmer den raden inte. Mitt förslag är att formuläret slås på först eller samtidigt. Annars stryker jag formuläret och låter bara appens Feedback och förslag stå kvar. Jag väljer det senare om namnet kommer före formuläret, om inte Deangelo säger något annat.
- Ingen juridisk granskning är gjord (står i D332). *(verifierat i docs)*
- Grenen `kelly/ke78-integritet` är ersatt av main och används inte längre.

## Nästa session
När Deangelo skickar namnet i chatten:
1. Sätt variabeln i Vercel.
2. Lägg till byggsteget.
3. Bygg med `--publish`, pusha och kontrollera live.
4. Skriv en rad till Fable att länken /integritet kan visas i appen.
