# Överlämning Deangelo (projektledare) – 2026-12-01 18:25

**Roll:** Deangelo Vickers styr sex molnsessioner i claude.ai/code via den inbyggda webbläsaren på Arons dator (bara när Claude-appen på datorn är öppen). Utan webbläsare: bara via repot (köer, DECISIONS, tavlan).

| Session | Roll | Session-id |
|---|---|---|
| Kevin | backend | session_01Pb1HG9ErkxEhw6y9sG4tag |
| Oscar | QA | session_01Pb1HG8ANNAcBFuEUW2LMko (ny 25 dec; gamla session_01Pb1HGAikaPW9kahAtUno92 överlämnad) |
| Angela Schrute | app-kärnan (Opus 5.6 Medium) | session_01Pb1HG8odDSutPXeBwRowmi (ny 26 dec; gamla session_01Pb1HG96CMs4eKkLFfbQi18 överlämnad) |
| Angela Fable | Säg-/repetitionsvyerna, design (Fable 5.2) | session_01Pb1HG8SxzyEzY1x6xLpPTt |
| Kelly | site/, docs/design, docs/appstore | session_01Pb1HG9H1VgzTFiY29PHXJE (ny 25 dec; gamla session_01Pb1HG91PQFHjhJ97bHuAkn överlämnad) |
| Toby | app-E2E | session_01Pb1HGAj7AXADZnr89bTdwb |

**Prompta:** navigera till sessionen, vänta ~10 s; vid "limit reached/has reset" klicka "Try again"; skriv i `[contenteditable]` med `document.execCommand('insertText')` och skicka Enter (köas om sessionen kör). Börja aldrig med "Du är"; ange effort; använd en Superpowers-skill före varje prompt (sessionerna själva använder inte Superpowers). Klicka aldrig Allow, "Keep working", "Get more usage" eller köp.

**Läge nu:** fokus är Säg i AirPods (anteckningsdelen), inte Fler lägen. Senaste beslut D280–D289. Plan: `docs/LANSERINGSPLAN.md` (TestFlight först, sedan App Store; vårdnadshavare anmäler sig som individ (D306)). Senaste gröna main med A178: iOS build 46621077073, artefakt Lumen-unsigned 15480345799. Sessionerna slår i 5-timmarsgränsen ungefär var femte timme och måste startas om med Try again.

**Pågår (18:10):** Schrute A176 → A175 → A179 → A180; Fable Ke104-ändringar → D289 → A177; Kelly Ke104 del 2 → Ke102 → Ke105; Kevin K130; Oscar K128-omtest → O112; Toby T65+T67 → T64B → T66 → T68. Kontext 18:10: Schrute 84 %, Kevin 78 %, Fable 74 %, Kelly 70 %, Oscar 40 %.

**Öppet hos Aron:** Team ID (vårdnadshavarens konto som individ), ny Anthropic-nyckel före 3 dec + krediter (saldo −0,27 USD), Ke78 ja, supportmejl, priser, telefonprov (morgonprov-2026-12-01.md), Fables fråga om inspelningarna (A178).

**Arons regler (urval):** korta svar på svenska; kontrollera och öppna nedladdningslänkar; inga automatiska rundor om han inte ber; 0 ElevenLabs i tester; inga kostnader utan ja; när han ska göra något – öppna sidan åt honom och ge exakt klickväg; skilj på möjligt / möjligt med begränsningar / inte möjligt / ej verifierat.

**Logg:** `reports/2026-11-16-deangelo.md`.

## Läge 2026-12-16 22:40 (Deangelo)
- Webbläsarpanelen får inte längre klicka eller skriva på claude.ai (Claudes egna sidor). Deangelo kan bara läsa sessionernas text, inte prompta dem. Aron klistrar in prompter själv, eller sessionerna väcker sig själva med send_later.
- Alla EarMind-sessioner har stått still sedan 13 dec 16:15. Inga schemalagda EarMind-rundor finns.
- Veckogränsen 77 % den 16 dec 22:30 (återställs fredag 16:00). Spara tokens: en session åt gången, Opus 5.5 medium för kod, Sonnet 5.5 för granskning/design/test.
- Grönt installerbart 1.1-bygge (next, D339): körning 49126334715, artefakt 16682678070. Telefonrader: docs/test/testflight-provlista.md avsnitt 9.
- Kvar i uppläsningen (D340): telefonens röst som reserv, tre tryck = förra meningen, Dela till EarMind. Kevins D338/D341 på next ej driftsatta (token saknas).
- 2026-12-17: Prompta via Claude in Chrome (tabs_context_mcp → navigate → computer: screenshot i skala 0.5, klicka i rutan "Type / for commands", type, Return). JavaScript och inbyggda webbläsaren är spärrade på claude.ai. Modell/effort byts via knappen längst ned till höger (t.ex. "Opus 5.5 Medium").

## Läge 2026-12-18 13:00 (Deangelo, sista i den gamla chatten)
- 17 dec: D340 (telefonens röst som reserv, tre tryck, Dela till EarMind) grönt i `next`; Fable D350 (Kolla texten, Fil eller länk), Kelly godkände; Toby T78 grön i simulatorn. Köerna var tomma 17 dec 18:06. D344–D350 står i `docs/DECISIONS.md` på `next`.
- Veckogränsen återställs fredag 18 dec 16:00. Aron: "Jag ska göra absolut ingenting" – Deangelo byter själv chatt när den blir lång, och svarar sessionernas frågor så att ingen stannar.
- 1.0 väntar fortfarande på Arons steg (namn, Supabase-token, Anthropic-nyckel efter Kevin, Team ID); be honom inte om annat.

## Läge 2026-12-31 00:35 (Deangelo, chatten)
- Boss är Deangelo-chatten (Arons vanliga Claude-chatt), inte den gamla sessionen session_01Pb1HGCPtpUXiVcJ9aQxZmf. Sessionerna kan inte skicka sessionsmeddelanden till chatten: de skriver i `prompts/queue/deangelo.md` och på tavlan, och Deangelo läser det varje runda. Rundorna bokas med send_later i chatten, ca var femte timme.
- 1.1 i slutfasen (D374). Väntar på Aron: målsmans namn (Ke78), Team ID, Supabase-nyckel (Kevin, D376), USD-priser om appen ska säljas utanför Sverige.
- 2027-01-01 12:10: Angela Schrute är nu session_01Pb1HGBc7FwXo1xR7iRbgqz (Opus 5.6 Medium); den gamla session_01Pb1HG8odDSutPXeBwRowmi nådde 89 % och är överlämnad. Kelly klar (§48), 1.1 klar i designen. Oscars session gick inte att öppna i Chrome 1 jan (sidan spärrad, visar en behörighetsfråga).
