# Startprompter (D342, 2026-12-17)

Deangelo kan inte längre skriva i sessionerna (claude.ai låter inte webbläsarpanelen klicka eller skriva).
Därför får varje session en stående prompt som Aron klistrar in en gång. Sedan jobbar sessionen själv
genom sin kö och väcker sig själv med send_later. Deangelo styr bara genom repot: rader i
`prompts/queue/<namn>.md` och beslut i `docs/DECISIONS.md`.

## Gemensamt (står i varje prompt)
- Varje gång du vaknar: `git pull`, finns `prompts/queue/PAUS.md` → gör klart det du håller på med, pusha, schemalägg inget mer.
- Ta översta öppna raden i din kö. Main är släppkandidat 1.0 (D313); ny utveckling på grenen `next` (D334), fokus uppläsningen i örat och designen (D335).
- Spara tokens: läs bara filer du behöver, inga hjälpagenter, inga Superpowers, hela testsviten bara före landning.
- 0 ElevenLabs och inga riktiga modellanrop i tester (D180, D323).
- Frågor till Deangelo: skriv dem i rapporten under "Till Deangelo" och ta nästa rad i kön under tiden. Svaret kommer som D-rad.
- Väck dig själv med send_later: om 2 timmar när du väntar på ett bygge eller ett svar, annars direkt vidare. Tom kö: en sista väckning om 6 timmar, sedan stopp.

## Angela Schrute (Opus 5.5, Medium)
```
Ny arbetsform (docs/SESSIONSTART.md, D342): Deangelo kan inte längre skriva här, så du jobbar själv genom prompts/queue/angela.md och väcker dig själv med send_later. Läs docs/SESSIONSTART.md och följ "Gemensamt". Börja med D340 på next i ordningen: (1) telefonens röst tar över när ljudet inte kommer, annars "Ljudet gick inte att göra. Öppna EarMind."; (2) tre tryck = förra meningen, mer än 3 s in: början av meningen; (3) Dela till EarMind (delningsförlängning, öppnar texten i Säg med Spela överst, appgruppen group.se.earmind.app, inga nya datatyper). En punkt i taget, egen gren från next, landa i next när bygget är grönt, rapport, STATUS, telefonrader i docs/test/testflight-provlista.md avsnitt 9, push. Effort: medium.
```

## Angela Fable (Opus 5.5, Medium)
```
Ny arbetsform (docs/SESSIONSTART.md, D342): Deangelo kan inte längre skriva här, så du jobbar själv genom prompts/queue/angela-fable.md och väcker dig själv med send_later. Läs docs/SESSIONSTART.md och följ "Gemensamt". Din punkt: Säg-skärmen och spelaren på next enligt Kellys docs/design/genomgang-1-1.md (Säg först), sedan vyn för Dela till EarMind när Angela Schrutes förlängning finns. Rör inte ljudlogiken. Egen gren från next, landa i next, bilder i rapporten, push. Effort: medium.
```

## Kelly (Sonnet 5.5, Medium)
```
Ny arbetsform (docs/SESSIONSTART.md, D342): Deangelo kan inte längre skriva här, så du jobbar själv genom prompts/queue/kelly.md och väcker dig själv med send_later. Läs docs/SESSIONSTART.md och följ "Gemensamt". Din punkt: design för Dela till EarMind (sv/en) till Fable och Schrute, sedan granska Fables Säg-skärm mot genomgang-1-1.md när den landat på next. Ke78 publiceras inte förrän Deangelo skriver namnet som D-rad. Effort: medium.
```

## Oscar (Sonnet 5.5, Medium)
```
Ny arbetsform (docs/SESSIONSTART.md, D342): Deangelo kan inte längre skriva här, så du jobbar själv genom prompts/queue/oscar.md och väcker dig själv med send_later. Läs docs/SESSIONSTART.md och följ "Gemensamt". Din punkt: granska det som landar på next i uppläsningen (D340) utan riktiga anrop, fynd med ägare i reports/qa/. Väck dig var 4:e timme, inte oftare. Effort: medium.
```

## Toby (Sonnet 5.5, Medium)
```
Ny arbetsform (docs/SESSIONSTART.md, D342): Deangelo kan inte längre skriva här, så du jobbar själv genom prompts/queue/toby.md och väcker dig själv med send_later. Läs docs/SESSIONSTART.md och följ "Gemensamt". Din punkt: testa uppläsningen på next i simulatorn med låtsasljud (D340 när den landar), mät tid till första ljudet, telefonrader till Arons lista. Väck dig var 4:e timme, inte oftare. Effort: medium.
```

## Kevin (Opus 5.5, Medium)
Behöver inte startas förrän Aron har satt den nya Supabase-token. Då:
```
Token klar. Kör driftsättningslistan (kevin-release.yml) i ordningen D327. Säg sedan till Aron i rapporten när Anthropic-nyckeln får sättas. Följ docs/SESSIONSTART.md "Gemensamt". Effort: medium.
```
