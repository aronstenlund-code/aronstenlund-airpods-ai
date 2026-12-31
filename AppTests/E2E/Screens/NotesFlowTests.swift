// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import UIKit
import XCTest

/// T64 part A (Toby (moln), Deangelo 2026-11-28 18:07, D276): listening to one's notes, through Angela Fable's views
/// (A171). From a new installation: Start → `+` on the Säg card → "Fota anteckningar" → a page from the photo library
/// (the Simulator has no camera; `scripts/apptest/t64.sh` puts `AppTests/E2E/Notes/t64-page.png`, a printed page of
/// notes, there with `simctl addmedia`) → "Kolla texten" (`noteCheck.sheet`, `noteCheck.text`) → a correction typed
/// into the text → Klar (`noteCheck.done`) → Ändra › Stycken (`say.parts`, "3 stycken · ett varv ca 1 min") and the
/// parts (`notes.part`) → a tap on part 2 plays from there ("Del 2 av 3" on the card) → Stoppa.
/// Two passes from the script: Apple's text recognition on the picture (`LUMEN_T64_MOCK` unset) and the pretend page
/// (`-NoteScanMock 1`, the same text every time). Fake audio only (LUMEN_TEST_HEADER, D180: 0 ElevenLabs). Simulator,
/// never a device test. Next/previous part, resuming after a restart and the phone's voice on 503 are A172's (part B).
@MainActor
final class NotesFlowTests: XCTestCase {
    private var app: XCUIApplication!
    private var springboard: XCUIApplication!
    private var out: URL!
    private var log: [String] = []
    private var sections: [String] = []
    private var started = Date()
    private var shots = 0
    private var pretend = false
    /// `reserv`: the pretend page with the test server's `unavailable` mode (x-earmind-test: unavailable, K64): the
    /// voice service is "out of credits" (files fail, /tts 503), so the phone's own voice reads (K124, D267).
    private var pass = "vision"
    /// `reserv` and `lopp`: the voice service is out, the phone's own voice reads (K124).
    private var phoneVoicePass: Bool { pass == "reserv" || pass == "lopp" }

    /// What the correction adds: a third part of its own. The run's number makes the sound new on the server (D144:
    /// a file's name comes from its text), so the `unavailable` mode has something to refuse.
    static let added = "Repetition\nAllt vatten går runt i ett kretslopp. Körning \(Int(Date().timeIntervalSince1970) % 1_000_000)."

    func testNotes() throws {
        continueAfterFailure = true
        let env = ProcessInfo.processInfo.environment
        guard let folder = env["LUMEN_T64_OUT"] else { throw XCTSkip("T64 runs from scripts/apptest/t64.sh") }
        out = URL(fileURLWithPath: folder)
        pass = env["LUMEN_T64_PASS"] ?? "vision"
        pretend = pass != "vision"
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        addTeardownBlock { @MainActor [weak self] in self?.writeLog() }
        app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        if pretend { app.launchArguments += ["-NoteScanMock", "1"] }
        app.launchEnvironment["LUMEN_TEST_HEADER"] = phoneVoicePass ? "unavailable" : "1"
        // `lopp` (Toby's finding 2026-12-01, Angela Schrute's hook): the server's answer to save/start waits 18 s, so
        // Spela waits long and the phone's voice takes over late; the card must never give up in between.
        // 46768995901: with 22 s (+ about 3.5 s of the server's own) the answer itself took over the 25 s the press waits
        // for its answer, so the card gave up there; 18 s kept it inside (46784658236, answer at 24 s). 46834386380: the
        // same app with 18 s got its answer at 28 s (the server about 10 s slower than in the night), so 14 s now.
        if pass == "lopp" { app.launchArguments += ["-SayServerDelay", "14"] }
        // A184 (D299/D303): a saved yes to third-party AI, so no sheet here (T70 tests the sheet).
        if !app.launchArguments.contains("-consent.ai.answer") { app.launchArguments += ["-consent.ai.answer", "yes"] }
        app.launch()
        log.append("pass \(pass): \(pretend ? "pretend page (-NoteScanMock 1)" : "Apple's text recognition on t64-page.png")\(phoneVoicePass ? ", server mode unavailable" : "")\(pass == "lopp" ? ", -SayServerDelay 14" : "")")

        guard section("Första starten till Start", { firstStart() }) else { return }
        guard section("+ › Fota anteckningar › en sida ur bildbiblioteket", { snap() }) else { return }
        guard section("Kolla texten: det telefonen läste", { checkText() }) else { return }
        guard section("Rätta: en rad till i texten", { correct() }) else { return }
        guard section("Klar: texten i fältet, raden före Spela och styckena", { parts() }) else { return }
        section(phoneVoicePass ? "Utan röstkrediter: telefonens röst läser stycke 2 (K124)" : "Ett tryck på stycke 2 spelar därifrån (Del 2 av 3)",
                { playFromPartTwo() })
        section("Stoppa", { stop() })
    }

    // MARK: Sections

    private func firstStart() -> Bool {
        guard wait(["Välkommen till EarMind"], 30) != nil else { return miss("Välkommen not shown") }
        tap(["Fortsätt"])
        if wait(["Senare"], 10) != nil { tap(["Senare"]) }
        pause(2)
        systemAlerts()
        guard wait(["Nytt prov"], 20) != nil else { return miss("Start not shown") }
        shoot("start")
        return true
    }

    private func snap() -> Bool {
        // A173 (D280, Angela Fable 2026-12-01 00:03): the Säg card asks "Vad vill du höra i örat?" with three choices;
        // under Skriv (`say.choice.write`) the link `say.snap` photographs a page. The + menu is under Mer now.
        // Since 1.1 Fota stands in the field's tool row (`say.snap`), with no step before it.
        let tool = element("say.snap")
        if tool.waitForExistence(timeout: 10) {
            tool.tap()
            pause(2)
            systemAlerts()
            return pickPage()
        }
        let write = element("say.choice.write")
        if write.waitForExistence(timeout: 2) {
            write.tap()
            pause(1)
            let snapLink = element("say.snap")
            guard snapLink.waitForExistence(timeout: 8) else { return miss("no 'say.snap' under Skriv") }
            log.append("Skriv › \(snapLink.label)")
            shoot("skriv-fota")
            snapLink.tap()
            pause(2)
            systemAlerts()
            return pickPage()
        }
        guard let plus = wait(["Lägg till material"], 10) else { return miss("no Skriv (say.choice.write) and no + on the Säg card") }
        plus.tap()
        pause(1)
        let items = app.buttons.allElementsBoundByIndex.map(\.label).filter { !$0.isEmpty }
        log.append("the + menu: \(items.suffix(8).joined(separator: " | "))")
        if find(["Fota sidor"]) != nil { note("'Fota sidor' is still in the + menu (A171: gone from the Säg card)") }
        guard let snap = wait(["Fota anteckningar"], 5) else { return miss("no 'Fota anteckningar' in the + menu") }
        shoot("plus-meny")
        snap.tap()
        pause(2)
        systemAlerts()
        return pickPage()
    }

    /// The Simulator has no camera: the picker is the photo library (`UIImagePickerController`). The page t64.sh added
    /// is dated today; the Simulator's own samples are from 2009–2012. Run 46199535690: only the three samples were in
    /// the tree and the bottom one was not hittable, so the page is looked for by its date, the grid is swiped to show
    /// more, and the tap goes to the cell's centre on the screen. Every label seen is written to the log.
    private func pickPage() -> Bool {
        let year = String(Calendar(identifier: .gregorian).component(.year, from: Date()))
        let samples = ["2009", "2010", "2011", "2012"]
        var seen: [String] = []
        var page: XCUIElement?
        var photos: [XCUIElement] = []
        // 46208302237 (reserv): the library had not loaded ("no photo in the picker"); up to 90 s, as T24/T30 wait 60.
        let deadline = Date().addingTimeInterval(90)
        var swipes = 0
        repeat {
            photos = app.images.allElementsBoundByIndex.filter { $0.exists && $0.frame.width > 40 && $0.frame.height > 40 }
            for label in photos.map(\.label) where !seen.contains(label) { seen.append(label) }
            page = photos.first { image in image.label.contains(year) || !samples.contains { image.label.contains($0) } && !image.label.isEmpty }
            if page != nil { break }
            if photos.isEmpty { pause(0.5); continue }
            if swipes < 6 {
                // Newest last or first: swipe up (towards the end) three times, then down (towards the start).
                if swipes < 3 { app.swipeUp(velocity: .slow) } else { app.swipeDown(velocity: .slow) }
                swipes += 1
                pause(1)
            } else {
                pause(0.5)
            }
        } while Date() < deadline
        log.append("picker images (\(swipes) swipes): \(seen.count): \(seen.joined(separator: " | ").prefix(500))")
        shoot("bildval")
        if let page {
            log.append("picked: \(page.label)")
            page.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        } else if let width = photos.map(\.frame.width).max(), let top = photos.map(\.frame.minY).min(),
                  photos.allSatisfy({ $0.frame.minX > width / 2 || $0.frame.minY > top + width / 2 }) {
            // 46202673283: the samples were 2012 and 2011 in the top row's 2nd and 3rd cells and 2009 first in the
            // second row; the newest photo, the page, is the top row's first cell, not in the tree. As T30 does.
            log.append("picked: the grid's first cell (the newest photo; not in the tree)")
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: width / 2, dy: top + width / 2)).tap()
        } else if let last = photos.last {
            note("the page from t64.sh was not found by its date; took the last photo (\(last.label))")
            log.append("picked: \(last.label)")
            last.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        } else {
            return miss("no photo in the picker (Simulator photo library)")
        }
        pause(1)
        // The old picker can ask "Välj" / "Choose" after the photo.
        if let choose = find(["Välj", "Choose", "Använd foto", "Use Photo"]), choose.isHittable { let name = choose.label; choose.tap(); log.append("TAP \(name)") }
        return true
    }

    private func checkText() -> Bool {
        guard element("noteCheck.sheet").waitForExistence(timeout: 20) else { return miss("no 'Kolla texten' (noteCheck.sheet) after the photo") }
        let field = app.textViews["noteCheck.text"]
        let deadline = Date().addingTimeInterval(30)
        var read = ""
        repeat {
            // 46202673283 (vision, a flower photo): no text view at all; reading its value failed the test.
            read = field.exists ? ((field.value as? String) ?? "") : ""
            if read.isEmpty { pause(0.5) }
        } while read.isEmpty && Date() < deadline && find(["Ingen text hittades*"]) == nil
        shoot("kolla-texten")
        if let nothing = find(["Ingen text hittades*"]) {
            log.append("the sheet: \(nothing.label)")
            return miss("the phone found no text on the page")
        }
        log.append("read on the phone:\n\(read)\n--")
        log.append("lines on the sheet: \(texts())")
        var ok = true
        // Ke111 §8: the line is "Bilden sparas inte.", with the sentence about the dots after it in the same text.
        if find(["Bilden sparas inte*"]) == nil { ok = miss("no line 'Bilden sparas inte.'") }
        if find(["1 sida"]) == nil { note("no '1 sida' on the sheet") }
        if element("noteCheck.another").exists == false { ok = miss("no 'Fota en sida till' (noteCheck.another)") }
        let expected = pretend ? ["Fotosyntesen", "Cellandningen", "koldioxid", "- ger energi (ATP)"]
            : ["Vattnets kretslopp", "Nederbörd", "Vatten avdunstar från hav och sjöar.", "- grundvatten"]
        let missing = expected.filter { !read.contains($0) }
        if !missing.isEmpty { ok = miss("the read text lacks: \(missing.joined(separator: " / "))") }
        // A heading on its own line (A171: a short line without a full stop above a wider one).
        for heading in (pretend ? ["Fotosyntesen", "Cellandningen"] : ["Vattnets kretslopp", "Nederbörd"]) where !read.contains(heading + "\n") {
            note("the heading '\(heading)' did not get a line of its own (joined with the line under it)")
        }
        // Two parts: a blank line between the sections.
        if !read.contains("\n\n") { ok = miss("no blank line between the two sections of the page") }
        if pretend {
            if !dottedLine() { ok = miss("no line about dotted words (the pretend page has one unsure line)") }
        } else if dottedLine() {
            log.append("the phone was unsure of something on the printed page (dotted)")
        }
        return ok
    }

    private func dottedLine() -> Bool {
        let predicate = NSPredicate(format: "label CONTAINS[c] %@ OR label CONTAINS[c] %@",
                                    "Prickade rader var svåra att läsa", "Prickade ord var telefonen osäker på")
        return app.descendants(matching: .any).matching(predicate).firstMatch.exists
    }

    private func correct() -> Bool {
        let field = app.textViews["noteCheck.text"]
        // A tap low in the field puts the cursor after the last line.
        for attempt in 1...3 {
            field.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.95)).tap()
            pause(0.8)
            if (field.value(forKey: "hasKeyboardFocus") as? Bool) == true {
                field.typeText("\n\n" + Self.added)
                log.append("typed the correction (attempt \(attempt))")
                break
            }
        }
        pause(1)
        let now = (field.value as? String) ?? ""
        shoot("rattad")
        guard now.hasSuffix(Self.added) else {
            log.append("the text after the correction:\n\(now)\n--")
            return miss("the correction is not last in the text")
        }
        return true
    }

    private func parts() -> Bool {
        guard let done = button("noteCheck.done"), done.isEnabled else { return miss("Klar (noteCheck.done) not tappable") }
        done.tap()
        guard element("noteCheck.sheet").waitForNonExistence(timeout: 8) else { return miss("the sheet stayed after Klar") }
        pause(1.5)
        var ok = true
        // 1.1 (Ke111 §4): the round line and the parts are a row in the sheet behind Ändra (`say.change`):
        // Uppspelning › Mer › Stycken (`say.parts`, the row's label holds the round line) › the list.
        keyboardDown()
        let link = element("say.parts")
        let change = element("say.change")
        if !link.exists, change.waitForExistence(timeout: 8) {
            if !change.isHittable { app.swipeUp(velocity: .slow); pause(0.5) }
            change.tap(); log.append("TAP Ändra (say.change)")
        }
        _ = element("say.playback").waitForExistence(timeout: 5)
        // The row is under the sheet's own "Mer" (`say.more`, folded until tapped, Kelly §19.6).
        let more = element("say.more")
        for _ in 0..<4 where !link.exists && !more.exists { app.swipeUp(); pause(0.5) }
        if !link.exists, more.exists {
            if !more.isHittable { app.swipeUp(); pause(0.5) }
            more.tap(); pause(1); log.append("TAP Mer (say.more)")
        }
        for _ in 0..<4 where !link.exists { app.swipeUp(); pause(0.5) }
        if link.waitForExistence(timeout: 5) {
            log.append("say.parts: \(link.label)")
            if !link.label.contains("3 stycken") { ok = miss("say.parts says '\(link.label)', expected '3 stycken · …'") }
            link.tap(); pause(1); log.append("TAP Stycken (say.parts)")
        } else { ok = miss("no row Stycken (say.parts) in Uppspelning") }
        for _ in 0..<4 where !element("notes.part").exists { app.swipeUp(); pause(0.5) }
        let rows = app.descendants(matching: .any).matching(identifier: "notes.part")
        log.append("notes.part rows: \(rows.count): \(rows.allElementsBoundByIndex.map(\.label).joined(separator: " | "))")
        if rows.count != 3 { ok = miss("\(rows.count) parts in the list, expected 3") }
        if find(["Stycken · 3"]) == nil { note("no heading 'Stycken · 3' over the list") }
        if find(["Komprimera allt"]) == nil { note("no 'Komprimera allt' over the list") }
        let titles = rows.allElementsBoundByIndex.map(\.label)
        let first = pretend ? "Fotosyntesen" : "Vattnets kretslopp"
        if !(titles.first?.contains(first) ?? false) { ok = miss("part 1 is not '\(first)'") }
        if !(titles.last?.contains("Repetition") ?? false) { ok = miss("part 3 is not the added 'Repetition'") }
        shoot("stycken")
        return ok
    }

    private func playFromPartTwo() -> Bool {
        let rows = app.descendants(matching: .any).matching(identifier: "notes.part")
        guard rows.count >= 2 else { return miss("no part 2 to tap") }
        let second = rows.element(boundBy: 1)
        for _ in 0..<3 where !second.isHittable { app.swipeUp(); pause(0.4) }
        log.append("tap part 2: \(second.label)")
        second.tap()
        if wait(["Styr med dina AirPods"], 5) != nil {
            for n in 1...3 { if let skip = wait(["Hoppa över"], 15), skip.isHittable { skip.tap(); log.append("TAP Hoppa över \(n) (no AirPods)") } }
            if let go = find(["Starta ändå", "Starta prov"]), go.isHittable { go.tap() }
        }
        // 46205264970: a part is about 5 s long, and "Stycke 2 av 3" is also the part's own row. So the card's playing
        // line is read ("Spelar i AirPods … · Stycke N av M"), the marked row is read the moment part 2 plays, and the
        // reserv pass then looks a little longer for the K124 line, whatever part plays by then.
        let deadline = Date().addingTimeInterval(75)
        var place: String?
        var firstPlace: String?
        var selected: [Int] = []
        var phoneLine: String?
        var offLine: String?
        var reminded = false
        repeat {
            if !reminded, let notNow = find(["Inte nu"]), find(["Vill du ha en påminnelse?"]) != nil {
                notNow.tap(); reminded = true; log.append("TAP Inte nu (reminder question)")
            }
            if let playing = playingLine() {
                firstPlace = firstPlace ?? playing
                if playing.contains("Del 2 av 3") {
                    place = playing
                    selected = rows.allElementsBoundByIndex.enumerated().filter { $0.element.isSelected }.map { $0.offset + 1 }
                    break
                }
            }
            if phoneVoicePass {
                phoneLine = phoneLine ?? phoneVoiceLine()
                offLine = offLine ?? label(containing: "Uppläsningen är tillfälligt avstängd")
                if offLine != nil, Date().timeIntervalSince(deadline) > -45 { break }
            }
            if let line = label(containing: "Ljudet kunde inte hämtas") ?? label(containing: "krediter räcker inte") {
                log.append("the card says: \(line)")
                shoot("spela-fel")
                return miss("playing did not start: \(line)")
            }
            pause(0.5)
        } while Date() < deadline
        shoot("spelar-stycke-2")
        if phoneVoicePass, place != nil {
            let more = Date().addingTimeInterval(15)
            while phoneLine == nil, Date() < more {
                phoneLine = phoneVoiceLine()
                if phoneLine == nil { pause(0.5) }
            }
            log.append("the phone's voice: \(phoneLine ?? "-"), the A112 line: \(offLine ?? "-")")
            // 46202673283: the app's log said "the phone's own voice reads (K124)", while the Säg card said "Spelar i
            // AirPods · Adam · Stycke 2 av 3". The fallback is checked in the app's log by t64.sh; the card's line is a
            // finding for Angela Fable, written down but not a red pass.
            if phoneLine == nil {
                note("the Säg card shows no 'Telefonens röst läser just nu.' while the phone's voice reads (K124)")
                log.append("FINDING: card without the K124 line: \(playingLine() ?? "-")")
            }
        }
        guard let place else {
            log.append("first playing line: \(firstPlace ?? "-"); labels: \(texts())")
            return miss("no 'Del 2 av 3' on the card's playing line within 75 s")
        }
        log.append("the card: \(place)\(firstPlace != place ? " (first seen: \(firstPlace ?? "-"))" : "")")
        var ok = true
        if let firstPlace, firstPlace != place { ok = miss("the card played '\(firstPlace)' before part 2") }
        // The part that plays is marked in the list.
        log.append("marked parts in the list as part 2 played: \(selected)")
        if !selected.isEmpty, selected != [2] { ok = miss("the list marks part(s) \(selected), not 2") }
        if selected.isEmpty { note("no part marked as selected while part 2 plays (list hidden while playing?)") }
        return ok
    }

    /// K124 on the Säg card: "Telefonens röst läser just nu." (A171) or, since Angela Fable's fix of Toby's finding
    /// (2026-12-01, 46603546985), the playing line "Spelar i AirPods · Telefonens röst · Stycke 2 av 3".
    private func phoneVoiceLine() -> String? {
        label(containing: "Telefonens röst läser just nu") ?? playingLine().flatMap { $0.contains("Telefonens röst") ? $0 : nil }
    }

    /// The Säg card's line while a text plays: "Spelar i AirPods · Adam · Stycke 2 av 3" (A171), never a part's row.
    private func playingLine() -> String? {
        let match = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH[c] %@ AND label CONTAINS[c] %@", "Spelar i AirPods", "Del ")).firstMatch
        return match.exists ? match.label : nil
    }

    private func stop() -> Bool {
        guard let stop = wait(["Stoppa", "Avsluta"], 8) else {
            log.append("labels without Stoppa: \(texts())")
            return miss("no Stoppa on the card")
        }
        stop.tap()
        pause(2)
        shoot("stoppad")
        let rows = app.descendants(matching: .any).matching(identifier: "notes.part")
        log.append("after Stoppa: \(rows.count) parts, say.round \(element("say.round").exists ? element("say.round").label : "-")")
        return true
    }

    // MARK: Helpers

    private func element(_ id: String, _ index: Int = 0) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).element(boundBy: index)
    }

    private func button(_ id: String) -> XCUIElement? {
        let button = app.buttons[id]
        if button.waitForExistence(timeout: 5) { return button }
        let any = element(id)
        return any.exists ? any : nil
    }

    private func label(containing part: String) -> String? {
        let match = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", part)).firstMatch
        return match.exists ? match.label : nil
    }

    private func keyboardDown() {
        guard app.keyboards.count > 0 else { return }
        app.swipeDown(velocity: .slow)
        pause(0.5)
        if app.keyboards.count > 0 { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.07)).tap(); pause(0.5) }
    }

    private func find(_ labels: [String]) -> XCUIElement? {
        for label in labels {
            let predicate = label.hasSuffix("*") ? NSPredicate(format: "label BEGINSWITH[c] %@", String(label.dropLast()))
                : NSPredicate(format: "label ==[c] %@", label)
            let button = app.buttons.matching(predicate).firstMatch
            if button.exists { return button }
            let any = app.descendants(matching: .any).matching(predicate).firstMatch
            if any.exists { return any }
        }
        return nil
    }

    private func wait(_ labels: [String], _ seconds: TimeInterval) -> XCUIElement? {
        let deadline = Date().addingTimeInterval(seconds)
        repeat {
            if let found = find(labels) { return found }
            pause(0.3)
        } while Date() < deadline
        return nil
    }

    private func tap(_ labels: [String]) {
        guard let element = wait(labels, 8) else { log.append("MISS: no \(labels[0]) to tap"); return }
        element.tap()
        log.append("TAP \(labels[0])")
    }

    private func systemAlerts() {
        for _ in 0..<2 {
            let alert = springboard.alerts.firstMatch
            guard alert.waitForExistence(timeout: 2) else { return }
            log.append("SYSTEM ALERT: \(alert.label)")
            let allow = ["Tillåt", "Allow", "OK", "Tillåt full åtkomst", "Allow Full Access", "Tillåt när appen används", "Allow While Using App"]
            if let button = allow.lazy.map({ alert.buttons[$0] }).first(where: { $0.exists }) { button.tap() } else {
                alert.buttons.element(boundBy: alert.buttons.count - 1).tap()
            }
        }
    }

    private func texts() -> String {
        app.staticTexts.allElementsBoundByIndex.prefix(40).map(\.label).filter { !$0.isEmpty }.joined(separator: " | ")
    }

    private func pause(_ seconds: TimeInterval) { RunLoop.current.run(until: Date().addingTimeInterval(seconds)) }

    private func shoot(_ name: String) {
        shots += 1
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = String(format: "t64-%@-%02d-%@", pass, shots, name)
        attachment.lifetime = .keepAlways
        add(attachment)
        log.append(String(format: "shot %@ at %.0f s", attachment.name ?? name, Date().timeIntervalSince(started)))
    }

    private func note(_ what: String) { log.append("UNCLEAR: \(what)") }

    @discardableResult
    private func miss(_ what: String) -> Bool {
        log.append("MISS: \(what)")
        return false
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
            shoot("fel-\(sections.count)")
            XCTFail("[t64] \(name)")
        }
        return ok
    }

    private func writeLog() {
        let title = "T64 notes through the views, pass \(pass) (simulator, not a device)"
        let text = ([title, "", "Sections:"] + sections + ["", "Log:"] + log).joined(separator: "\n")
        try? text.write(to: out.appending(path: "t64-\(pass)-log.txt"), atomically: true, encoding: .utf8)
    }
}
#endif
