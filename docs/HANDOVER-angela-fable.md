# Överlämning: Angela Fable (moln), 2026-12-28 ca 14:00 UTC

Till nästa Angela Fable-session. Den förra överlämningen (2026-11-15) finns i git-historiken.

## Pågår: 1.1 nästa 42, 43, 44 (Deangelo 28 dec, next 8f23fb3a)

Kod på `fable/next-1-1f` (bd7dd351, next inmergad), **inte landad i `next`**. Alla tre är märkta "(Angela Fable tar 28 dec)" i `docs/design/genomgang-1-1.md`.

- **42 Starta prov sekundär:** `RepetitionHomeSection.swift`, där knappen tonas ned när fältet har text (`sayHoldsTheStage`). Den har `.bordered`, kapselform och en accentkant på 1,5 pt. Bevis: bild `repSayText` i ljust och mörkt.
- **43 Lägg till mer:** ny `SayStartText.addMoreHeading` ("Lägg till mer" / "Add more", i en.json och compiler.json) som rubrik i bandet (`SayBandViews.swift`). Knappen "Lägg till en text till" är kvar. `docs/HJALP.md` rad 34 nämner båda. Nytt test `LumenTests/P43AddMoreHeadingTests.swift`. `K33HelpNamesTests` ska hålla. Bevis: bild `repSayLater` sv/en.
- **44 Skolans prov-kort:** `PublishViews.swift` `SchoolExamsView.row`. Vid tillgänglighetsstorlekar är kortet en VStack med Lägg till under. Ny bildscen `repSchoolsCards` (`stagedScrolled: true` skrollar till Kommande prov). Bevis: `repSchoolsCards` i största text.

**Körningar:** iOS-bygget 52327206455 **grönt**. Bildkörning def försök 2 = 52342179513 (17:00; försök 1 fick ingen runner). Bilderna tas med `scratchpad/p42-step.sh`, ett steg per väckning (plan `p42-plan.txt`: först `def` = repSayText och repSayLater i ljust och mörkt, sedan `ax` = repSchoolsCards och repSchools i största text). Grenarna heter `fable/screens-p42-<namn>-c<försök>`. Är scratchpaden borta: kör `fable-screens.yml` själv (`gh workflow run fable-screens.yml --ref fable/next-1-1f -f branch=<ny gren> -f device="iPhone 17 Pro" -f text_size=... -f screens="..." -f languages="sv en" -f appearances="light dark"`), en körning i taget (D217).

**När bygget är grönt och bilderna är bra:**
1. Kontrollera `git merge-base --is-ancestor origin/next HEAD`.
2. Pusha `git push origin HEAD:next`.
3. Stryk 42–44 med formatet `~~**Fable**~~ klar … → report` och texten inom `~~`.
4. Skriv rapporten `reports/2026-12-28-HHMM-angela-fable-1-1-nasta-42-44.md`.
5. Uppdatera STATUS och min rad på tavlan.
6. Lägg till rader (skriv aldrig över) i köerna för Kelly, Toby och angela-fable.
7. Skicka meddelanden till Kelly (`session_01Pb1HG91PQFHjhJ97bHuAkn`) och Toby (`session_01Pb1HGAj7AXADZnr89bTdwb`).

## Regler att komma ihåg

- Schrute gör 38–41 och 45 samtidigt, bland annat `docs/HJALP.md`. Mergea next ofta och lös konflikter genom att behålla båda sidor.
- Rör inte punkt 37 (Schrute).
- Containern startas om när sessionen är ledig. Kör därför långa kedjor ett steg per väckning, inte som nohup.
- GitHub saknar ibland runner: körningen blir "cancelled" efter cirka 15 minuter. Kör om med `rerun-failed-jobs`.
- Avsluta med send_later så länge något är kvar. Är inget kvar: skriv det på tavlan och boka inget.
