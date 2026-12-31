// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like SayFlowTests.
#if LUMEN_SCREEN_TOUR
import UIKit
import XCTest

/// T78 (Toby (moln), Deangelo 2026-12-13, D334/D335/D338): Angela Schrute's reading in the ear on the branch `next`.
/// Text in every way (write, paste, photo, file, link), Spela, pause, go on later from the right sentence ("Fortsätt
/// där du slutade" / "Fortsätt vid stycke N"), presses per sentence in a text of one stycke, a long text, and
/// without network. The time from the tap on Spela to the first sound is measured on the card: "Gör ljudet …" stands
/// while the reader waits for audio (`ReadingPlayer.phase == .waitingForAudio`), "Spelar i AirPods" once a file is
/// opened and played. Fake audio only (LUMEN_TEST_HEADER: x-earmind-test, silent mp3 of min(10, max(1, 0,02 s per
/// character)), D180: 0 ElevenLabs). No style, no "Skriv åt mig", no Sammanfatta: no model call (D323). Simulator
/// only (`scripts/apptest/t78.sh`), never a device test; the sound itself is the phone list's section 9.
@MainActor
final class D338ReadAloudTests: XCTestCase {
    private var app: XCUIApplication!
    private var springboard: XCUIApplication!
    private var started = Date()
    private var shots = 0
    private var log: [String] = []
    private var sections: [String] = []
    private var findings: [String] = []
    private var timings: [String] = []
    private var out: URL!

    /// Every run its own texts: sound that exists already is reused (D213), and the first sound must be made fresh.
    static let run = Int(Date().timeIntervalSince1970) % 1_000_000

    /// One stycke (no blank line), ten sentences of about 50 characters: the presses go per sentence (D338).
    static let oneParagraph = (1...10).map { n in
        "Punkt \(n) i körning \(run) om bladen."
    }.joined(separator: " ")

    /// Six stycken of three sentences (blank lines between): sentences 1–3 are stycke 1, 7–9 stycke 3, 16–18 stycke 6.
    static let sixParts = (1...6).map { part in
        (1...3).map { n in "Stycke \(part) mening \(n) körning \(run)." }.joined(separator: " ")
    }.joined(separator: "\n\n")

    /// A long text in stycken: 30 stycken of one sentence, about 1 100 characters (run 50026252083: 7 900 characters
    /// cost more than the test account has, and Spela was grey with "Fyll på", rightly).
    static let longText = (1...30).map { part in "Långt stycke \(part) körning \(run)." }.joined(separator: "\n\n")

    func testReadAloud() throws {
        continueAfterFailure = true
        let env = ProcessInfo.processInfo.environment
        guard let outPath = env["LUMEN_T78_OUT"] else { throw XCTSkip("T78 runs from scripts/apptest/t78.sh") }
        out = URL(fileURLWithPath: outPath)
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        addTeardownBlock { @MainActor [weak self] in self?.finish() }

        UIPasteboard.general.string = Self.longText
        launch()
        guard section("Första starten till Start", { firstStart() }) else { return }
        if env["LUMEN_T78_ONLY"] == "material" {
            // Run 50048278183: only the parts that did not get through (t78.sh T78_ONLY=material).
            section("Foto i ett tomt fält: Kolla texten › Spela i AirPods", { photo() })
            section("Foto efter en spelad text: sidan tar fältets plats (D350, F2)", { photoAfterPlayed() })
            section("Länk: Fler sätt i ett tomt fält › Klistra in länk (D350, D357)", { link() })
            section("Fil: Fler sätt i ett tomt fält › Lägg till fil (D350, D357)", { file() })
            return
        }
        section("Lång text: 30 stycken, tid till första ljudet, hopp framåt", { longPaste() })
        section("Skriva: en text i ett stycke, Spela, tryck per mening, Stoppa mitt i", { writeOneParagraph() })
        UIPasteboard.general.string = Self.sixParts
        section("Omstart: Fortsätt där du slutade från rätt mening", { continueAfterRelaunch(expectFirstPart: true) })
        section("Klistra in: sex stycken, Spela, paus i stycke 3, tryck per stycke, Avsluta", { pasteSixParts() })
        section("Fortsätt vid stycke N från rätt mening (utan omstart)", { continueSixParts() })
        section("Utan nät: Fortsätt och Senaste spelar sparat ljud", { offline() })
        section("Foto: Fota anteckningar (låtsassida) till Spela", { photo() })
        section("Länk: Klistra in länk (example.com) till Spela", { link() })
        section("Fil: Lägg till fil (T78-fil.txt) till Spela", { file() })
    }

    // MARK: Sections

    private func firstStart() -> Bool {
        guard wait(["Välkommen till EarMind"], 30) != nil else { return miss("Välkommen not shown") }
        tap(["Fortsätt"], "Fortsätt")
        if wait(["Senare"], 8) != nil { tap(["Senare"], "Senare") }
        pause(2)
        systemAlerts()
        goToStart()
        screen("start", "Start")
        return element("say.question").waitForExistence(timeout: 15) || miss("Start (say.question) not shown")
    }

    private var place: (sentence: Int, of: Int)? {
        // "Mening 5 av 9" (the player's place line; the sentences themselves never start with "Mening").
        // D344: Start's line under the button says the same words (`say.line.place`); that one is left out.
        let rows = app.debugDescription.split(separator: "\n").filter { !$0.contains("say.line.place") }.joined(separator: "\n")
        for line in Self.labels(in: rows, kind: "StaticText") where line.hasPrefix("Mening ") && line.contains(" av ") {
            let numbers = line.split { !$0.isNumber }.compactMap { Int($0) }
            if numbers.count >= 2 { return (numbers[0], numbers[1]) }
        }
        return nil
    }

    private var placeLine: String { place.map { "Mening \($0.sentence) av \($0.of)" } ?? "(no place)" }

    private func writeOneParagraph() -> Bool {
        openWrite()
        guard field.waitForExistence(timeout: 10) else { return miss("no field 'Säg i AirPods'") }
        stopOnCard()
        clearField() // run 50048278183: the long text was still in the field (39 sentences)
        guard focusField() else { return miss("the field got no keyboard") }
        field.typeText(Self.oneParagraph)
        pause(1)
        guard (fieldText ?? "").contains("Punkt 10 i körning") || (fieldText ?? "").contains("Punkt 10") else { return miss("the written text is not in the field: \((fieldText ?? "").prefix(60))") }
        screen("skriven", "A written text of one stycke")
        guard let seconds = playAndTime("skriva (10 meningar, 1 stycke)") else { return false }
        _ = seconds
        var ok = true
        // Pause at once, open the player, then 2 and 3 presses: per sentence in a text of one stycke (D338).
        Self.press(1); pause(1.5)
        guard openPlayer() else { return miss("the player did not open from the card's text") }
        let paused = place
        log.append("T78 one stycke, paused: \(placeLine)")
        let afterTwo = pressAndRead(2)
        log.append("T78 one stycke, after 2 presses: \(placeLine)")
        let afterTwoMore = pressAndRead(2)
        log.append("T78 one stycke, after 2 presses again: \(placeLine)")
        let afterThree = pressAndRead(3)
        log.append("T78 one stycke, after 3 presses: \(placeLine)")
        screen("ett-stycke-tryck", "The player after 1, 2, 2 and 3 presses")
        if let a = paused, let b = afterTwo, let c = afterTwoMore, let d = afterThree {
            if b.sentence != a.sentence + 1 || c.sentence != b.sentence + 1 {
                ok = miss("2 presses in a text of one stycke did not go one sentence on (\(a.sentence) → \(b.sentence) → \(c.sentence))")
            }
            // D343: three presses go to the sentence before, but after more than 3 s heard the sentence starts over.
            if d.sentence > c.sentence { ok = miss("3 presses went on (\(c.sentence) → \(d.sentence))") }
            if d.sentence == c.sentence { note("3 presses started sentence \(c.sentence) over instead of going back (D343: right after more than 3 s heard)") }
            if b.of != 10 { note("the player counts \(b.of) sentences in a text of 10") }
        } else {
            ok = miss("no 'Mening N av M' in the player")
        }
        // Leave it in the middle, paused: Avsluta keeps the place ("Du fortsätter från samma mening nästa gång").
        if paused != nil, (place?.sentence ?? 0) < 3 { _ = pressAndRead(2); _ = pressAndRead(2) }
        if isPlaying { Self.press(1); pause(1) }
        leftAt = place?.sentence
        log.append("T78 one stycke, left at: \(placeLine) (playing: \(isPlaying))")
        guard endInPlayer() else { return miss("no Avsluta in the player") }
        pause(2)
        answerReminder()
        goToStart()
        closeWrite()
        if let resume = resumeButton() {
            log.append("T78 resume after Avsluta: \(resume.identifier) '\(resume.label)', line '\(element("say.line.place").exists ? element("say.line.place").label : "-")'")
            if let left = leftAt, element("say.line.place").exists, !element("say.line.place").label.hasPrefix("Mening \(left) ") {
                ok = miss("the line under Fortsätt says '\(element("say.line.place").label)', it was left at sentence \(left)")
            }
        } else {
            ok = miss("no Fortsätt (say.play 'Fortsätt' or say.continue) after Avsluta in sentence \(leftAt ?? 0) of a text of one stycke (D338)")
        }
        screen("fortsatt-rad", "Start after Avsluta")
        return ok
    }

    private var leftAt: Int?

    private func continueAfterRelaunch(expectFirstPart: Bool) -> Bool {
        relaunch()
        closeWrite()
        guard let resume = resumeButton() else { return miss("no Fortsätt (say.play or say.continue) after the app was closed and opened") }
        log.append("T78 resume after relaunch: \(resume.identifier) '\(resume.label)'")
        var ok = true
        screen("fortsatt-efter-omstart", "Start after a relaunch")
        guard timed("Fortsätt efter omstart (sparat ljud)", tapping: resume) != nil else { return false }
        Self.press(1); pause(1.5)
        guard openPlayer() else { return miss("the player did not open") }
        log.append("T78 after Fortsätt: \(placeLine), left at \(leftAt.map(String.init) ?? "-")")
        if let left = leftAt, let now = place?.sentence {
            // From the sentence that was being read, from its beginning (D335). One sentence on is the time it took
            // to press pause (fake sentences are about one second).
            if now < left || now > left + 1 { ok = miss("Fortsätt started at sentence \(now), it was left at \(left)") }
            if now == left + 1 { note("Fortsätt: one sentence after the place (\(left) → \(now)); likely the pause came late") }
        } else {
            ok = miss("no place to compare (left at \(leftAt.map(String.init) ?? "-"), now \(placeLine))")
        }
        screen("fortsatt-spelare", "The player after Fortsätt")
        endInPlayer()
        pause(2)
        answerReminder()
        return ok
    }

    private var sixLeftAt: Int?

    private func pasteSixParts() -> Bool {
        goToStart()
        openWrite()
        clearField()
        let paste = element("say.paste")
        guard paste.waitForExistence(timeout: 8) else {
            log.append("buttons: \(Self.labels(in: app.debugDescription, kind: "Button").joined(separator: " | "))")
            return miss("no 'Klistra in' (say.paste) with an empty field and text on the clipboard")
        }
        keysDown()
        paste.tap()
        log.append("TAP Klistra in (say.paste)")
        allowPaste()
        pause(1.5)
        let pasted = fieldText ?? ""
        guard pasted.contains("Stycke 6 mening 3") else { return miss("the pasted text is not in the field: \(pasted.prefix(60))") }
        screen("klistrad", "Six stycken pasted")
        guard playAndTime("klistra in (6 stycken, 18 meningar)") != nil else { return false }
        var ok = true
        guard openPlayer() else { return miss("the player did not open") }
        // Stycke 3 is sentences 7–9: wait for sentence 8, then pause.
        let end = Date().addingTimeInterval(40)
        while (place?.sentence ?? 0) < 8, Date() < end { pause(0.3) }
        Self.press(1); pause(1.5)
        let paused = place
        log.append("T78 six stycken, paused: \(placeLine)")
        screen("sex-pausad", "Paused in stycke 3")
        if paused == nil || paused!.of != 18 { note("the player shows \(placeLine), expected 'Mening 8 av 18' or so") }
        // Two presses: the next stycke (stycke 4 starts at sentence 10).
        let next = pressAndRead(2)
        log.append("T78 six stycken, after 2 presses: \(placeLine)")
        // D338 steps by stycke in a Säg text of several stycken; Angela Schrute's next change (2026-12-13 15:15,
        // angela/spelare-karna) steps by sentence in every text. Either is right; which one is logged.
        if let next, let from = paused {
            if next.sentence == 10 { log.append("T78 2 presses: by stycke (D338)") }
            else if next.sentence == from.sentence + 1 { log.append("T78 2 presses: by sentence (Angela's change after D338)") }
            else { ok = miss("2 presses in a text of six stycken went from sentence \(from.sentence) to \(next.sentence): neither the next stycke (10) nor the next sentence") }
        }
        _ = pressAndRead(3)
        log.append("T78 six stycken, after 3 presses: \(placeLine)")
        // Back into stycke 3 for the place to leave (sentence 8), whatever 3 presses did.
        tapSentence(8)
        pause(1.5)
        if isPlaying { Self.press(1); pause(1.5) }
        sixLeftAt = place?.sentence
        log.append("T78 six stycken, left at: \(placeLine)")
        screen("sex-lamnad", "Where the text is left")
        guard endInPlayer() else { return miss("no Avsluta") }
        pause(2)
        answerReminder()
        return ok
    }

    private func continueSixParts() -> Bool {
        goToStart()
        closeWrite()
        guard let resume = resumeButton() else { return miss("no Fortsätt after Avsluta in stycke 3") }
        log.append("T78 resume: \(resume.identifier) '\(resume.label)'")
        var ok = true
        let part = sixLeftAt.map { ($0 - 1) / 3 + 1 }
        // "Fortsätt vid stycke N" (D338) or always "Fortsätt där du slutade" (Angela's change after D338).
        if resume.identifier == "say.continue", let part, part > 1, !resume.label.hasPrefix("Fortsätt vid stycke \(part)"), !resume.label.hasPrefix("Fortsätt där du slutade") {
            ok = miss("say.continue says '\(resume.label)', expected 'Fortsätt vid stycke \(part)' or 'Fortsätt där du slutade'")
        }
        screen("fortsatt-stycke", "Fortsätt vid stycke N")
        guard timed("Fortsätt vid stycke (sparat ljud)", tapping: resume) != nil else { return false }
        Self.press(1); pause(1.5)
        guard openPlayer() else { return miss("the player did not open") }
        log.append("T78 after Fortsätt vid stycke: \(placeLine), left at \(sixLeftAt.map(String.init) ?? "-")")
        if let left = sixLeftAt, let now = place?.sentence {
            if now < left || now > left + 1 { ok = miss("Fortsätt vid stycke started at sentence \(now), it was left at \(left)") }
        } else {
            ok = miss("no place to compare")
        }
        screen("fortsatt-stycke-spelare", "The player after Fortsätt vid stycke")
        // Leave it in stycke 5 for the offline part.
        tapSentence(13)
        pause(1)
        if isPlaying { Self.press(1); pause(1.5) }
        sixLeftAt = place?.sentence
        log.append("T78 six stycken, left at (for the offline part): \(placeLine)")
        endInPlayer()
        pause(2)
        answerReminder()
        return ok
    }

    private func offline() -> Bool {
        goToStart()
        closeWrite()
        guard network(on: false) else { return false }
        var ok = true
        if let resume = resumeButton() {
            log.append("T78 offline resume: \(resume.identifier) '\(resume.label)'")
            if let seconds = timed("utan nät: Fortsätt (sparat ljud)", tapping: resume) {
                if seconds > 3 { note("offline Fortsätt took \(String(format: "%.1f", seconds)) s to the first sound") }
                // Let it play on to the end of the text (stycke 5 and 6, about 12 s) and look at the card every 2 s.
                var lines: [String] = []
                let end = Date().addingTimeInterval(30)
                while Date() < end {
                    let card = Self.labels(in: app.debugDescription, kind: "StaticText").filter { $0.hasPrefix("Spelar") || $0.hasPrefix("Gör ljudet") || $0.hasPrefix("Ljudet") || $0.contains("nät") }
                    lines.append(String(format: "%4.0f s: %@", 30 - end.timeIntervalSinceNow, card.joined(separator: " | ")))
                    if card.isEmpty, !isPlaying { break }
                    pause(2)
                }
                log.append("T78 offline playing on:\n  " + lines.joined(separator: "\n  "))
                if lines.contains(where: { $0.contains("Gör ljudet") || $0.contains("Ljudet dröjer") }) { ok = miss("offline the card waited for sound of a text whose sound was fetched (K8?)") }
                screen("utan-nat-fortsatt", "Offline: Fortsätt played on")
                stopOnCard()
            } else {
                ok = false
            }
        } else {
            note("no say.continue offline (the six stycken may have been played to the end)")
        }
        // Senaste: the text of one stycke again, whole, from its saved sound.
        goToStart()
        closeWrite()
        let recent = app.descendants(matching: .any).matching(identifier: "say.recent")
            .matching(NSPredicate(format: "label CONTAINS[c] 'Punkt 1 i körning'")).firstMatch
        if recent.waitForExistence(timeout: 6) {
            if timed("utan nät: Senaste (sparat ljud)", tapping: recent) == nil { ok = false }
            pause(3)
            screen("utan-nat-senaste", "Offline: a recent text")
            stopOnCard()
        } else {
            let all = app.descendants(matching: .any).matching(identifier: "say.recent").allElementsBoundByIndex.map(\.label)
            ok = miss("no capsule in Senaste for the text of one stycke (capsules: \(all.joined(separator: " | ")))")
        }
        guard network(on: true) else { return false }
        return ok
    }

    private func longPaste() -> Bool {
        goToStart()
        openWrite()
        clearField()
        let paste = element("say.paste")
        guard paste.waitForExistence(timeout: 8) else { return miss("no 'Klistra in' (say.paste) for the long text") }
        keysDown()
        paste.tap()
        log.append("TAP Klistra in (say.paste), the long text")
        allowPaste()
        pause(2)
        let pasted = fieldText ?? ""
        log.append("T78 long text in the field: \(pasted.count) characters (pasted \(Self.longText.count))")
        guard pasted.contains("Långt stycke 30 körning") else { return miss("the long text is not whole in the field (\(pasted.count) characters)") }
        screen("lang-text", "A long text pasted")
        guard playAndTime("lång text (30 stycken, \(Self.longText.count) tecken)") != nil else { return false }
        var ok = true
        guard openPlayer() else { return miss("the player did not open") }
        log.append("T78 long text: \(placeLine)")
        if let p = place, p.of != 30 { note("the player counts \(p.of) sentences in a text of 30") }
        // Five stycken on with 2 presses each: the sound of stycke 6 must come (it is made while stycke 1 plays).
        for _ in 1...5 { Self.press(2); pause(0.8) }
        let jumped = Date()
        log.append("T78 long text after 5 × 2 presses: \(placeLine)")
        var waited = 0.0
        while !isPlaying, Date().timeIntervalSince(jumped) < 30 { pause(0.3) }
        waited = Date().timeIntervalSince(jumped)
        timings.append(String(format: "lång text: 5 stycken fram, till ljud: %.1f s (%@)", waited, isPlaying ? "spelar" : "inget ljud på 30 s"))
        if !isPlaying { ok = miss("no sound 30 s after jumping to stycke 6 of the long text") }
        screen("lang-hopp", "The long text after five jumps")
        endInPlayer()
        pause(2)
        answerReminder()
        return ok
    }

    private func photo() -> Bool {
        goToStart()
        openWrite()
        stopOnCard()
        clearField()
        log.append("T78 the field before the photo: \((fieldText ?? "").count) characters")
        let snap = element("say.snap")
        guard snap.waitForExistence(timeout: 8) else { return miss("no say.snap under Skriv") }
        keysDown()
        snap.tap()
        log.append("TAP say.snap (\(snap.label))")
        pause(2)
        systemAlerts()
        guard pickPhoto() else { return false }
        guard element("noteCheck.sheet").waitForExistence(timeout: 30) else { return miss("no 'Kolla texten' (noteCheck.sheet) after the photo") }
        pause(2)
        screen("foto-kolla", "Kolla texten")
        let direct = element("noteCheck.play")
        if direct.exists {
            // D344 (V1 of D338): "Spela i AirPods" right in Kolla texten.
            log.append("T78 Kolla texten has \(direct.label) (noteCheck.play)")
            return timed("foto (låtsassidan) via Kolla texten › Spela i AirPods", tapping: direct).map { _ in stopAfterLook("foto") } ?? false
        }
        guard let done = button("noteCheck.done"), done.isEnabled else { return miss("Klar (noteCheck.done) not tappable") }
        done.tap()
        log.append("TAP Klar (noteCheck.done)")
        _ = element("noteCheck.sheet").waitForNonExistence(timeout: 8)
        pause(1.5)
        let read = fieldText ?? ""
        log.append("T78 photo text in the field: \(read.prefix(120))")
        guard read.contains("Fotosyntesen") else { return miss("the photo's text is not in the field") }
        return playAndTime("foto (låtsassidan, 3 stycken)").map { _ in stopAfterLook("foto") } ?? false
    }

    /// D350 (F2 in run 50057442006): a text already played stays in Senaste; Kolla texten › Spela i AirPods plays only
    /// the page, which takes the field's place, with "Din förra text ligger i Senaste" (`say.share.replaced`) and
    /// `say.share.undo` under the field for six seconds.
    private func photoAfterPlayed() -> Bool {
        goToStart()
        openWrite()
        stopOnCard()
        clearField()
        guard focusField() else { return miss("the field got no keyboard") }
        let old = "Gammal text körning \(Self.run). Den spelades först."
        field.typeText(old)
        pause(1)
        guard (fieldText ?? "").contains("Gammal text") else { return miss("the old text is not in the field") }
        guard playAndTime("gammal text (2 meningar) före fotot") != nil else { return false }
        pause(1.5)
        stopOnCard()
        log.append("T78 the field before the photo: \((fieldText ?? "").prefix(80))")
        let snap = element("say.snap")
        guard snap.waitForExistence(timeout: 8) else { return miss("no say.snap with a played text in the field") }
        keysDown()
        snap.tap()
        log.append("TAP say.snap (\(snap.label))")
        pause(2)
        systemAlerts()
        guard pickPhoto() else { return false }
        guard element("noteCheck.sheet").waitForExistence(timeout: 30) else { return miss("no 'Kolla texten' after the photo") }
        pause(2)
        let play = element("noteCheck.play")
        guard play.waitForExistence(timeout: 5) else { return miss("no noteCheck.play in Kolla texten") }
        play.tap()
        mark("SPELA foto efter spelad text")
        log.append("TAP \(play.label) (noteCheck.play)")
        var ok = true
        let replaced = element("say.share.replaced")
        let seen = replaced.waitForExistence(timeout: 8)
        let undo = element("say.share.undo").exists
        log.append("T78 say.share.replaced \(seen ? "seen: \(replaced.label)" : "not seen in 8 s"); say.share.undo \(undo ? "seen" : "not seen")")
        if seen { screen("foto-ersatte", "Din förra text ligger i Senaste") } else { ok = miss("no say.share.replaced after the photo replaced a played text") }
        let playing = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Spelar i AirPods'")).firstMatch
        if !playing.waitForExistence(timeout: 60) { ok = miss("no 'Spelar i AirPods' 60 s after noteCheck.play") }
        pause(1.5)
        let card = Self.labels(in: app.debugDescription, kind: "StaticText").filter { $0.contains("Mening") }.prefix(3)
        log.append("T78 the card while playing: \(card.joined(separator: " | "))")
        stopOnCard()
        let read = fieldText ?? ""
        log.append("T78 the field after the photo: \(read.prefix(160))")
        if !read.contains("Fotosyntesen") { ok = miss("the page's text is not in the field") }
        if read.contains("Gammal text") { ok = miss("the played old text is still in the field with the page (F2 not fixed)") }
        if let recent = find(["Gammal text*"]) { log.append("T78 the old text is in Senaste: \(recent.label.prefix(60))") }
        return ok
    }

    private func link() -> Bool {
        goToStart()
        openWrite()
        clearField()
        guard openAddMenu() else { return false }
        guard tap(["Klistra in länk"], "Klistra in länk") else { return miss("no 'Klistra in länk' in the + menu") }
        let alertField = app.alerts.firstMatch.textFields.firstMatch
        guard alertField.waitForExistence(timeout: 5) else { return miss("no field in 'Klistra in länk'") }
        alertField.tap()
        alertField.typeText("https://example.com")
        tap(["Lägg till"], "Lägg till")
        let end = Date().addingTimeInterval(30)
        while !(fieldText ?? "").localizedCaseInsensitiveContains("example"), Date() < end { pause(0.5) }
        let read = fieldText ?? ""
        log.append("T78 link text in the field: \(read.prefix(160))")
        screen("lank", "The page's text in the field")
        guard read.localizedCaseInsensitiveContains("example") else {
            let lines = Self.labels(in: app.debugDescription, kind: "StaticText").suffix(12)
            return miss("the page's text did not come in 30 s (\(lines.joined(separator: " | ")))")
        }
        return playAndTime("länk (example.com)").map { _ in stopAfterLook("lank") } ?? false
    }

    private func file() -> Bool {
        goToStart()
        openWrite()
        clearField()
        guard openAddMenu() else { return false }
        guard tap(["Lägg till fil"], "Lägg till fil") else { return miss("no 'Lägg till fil' in the + menu") }
        pause(3)
        screen("filval", "The file picker", counts: false)
        // The script put T78-fil.txt in "På min iPhone". The picker opens on Senaste or Bläddra.
        var item = wait(["T78-fil*"], 5)
        if item == nil {
            for place in ["Bläddra", "Browse"] { if let tab = find([place]), tab.isHittable { tab.tap(); pause(2); break } }
            for place in ["På min iPhone", "On My iPhone"] { if let row = find([place]), row.isHittable { row.tap(); pause(2); break } }
            item = wait(["T78-fil*"], 8)
        }
        guard let item else {
            log.append("picker texts: \(Self.labels(in: app.debugDescription, kind: "StaticText").prefix(30).joined(separator: " | "))")
            log.append("picker cells: \(app.cells.allElementsBoundByIndex.map(\.label).prefix(20).joined(separator: " | "))")
            screen("filval-utan-fil", "The file picker without T78-fil", counts: false)
            closeSheet()
            note("the file picker did not show T78-fil.txt in the Simulator; the file path is a phone row (9q)")
            return true
        }
        item.tap()
        log.append("TAP \(item.label)")
        if let open = wait(["Öppna", "Open"], 2), open.isHittable { open.tap() }
        let end = Date().addingTimeInterval(15)
        while !(fieldText ?? "").contains("Filtext"), Date() < end { pause(0.5) }
        let read = fieldText ?? ""
        log.append("T78 file text in the field: \(read.prefix(120))")
        guard read.contains("Filtext") else { return miss("the file's text did not come into the field") }
        return playAndTime("fil (T78-fil.txt)").map { _ in stopAfterLook("fil") } ?? false
    }

    // MARK: Spela and the time to the first sound

    /// Spela (`say.play`) and the time to the first sound.
    private func playAndTime(_ what: String) -> Double? {
        keysDown()
        let play = element("say.play")
        guard play.waitForExistence(timeout: 8) else { _ = miss("no Spela (say.play)"); return nil }
        let end = Date().addingTimeInterval(5)
        while !play.isEnabled, Date() < end { pause(0.3) }
        log.append("T78 Spela: \(play.label)")
        return timed(what, tapping: play)
    }

    /// Taps `element` and waits for "Spelar i AirPods" on the card; the seconds, also in `timings`.
    private func timed(_ what: String, tapping element: XCUIElement) -> Double? {
        if !element.isHittable { app.swipeUp(velocity: .slow); pause(0.5) }
        // Run 50026252083: a paused card from the text before still said "Spelar i AirPods …, pausad", and the clock
        // stopped at once (0,9 s). Stop what plays first.
        if app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Spelar i AirPods'")).firstMatch.exists {
            log.append("T78 something played before the tap; stopping it first")
            stopOnCard()
        }
        let t0 = Date()
        element.tap()
        mark("SPELA \(what)")
        var sawMaking = false
        var controlCheck = false
        var tStart = t0
        let playing = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Spelar i AirPods'")).firstMatch
        let making = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Gör ljudet'")).firstMatch
        let end = Date().addingTimeInterval(60)
        while Date() < end {
            if playing.exists { break }
            if making.exists { sawMaking = true }
            if !controlCheck, find(["Styr med dina AirPods"]) != nil {
                controlCheck = true
                for _ in 1...3 { if let skip = wait(["Hoppa över"], 5) { skip.tap() } }
                tap(["Starta ändå", "Spela"], "Start on the control check", quiet: true)
                tStart = Date()
                log.append("T78 the control check came first; the clock starts again after it")
            }
            pause(0.1)
        }
        let seconds = Date().timeIntervalSince(tStart)
        mark("SOUND \(what)")
        guard playing.exists else {
            let lines = Self.labels(in: app.debugDescription, kind: "StaticText").prefix(20)
            timings.append(String(format: "%@: inget ljud på 60 s", what))
            screen("inget-ljud", "No sound 60 s after Spela", counts: false)
            _ = miss("no 'Spelar i AirPods' 60 s after Spela (\(what)): \(lines.joined(separator: " | "))")
            return nil
        }
        let line = String(format: "%@: %.1f s från tryck till Spelar i AirPods%@", what, seconds, sawMaking ? " (Gör ljudet syntes först)" : "")
        timings.append(line)
        log.append("T78 TIME " + line)
        return seconds
    }

    private func stopAfterLook(_ name: String) -> Bool {
        pause(1.5)
        screen("spelar-\(name)", "Playing")
        stopOnCard()
        return true
    }

    /// D344: with a saved place for the text in the field the main button says "Fortsätt" (`say.play`, with
    /// `say.line.place` and "Börja om" under it); a text not in the field goes on from Senaste (`say.continue`).
    private func resumeButton() -> XCUIElement? {
        let end = Date().addingTimeInterval(8)
        repeat {
            let play = element("say.play")
            if play.exists, play.label.hasPrefix("Fortsätt") { return play }
            let cont = element("say.continue")
            if cont.exists { return cont }
            pause(0.5)
        } while Date() < end
        log.append("resumeButton: say.play '\(element("say.play").exists ? element("say.play").label : "-")', buttons \(Self.labels(in: app.debugDescription, kind: "Button").prefix(25).joined(separator: " | "))")
        return nil
    }

    /// The player's end: "Avsluta" (D338) or "Stoppa" (`reading.stop`, Angela Fable's next landing).
    @discardableResult
    private func endInPlayer() -> Bool {
        let stop = element("reading.stop")
        if stop.exists, stop.isHittable { stop.tap(); log.append("TAP reading.stop"); return true }
        if let end = find(["Avsluta"]), end.isHittable { end.tap(); log.append("TAP Avsluta"); return true }
        // D344: the text plays on its card on Start, with Stoppa; the place is kept as with Avsluta.
        guard let stopCard = find(["Stoppa"]), stopCard.isHittable else { return miss("no Stoppa, Avsluta or reading.stop") }
        stopCard.tap()
        log.append("TAP Stoppa on the card")
        return true
    }

    // MARK: The player

    /// The card's text is a button that opens the player ("Öppnar spelaren med meningarna").
    private func openPlayer() -> Bool {
        if place != nil { return true }
        let candidates = app.buttons.allElementsBoundByIndex.filter { button in
            let label = button.label
            guard !button.identifier.hasPrefix("say.") else { return false } // Senaste and Fortsätt have the same words
            return label.hasPrefix("Punkt 1 i körning") || label.hasPrefix("Stycke 1 mening") || label.hasPrefix("Långt stycke")
                || label.hasPrefix("Fotosyntesen") || label.localizedCaseInsensitiveContains("example")
        }
        for candidate in candidates where candidate.exists && candidate.isHittable {
            candidate.tap()
            log.append("TAP the card's text (\(candidate.label.prefix(30)))")
            let end = Date().addingTimeInterval(5)
            while place == nil, Date() < end { pause(0.3) }
            if place != nil { return true }
        }
        log.append("openPlayer: buttons \(Self.labels(in: app.debugDescription, kind: "Button").prefix(30).joined(separator: " | "))")
        return false
    }

    /// A tap on a sentence in the player plays from it.
    private func tapSentence(_ n: Int) {
        let sentence = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Stycke \((n - 1) / 3 + 1) mening \((n - 1) % 3 + 1) körning")).firstMatch
        if sentence.exists, sentence.isHittable { sentence.tap(); log.append("TAP sentence \(n) in the player") } else {
            log.append("sentence \(n) not tappable in the player; pressing on instead")
        }
    }

    /// On the card "Spelar i AirPods, en gång" (", pausad" when paused); in the player "Spelar i AirPods" or "Pausad".
    private var isPlaying: Bool {
        let tree = app.debugDescription
        return tree.contains("label: 'Spelar i AirPods") && !tree.contains(", pausad") && !tree.contains("label: 'Pausad'")
    }

    /// A press and the place right after it (fake sentences are about a second long, so it is read at once).
    private func pressAndRead(_ n: Int) -> (sentence: Int, of: Int)? {
        Self.press(n)
        pause(0.6)
        let now = place
        log.append("T78 press \(n): \(now.map { "Mening \($0.sentence) av \($0.of)" } ?? "-"), playing \(isPlaying)")
        return now
    }

    // MARK: Network (the runner switches it, as in T36)

    private func network(on: Bool) -> Bool {
        let name = on ? "t78-net-on" : "t78-net-off"
        let done = out.appendingPathComponent(name + ".done")
        try? FileManager.default.removeItem(at: done)
        try? "\(Date())\n".write(to: out.appendingPathComponent(name + ".request"), atomically: true, encoding: .utf8)
        mark(on ? "NET-ON request" : "NET-OFF request")
        let end = Date().addingTimeInterval(90)
        while Date() < end {
            if FileManager.default.fileExists(atPath: done.path) {
                mark(on ? "NET-ON done" : "NET-OFF done")
                pause(on ? 20 : 6)
                return true
            }
            pause(2)
        }
        return miss("\(name): the runner did not answer in 90 s")
    }

    // MARK: Start, the field and the menus

    private var field: XCUIElement {
        let byLabel = app.textFields.matching(NSPredicate(format: "label BEGINSWITH[c] 'Säg i AirPods'")).firstMatch
        if byLabel.exists { return byLabel }
        return app.textViews.matching(NSPredicate(format: "label BEGINSWITH[c] 'Säg i AirPods'")).firstMatch
    }

    private var fieldText: String? { field.exists ? field.value as? String : nil }

    private func openWrite() {
        guard !field.waitForExistence(timeout: 3) else { return } // D344: the field stands open from the start
        let write = element("say.choice.write")
        _ = element("say.question").waitForExistence(timeout: 15)
        guard write.exists else { log.append("no field and no say.choice.write"); return }
        for attempt in 1...3 {
            guard write.waitForExistence(timeout: 10), write.isHittable else { pause(2); continue }
            write.tap()
            log.append("TAP Skriv (say.choice.write), try \(attempt)")
            if field.waitForExistence(timeout: 10) { return }
        }
    }

    private func closeWrite() {
        keysDown()
        let close = element("say.choice.close")
        if close.exists, close.isHittable { close.tap(); log.append("TAP the write card's ×"); pause(1) }
    }

    private func focusField() -> Bool {
        for _ in 0..<3 {
            guard field.exists else { return false }
            if field.isHittable { field.tap() } else { field.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
            let end = Date().addingTimeInterval(4)
            repeat { if app.keyboards.count > 0 { pause(0.5); return true }; pause(0.5) } while Date() < end
        }
        return false
    }

    /// Empty field: Markera alla and delete; else deletes.
    private func clearField() {
        guard field.exists, !(fieldText ?? "").isEmpty, (fieldText ?? "") != "Säg i AirPods" else { return }
        if let clear = find(["Rensa texten"]), clear.isHittable {
            clear.tap(); pause(1)
            log.append("clearField (Rensa texten): \((fieldText ?? "").count) characters left")
            if (fieldText ?? "").count < 5 { return }
        }
        guard focusField() else { log.append("clearField: no keyboard"); return }
        field.press(forDuration: 1.0)
        if let all = wait(["Markera alla", "Select All"], 2) {
            all.tap(); pause(0.5)
            field.typeText(XCUIKeyboardKey.delete.rawValue)
        } else {
            field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.95)).tap()
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: (fieldText ?? "").count + 5))
        }
        pause(1)
        log.append("clearField: \((fieldText ?? "").count) characters left")
    }

    private func keysDown() {
        let done = app.buttons.matching(NSPredicate(format: "label ==[c] 'Klar'")).firstMatch
        if done.exists, done.isHittable { done.tap(); pause(1) }
        if app.keyboards.count > 0 { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.07)).tap(); pause(1) }
    }

    /// D344: file and link are rows in the sheet Uppspelning (`say.change`, "Ändra"); before it, Mer › +.
    private func openAddMenu() -> Bool {
        keysDown()
        // D350 (F3), D357: with an empty field the line "Fler sätt" (`say.choice.material`) is last in the card.
        let material = element("say.choice.material")
        if (fieldText ?? "").count < 5 || (fieldText ?? "") == "Säg i AirPods" || material.exists {
            if material.waitForExistence(timeout: 5) {
                if !material.isHittable { app.swipeUp(velocity: .slow); pause(0.5) }
                // D357: the row is "Fler sätt" now (same identifier). T36 (run 50474951862): a tap in the middle of a
                // menu row opened nothing; tap its right part, then the element.
                for n in 1...2 {
                    if n == 1 { material.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)).tap() } else { material.tap() }
                    log.append("TAP Fler sätt (say.choice.material, try \(n)): \(material.label)")
                    pause(1)
                    if wait(["Lägg till fil"], 4) != nil {
                        screen("fler-satt", "The menu Fler sätt with an empty field (D357)")
                        return true
                    }
                }
                note("say.choice.material opened no menu with 'Lägg till fil'")
            } else {
                note("with an empty field there is no say.choice.material (D350)")
            }
        }
        let change = element("say.change")
        if !change.waitForExistence(timeout: 3) {
            // Run 50048278183: with an empty field there is no "Ändra" (the line under Spela comes with a text), so
            // file and link cannot be reached from Säg. A word in the field first; the material comes after it.
            note("with an empty field 'Lägg till fil' and 'Klistra in länk' cannot be reached (no say.change); a word is written first")
            if focusField() { field.typeText("Läs. "); pause(1) }
            keysDown()
        }
        if change.waitForExistence(timeout: 5) {
            if !change.isHittable { app.swipeUp(velocity: .slow); pause(0.5) }
            change.tap(); log.append("TAP Ändra (say.change)")
            _ = element("say.playback").waitForExistence(timeout: 5)
            pause(1)
            // Kelly §19.6: the rows lie under "Mer", one row with an arrow until it is tapped (52852906703).
            if wait(["Lägg till fil"], 2) == nil {
                if !element("say.more").isHittable { element("say.playback").swipeUp(velocity: .slow); pause(0.7) }
                let fold = element("say.more")
                if fold.exists { fold.tap(); log.append("TAP Mer (say.more)"); pause(1) }
            }
            if wait(["Lägg till fil"], 2)?.isHittable != true { element("say.playback").swipeUp(velocity: .slow); pause(1) }
            return wait(["Lägg till fil"], 3) != nil || miss("no 'Lägg till fil' in the sheet Uppspelning")
        }
        let more = element("say.more")
        if find(["Lägg till material"]) == nil, more.waitForExistence(timeout: 5) {
            if !more.isHittable { app.swipeUp(velocity: .slow); pause(0.5) }
            more.tap(); log.append("TAP Mer (say.more)"); pause(1)
        }
        guard let plus = wait(["Lägg till material"], 5) else { return miss("no 'Lägg till material' under Mer") }
        if !plus.isHittable { app.swipeUp(velocity: .slow); pause(0.5) }
        plus.tap()
        log.append("TAP Lägg till material (+)")
        pause(1)
        return true
    }

    /// iOS asks before the app reads the clipboard ("Tillåt klistra in").
    private func allowPaste() {
        let words = ["Tillåt klistra in", "Allow Paste", "Tillåt"]
        for container in [springboard!, app!] {
            for word in words {
                let button = container.buttons[word]
                if button.waitForExistence(timeout: 2) { button.tap(); log.append("TAP \(word) (paste permission)"); return }
            }
        }
        log.append("no paste permission question")
    }

    private func pickPhoto() -> Bool {
        let deadline = Date().addingTimeInterval(60)
        var photos: [XCUIElement] = []
        repeat {
            photos = app.images.allElementsBoundByIndex.filter { $0.exists && $0.frame.width > 40 && $0.frame.height > 40 && $0.frame.width < 250 }
            if photos.isEmpty { pause(0.5) }
        } while photos.isEmpty && Date() < deadline
        screen("bildval", "The photo library", counts: false)
        if let first = photos.first {
            first.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            log.append("picked: \(first.label)")
        } else {
            // Run 50026252083: the iOS 26 library ("Privat tillgång till bilder") showed its grid but no image in the
            // tree. The page t78.sh added is the newest, the grid's first cell under the banner.
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.17, dy: 0.43)).tap()
            log.append("picked: the grid's first cell by its place (no image elements)")
        }
        pause(2)
        if element("noteCheck.sheet").exists { return true }
        for container in [app!, springboard!] {
            for word in ["Lägg till", "Add", "Klar", "Done", "Välj", "Choose", "Använd foto", "Use Photo"] {
                let button = container.buttons[word]
                if button.exists, button.isHittable { button.tap(); log.append("TAP \(word) in the picker"); return true }
            }
        }
        if element("noteCheck.sheet").waitForExistence(timeout: 5) { return true }
        screen("bildval-efter", "The picker after the tap", counts: false)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.09, dy: 0.12)).tap() // its ×
        pause(1)
        return miss("the photo could not be picked in the Simulator's library (the photo path is phone row 9o)")
    }

    private func stopOnCard() {
        for _ in 1...3 {
            if let stop = find(["Stoppa"]), stop.isHittable { stop.tap(); log.append("TAP Stoppa") }
            pause(2)
            if text(starting: "Spelar i AirPods") == nil { break }
        }
        answerReminder()
    }

    private func answerReminder() {
        guard wait(["Vill du ha en påminnelse?"], 3) != nil else { return }
        if let notNow = find(["Inte nu"]) { notNow.tap() }
        pause(1)
    }

    private func goToStart() {
        for _ in 0..<5 {
            answerReminder()
            if element("say.question").exists, find(["Avsluta"])?.isHittable != true { return }
            let hide = element("reading.hide") // D345
            if hide.exists, hide.isHittable { hide.tap(); pause(1); continue }
            if let back = find(["Tillbaka till Start"]), back.isHittable { back.tap(); pause(1); continue }
            if app.alerts.firstMatch.exists { app.alerts.firstMatch.buttons.element(boundBy: 0).tap(); pause(1); continue }
            if !tap(["Avbryt", "Stäng", "Klar"], "back to Start", quiet: true) { app.swipeDown(velocity: .fast) }
            pause(1)
        }
    }

    private func closeSheet() {
        if !tap(["Avbryt", "Cancel", "Stäng", "Close"], "close the sheet", quiet: true) { app.swipeDown(velocity: .fast) }
        pause(1)
    }

    // MARK: Helpers

    private static func press(_ n: Int) {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterPostNotification(center, CFNotificationName("earmind.test.press.\(n)" as CFString), nil, nil, true)
    }

    private func launch() {
        app?.terminate()
        app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE", "-NoteScanMock", "1", "-consent.ai.answer", "yes"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
        app.launchEnvironment["LUMEN_TEST_PRESSES"] = "1"
        app.launch()
        log.append("launched (LUMEN_TEST_HEADER=1, -NoteScanMock 1)")
    }

    private func relaunch() {
        launch()
        _ = element("say.question").waitForExistence(timeout: 20)
        pause(1)
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    private func button(_ id: String) -> XCUIElement? {
        let found = app.buttons[id]
        return found.waitForExistence(timeout: 5) ? found : nil
    }

    @discardableResult
    private func section(_ name: String, _ body: () -> Bool) -> Bool {
        let t0 = Date()
        log.append("=== \(name)")
        let ok = body()
        let line = String(format: "%@ %@: %.0f s", ok ? "OK " : "FEL", name, Date().timeIntervalSince(t0))
        sections.append(line)
        log.append(line)
        writeLog()
        if !ok {
            screen("fel-\(sections.count)", "Section failed: \(name)", counts: false)
            XCTFail("[t78] \(name)")
        }
        return ok
    }

    @discardableResult
    private func miss(_ what: String) -> Bool {
        log.append("MISS: \(what)")
        findings.append("FEL: " + what)
        return false
    }

    private func note(_ what: String) {
        findings.append("Oklart: " + what)
        log.append("UNCLEAR: \(what)")
    }

    private func mark(_ what: String) {
        log.append(String(format: "MARK %@ at %@ (%.1f s)", what, ISO8601DateFormatter().string(from: Date()), Date().timeIntervalSince(started)))
    }

    private func text(starting prefix: String) -> String? {
        Self.labels(in: app.debugDescription, kind: "StaticText").first { $0.hasPrefix(prefix) }
    }

    private func find(_ labels: [String]) -> XCUIElement? {
        for label in labels {
            let predicate = label.hasSuffix("*")
                ? NSPredicate(format: "label BEGINSWITH[c] %@", String(label.dropLast()))
                : NSPredicate(format: "label ==[c] %@", label)
            let button = app.buttons.matching(predicate).firstMatch
            if button.exists { return button }
            let any = app.descendants(matching: .any).matching(predicate).firstMatch
            if any.exists { return any }
        }
        return nil
    }

    private func wait(_ labels: [String], _ timeout: TimeInterval) -> XCUIElement? {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if let element = find(labels) { return element }
            pause(0.25)
        } while Date() < end
        return nil
    }

    @discardableResult
    private func tap(_ labels: [String], _ step: String, quiet: Bool = false) -> Bool {
        guard let element = wait(labels, quiet ? 1.5 : 6), element.exists else {
            if !quiet { log.append("MISS: \(step): '\(labels[0])' not found") }
            return false
        }
        if element.isHittable { element.tap() } else { element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
        log.append(String(format: "TAP at %6.1f s: %@", Date().timeIntervalSince(started), step))
        return true
    }

    private func systemAlerts() {
        for _ in 0..<2 {
            let alert = springboard.alerts.firstMatch
            guard alert.waitForExistence(timeout: 2) else { return }
            log.append("SYSTEM ALERT: \(alert.label)")
            let allow = ["Tillåt", "Allow", "OK", "Tillåt full åtkomst", "Allow Full Access", "Tillåt när appen används"]
            if let button = allow.lazy.map({ alert.buttons[$0] }).first(where: { $0.exists }) { button.tap() } else {
                alert.buttons.element(boundBy: alert.buttons.count - 1).tap()
            }
        }
    }

    private func screen(_ name: String, _ note: String, counts: Bool = true) {
        if counts { shots += 1 }
        pause(0.5)
        let fileName = String(format: "t78-%02d-%@", shots, name)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = fileName
        attachment.lifetime = .keepAlways
        add(attachment)
        let tree = app.debugDescription
        log.append(String(format: "SCREEN %@ at %6.1f s — %@", fileName, Date().timeIntervalSince(started), note))
        log.append("  texts: " + Self.labels(in: tree, kind: "StaticText").prefix(40).joined(separator: " | "))
        log.append("  buttons: " + Self.labels(in: tree, kind: "Button").prefix(30).joined(separator: " | "))
    }

    nonisolated static func labels(in tree: String, kind: String) -> [String] {
        tree.split(separator: "\n").compactMap { line -> String? in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix(kind + ","), let start = trimmed.range(of: "label: '") else { return nil }
            let rest = trimmed[start.upperBound...]
            guard let end = rest.range(of: "'", options: .backwards), end.lowerBound > rest.startIndex else { return nil }
            let label = String(rest[..<end.lowerBound])
            return label.isEmpty ? nil : label
        }
    }

    private func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }

    @discardableResult
    private func writeLog() -> String {
        var lines = ["T78 (simulator, inte enhet), x-earmind-test=1, låtsasljud", "", "Avsnitt:"] + sections
        lines += ["", "Tid från tryck till Spelar i AirPods (UI-avläsning, ca 0,1–0,4 s upplösning):"] + (timings.isEmpty ? ["(ingen)"] : timings.map { "- " + $0 })
        lines += ["", "Fynd:"] + (findings.isEmpty ? ["(inga)"] : findings.map { "- " + $0 }) + ["", "Log:"] + log + [""]
        let text = lines.joined(separator: "\n")
        try? text.write(to: out.appendingPathComponent("t78-log.txt"), atomically: true, encoding: .utf8)
        return text
    }

    private func finish() {
        let text = writeLog()
        let summary = XCTAttachment(string: text)
        summary.name = "t78-log"
        summary.lifetime = .keepAlways
        add(summary)
    }
}
#endif
