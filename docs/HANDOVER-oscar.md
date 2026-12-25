# Överlämning: Oscar Martinez (QA, moln), 25 dec 2026

Nyast överst. Läs `CLAUDE.md`, `prompts/queue/oscar.md`, `prompts/queue/BOARD.md` och `docs/STATUS.md` först.

## 25 dec: läge
**Regel D367:** granska det som landar på `next` utan att vänta på att Deangelo skickar en rad. Bara kod och tester, inga riktiga anrop (D180, D323, D327). Rapport i `reports/qa/ÅÅÅÅ-MM-DD-HHMM-*.md` (svensk tid), fynd med ägare, push till `main` och din gren (och `next` när Deangelo ber om det). Skriv kö-text bara med citerade heredocs (`<<'EOF'`). Respektera `prompts/queue/PAUS.md`.

**Din gren:** `claude/nice-ptolemy-4tsvw7` (pusha även till `main`; `next` bara på uttrycklig rad).

### Granskat (alla fynd stängda)
- 1.0 / `main`: O112 omkörning, D299 hjälpchatt, D312 nya id, D323–D328 API-krediter, ElevenLabs-servern (dedupe), release candidate mot Apples regler.
- 1.1 / `next`: D335/D338 uppläsningen (rättad i D339), D346–D350 telefonens röst och Dela till EarMind (rättat i D353/D355), D354–D357 samtycke och mikrofon (Sov-luckan rättad i D358), D360 Inställningar, N6 vändkort (rättat), D364 genomgången, D365 frågekvotens gren, D366 kärnan (läsfel behåller mappen, AirPods-texten neutral).
- Svar på min notis: alla konton räknar i krediter (D351), så "krediter" i `quota.line` stämmer.

### Väntar
- **Live-omtest utan modellanrop** när Kevins token är bytt och backend deployad (D327: token, deploy, `d326-live.py` PASS, ny Anthropic-nyckel med månadsgräns): `oscar-live.yml` mot `/purchase status` (`bundle_ids`, `attest.app_ids` med `se.earmind.app`), `/contact` (K136), att testanrop får låtsasmodellen, K139/K140. K121 live-eval kräver Arons ja i chatten.
- **Arons telefonprov** (inget av detta är verifierat på telefon): låst skärm, AirPods-tryck, samtal/Siri/AirPods ur, utan nät, Sov utan lyssnarsamtycke ska visa samtyckesbladet, Dela (länk, Word, bilder, ett dygn i inkorgen), vändkort i flygplansläge, Radera konto med en delning som väntar, kredit slut.
- Inga egna `send_later` är bokade; inga egna schemalagda uppgifter finns.

### Fällor jag lärt mig
- Deno-tester i sandboxen (2.1.4) behöver omslagsfiler med `sanitizeOps:false, sanitizeResources:false`.
- `git pull --no-rebase --no-edit` före varje push; merge-konflikter i köfiler: behåll båda sidor. Aldrig force-push.
- Rapporter om `next` kan läggas på `next` via en git worktree när raden ber om det.
