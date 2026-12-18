// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import UIKit
import XCTest

/// A107 (D190, D193; Deangelo for Aron 2026-11-15): the answers can be edited before Starta prov without any sound
/// being made; Starta prov makes the sound ("Gör ljudet …" with progress); an edit after the start makes the sound of
/// that question only. Fake audio (D180, `LUMEN_TEST_HEADER`). The questions carry a tag that is new in every run, so
/// the server has nothing from earlier runs; Toby (moln) reads `drills.audio_started_at`, `drill_items` and
/// `drill_audio_files.queued_at` for the tag afterwards (the tag is in the summary). One Simulator
/// (`scripts/apptest/a107.sh`). Simulator only: never a verification on a device.
@MainActor
final class A107FlowTests: XCTestCase {
    private var app: XCUIApplication!
    private var springboard: XCUIApplication!
    private var header = "1"
    private var started = Date()
    private var taps = 0
    private var testTaps = 0
    private var shots = 0
    private var log: [String] = []
    private var sections: [String] = []
    private var unclear: [String] = []
    private var out: URL!
    private var offline = false
    private var tag = String(Int(Date().timeIntervalSince1970) % 1_000_000)

    func testA107() throws {
        continueAfterFailure = true
        let env = ProcessInfo.processInfo.environment
        guard env["LUMEN_A107_OUT"] != nil else { throw XCTSkip("A107 runs from scripts/apptest/a107.sh") }
        header = env["LUMEN_A107_HEADER"] ?? "1"
        out = URL(fileURLWithPath: env["LUMEN_A107_OUT"]!)
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        addTeardownBlock { @MainActor [weak self] in
            if self?.offline == true { _ = self?.network(on: true) }
            self?.finish()
        }
        log.append("TAG a107-\(tag)")
        launch(header)
        guard section("Provet sparat, inget ljud", { makeExam() }) else { return }
        section("Redigera fråga 1 före start", { edit(1, when: "fore") })
        section("Starta prov: ljudet görs med förlopp", { startAndWatch() })
        section("Redigera fråga 2 efter start", { edit(2, when: "efter") })
        section("Ta bort provet", { cleanUp() })
    }

    // MARK: Steps

    private var answer: String {
        """
        Här är frågorna:

        Fråga 1: Vad behöver växter för fotosyntesen (a107-\(tag))?
        Svar: Koldioxid, vatten och solljus. Med ljusets energi gör växten socker.

        Fråga 2: Var i bladet sker fotosyntesen (a107-\(tag))?
        Svar: I kloroplasterna. Där finns klorofyllet som fångar ljuset.

        Fråga 3: Vad används sockret till (a107-\(tag))?
        Svar: Som energi och byggmaterial.
        """
    }

    private func makeExam() -> Bool {
        guard wait(["Välkommen till EarMind"], 20) != nil else { return miss("Välkommen not shown") }
        guard tap(["Fortsätt"], "Fortsätt") else { return false }
        // D354 (Angela Fable): after Fortsätt comes Start; the consent's Senare only in builds before it.
        if wait(["Senare"], 4) != nil { tap(["Senare"], "Senare (before D354)") }
        pause(2)
        guard tap(["Nytt prov"], "Nytt prov") else { return false }
        if wait(["Gör med ChatGPT*"], 8) == nil { closeSheet(); goToStart(); tap(["Nytt prov"], "Nytt prov (again)") }
        // 46908879966: after A178 the row is last in Nytt prov and its middle was under the Skapa frågor bar, so
        // the tap went to the bar and the ChatGPT sheet never opened (untested assumption). Scrolled to the end first,
        // and tapped once more if its steps do not come.
        app.swipeUp(); pause(1)
        guard tap(["Gör med ChatGPT*"], "Gör med ChatGPT") else { return false }
        if wait(["Klistra in svaret här*"], 5) == nil {
            log.append("NOTE: the ChatGPT sheet did not open; scrolled and tapped once more")
            app.swipeUp(); pause(1)
            tap(["Gör med ChatGPT*"], "Gör med ChatGPT (again)")
        }
        pause(2); log.append("TEXTS after Gör med ChatGPT: \(screenTexts())")
        tap(["Kopiera prompten"], "Kopiera prompten", quiet: true)
        UIPasteboard.general.string = answer // never read the pasteboard in the test
        guard tap(["Klistra in", "Paste"], "Klistra in") else { return false }
        pause(2); log.append("TEXTS after Klistra in: \(screenTexts())")
        systemAlerts()
        if let allow = wait(["Tillåt klistra in", "Allow Paste"], 3) { tapElement(allow, "Tillåt klistra in") }
        guard wait(["Hittade*"], 15) != nil else { log.append("TEXTS: \(screenTexts())"); return miss("Hittade n frågor not shown") }
        guard tap(["Spara frågorna"], "Spara frågorna") else { return false }
        mark("SAVED")
        pause(8)
        goToStart()
        let startTexts = Self.labels(in: app.debugDescription, kind: "StaticText")
        log.append("A107 Start before Starta prov: " + startTexts.prefix(20).joined(separator: " | "))
        screen("start-ostartat", "Start with the exam not started")
        if !startTexts.contains(where: { $0.contains("Ljudet görs när du startar") }) { note("Start: no 'Ljudet görs när du startar' on the card") }
        if let counter = startTexts.first(where: { $0.contains("Ljud:") }) { note("Start shows a sound counter before Starta prov: \(counter)") }
        guard tap(["Frågor och svar"], "Frågor och svar") else { return false }
        pause(2)
        let examTexts = Self.labels(in: app.debugDescription, kind: "StaticText")
        log.append("A107 exam screen before start: " + examTexts.prefix(30).joined(separator: " | "))
        screen("provet-ostartat", "The exam's screen before Starta prov")
        let said = examTexts.contains { $0.contains("Ljudet görs när du startar provet") }
        if !said { note("exam screen: no 'Ljudet görs när du startar provet.'") }
        if let counter = examTexts.first(where: { $0.hasPrefix("Ljud:") }) { note("exam screen shows a sound counter before start: \(counter)") }
        // Wait a while: nothing may be made in the background before Starta prov (checked in the database too).
        pause(30)
        return said
    }

    /// Opens question n on the exam's screen, adds a few words to the answer and saves.
    private func edit(_ n: Int, when: String) -> Bool {
        goToStart()
        guard tap(["Frågor och svar"], "Frågor och svar") else { return false }
        pause(2)
        guard tap(["Fråga \(n)*"], "Fråga \(n)") else { return false }
        pause(1)
        let footnotes = Self.labels(in: app.debugDescription, kind: "StaticText").filter { $0.contains("Ljudet") || $0.contains("ljud") }
        log.append("A107 editor \(when) start, sound lines: " + footnotes.joined(separator: " | "))
        screen("redigera-\(n)-\(when)", "Editing question \(n) \(when) start")
        // Run 43719792040: the fields have no identifier "Svar" (a vertical TextField). The editor has Fråga, then Svar:
        // take the second text input, whichever kind it is.
        pause(1)
        let inputs = app.textFields.allElementsBoundByIndex.filter(\.exists) + app.textViews.allElementsBoundByIndex.filter(\.exists)
        log.append("A107 editor inputs: " + inputs.map { "\($0.elementType.rawValue):\(String(describing: $0.value ?? "").prefix(30))" }.joined(separator: " | "))
        let sorted = inputs.sorted { $0.frame.minY < $1.frame.minY }
        guard sorted.count >= 2 else { return miss("editor: fewer than two text inputs (\(sorted.count))") }
        let field = sorted[1]
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.9)).tap()
        taps += 1
        if !app.keyboards.firstMatch.waitForExistence(timeout: 3) { field.tap(); testTaps += 1 }
        field.typeText(" Ändrat \(when) start.")
        guard tap(["Spara"], "Spara") else { return false }
        mark("EDITED-\(n)-\(when)")
        pause(when == "efter" ? 40 : 10)
        screen("efter-redigering-\(n)", "After saving question \(n) (\(when) start)")
        log.append("A107 after editing \(n): " + Self.labels(in: app.debugDescription, kind: "StaticText").filter { $0.contains("jud") }.joined(separator: " | "))
        return true
    }

    /// Starta prov: the player opens at once and says "Gör ljudet …" with "n av m klara" until the sound is made.
    private func startAndWatch() -> Bool {
        goToStart()
        _ = waitEnabled(["Starta prov"], 30) // 1.1: below the fold under the open field
        guard tap(["Starta prov"], "Starta prov") else { return false }
        mark("STARTED")
        if wait(["Styr med dina AirPods"], 8) != nil {
            // Nightly 2026-11-28 (46133805756): the control check moved on between the look and the tap ("No matches found"),
            // so the tap is made only on a button that is still there.
            for n in 1...3 { if let skip = wait(["Hoppa över"], 15), skip.exists, skip.isHittable { tapElement(skip, "Hoppa över \(n) (no AirPods)", counted: false); pause(0.5) } }
            tap(["Starta ändå", "Starta prov"], "Starta on the control check", quiet: true)
        }
        var progress: [String] = []
        var questions: [String] = []
        let end = Date().addingTimeInterval(90)
        var shotMaking = false
        while Date() < end {
            let texts = Self.labels(in: app.debugDescription, kind: "StaticText")
            for t in texts where (t.contains("Gör ljud") || t.contains(" klara")) && !progress.contains(t) { progress.append(t) }
            for q in texts where q.hasSuffix("?") && q.contains("a107") && !questions.contains(q) { questions.append(q) }
            if !shotMaking, texts.contains(where: { $0.contains("Gör ljud") }) { screen("gor-ljudet", "Gör ljudet … in the player"); shotMaking = true }
            if questions.count >= 2 { break }
            pause(2)
        }
        log.append("A107 progress lines: " + (progress.isEmpty ? "(none)" : progress.joined(separator: " | ")))
        log.append("A107 questions played: \(questions.count): " + questions.joined(separator: " | "))
        screen("spelar", "The player after the sound came")
        if progress.isEmpty { note("Starta prov: no 'Gör ljudet …' / 'n av m klara' seen (the fake sound may be too fast)") }
        tap(["Avsluta"], "Avsluta")
        if !gone(["Avsluta"], 6) { tap(["Avsluta"], "Avsluta again", quiet: true) }
        return !questions.isEmpty || miss("no question of the exam played within 90 s of Starta prov")
    }

    /// One AirPods press through the app's Debug hook: a Darwin notification inside the Simulator.
    private static func press(_ n: Int) {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterPostNotification(center, CFNotificationName("earmind.test.press.\(n)" as CFString), nil, nil, true)
    }

    private func cleanUp() -> Bool {
        goToStart()
        guard tap(["Frågor och svar"], "Frågor och svar") else { return false }
        guard tap(["Mer"], "Mer") else { return false }
        guard tap(["Ta bort provet", "Ta bort texten"], "Ta bort provet") else { return false }
        pause(1)
        if !confirmDestructive("Ta bort provet") { note("Ta bort provet: no confirmation button to tap") }
        pause(3)
        screen("provet-borta", "After Ta bort provet")
        return true
    }

    /// Asks the script on the runner to turn the Mac's network off or on, and waits for it (and for the app to see it).
    private func network(on: Bool) -> Bool {
        let name = on ? "a107-net-on" : "a107-net-off"
        let done = out.appendingPathComponent(name + ".done")
        try? FileManager.default.removeItem(at: done)
        try? "\(Date())\n".write(to: out.appendingPathComponent(name + ".request"), atomically: true, encoding: .utf8)
        mark(on ? "NET-ON request" : "NET-OFF request")
        let end = Date().addingTimeInterval(90)
        while Date() < end {
            if FileManager.default.fileExists(atPath: done.path) {
                offline = !on
                mark(on ? "NET-ON done" : "NET-OFF done")
                pause(on ? 20 : 6) // NWPathMonitor and DHCP
                return true
            }
            pause(2)
        }
        return miss("\(name): the runner did not answer in 90 s")
    }

    /// A line in the test log with the time, so the script can cut the app log at it.
    private func mark(_ what: String) {
        log.append(String(format: "MARK %@ at %@", what, ISO8601DateFormatter().string(from: Date())))
        writeLog()
    }

    private func gone(_ labels: [String], _ timeout: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if find(labels)?.isHittable != true { return true }
            pause(0.5)
        } while Date() < end
        return false
    }

    private func atStart() -> Bool {
        app.buttons.matching(NSPredicate(format: "label ==[c] 'Inställningar'")).firstMatch.isHittable
            && find(["Avsluta"])?.isHittable != true
    }

    private func goToStart() {
        for _ in 0..<6 {
            if atStart() { return }
            if app.alerts.firstMatch.exists {
                let alert = app.alerts.firstMatch
                log.append("ALERT: \(alert.label) — " + alert.buttons.allElementsBoundByIndex.map(\.label).joined(separator: " / "))
                let ok = ["Okej", "OK", "Ok", "Stäng"].lazy.map { alert.buttons[$0] }.first { $0.exists }
                (ok ?? alert.buttons.element(boundBy: 0)).tap(); testTaps += 1
                pause(1)
                continue
            }
            if let end = find(["Avsluta"]), end.isHittable { tapElement(end, "Avsluta (back to Start)", counted: false); pause(1); continue }
            let back = app.navigationBars.buttons.element(boundBy: 0)
            if back.exists, back.isHittable, ["Prov", "Tillbaka", "Back"].contains(back.label) || back.label.isEmpty {
                back.tap(); testTaps += 1; pause(1); continue
            }
            if tap(["Avbryt", "Stäng", "Klar", "Cancel", "Done", "Prov"], "back to Start", counted: false, quiet: true) { pause(1); continue }
            app.swipeDown(velocity: .fast)
            pause(1)
        }
        if !atStart() { log.append("goToStart: Start not in front after 6 tries") }
    }

    /// A menu (Mer) closes with a tap outside it, never on one of its own buttons.
    private func closeMenu() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.95)).tap()
        testTaps += 1
        pause(1)
    }

    private func confirmDestructive(_ label: String) -> Bool {
        let predicate = NSPredicate(format: "label ==[c] %@", label)
        let end = Date().addingTimeInterval(5)
        repeat {
            for container in [app.sheets.firstMatch, app.alerts.firstMatch] where container.exists {
                let button = container.buttons.matching(predicate).firstMatch
                if button.exists, button.isHittable { tapElement(button, "\(label) (confirm)"); return true }
            }
            let hittable = app.buttons.matching(predicate).allElementsBoundByIndex.filter { $0.exists && $0.isHittable }
            if hittable.count > 1, let last = hittable.last { tapElement(last, "\(label) (confirm)"); return true }
            pause(0.5)
        } while Date() < end
        return false
    }

    // MARK: Shared steps

    private func pickPhoto() -> Bool {
        guard tap(["Välj bilder"], "Välj bilder") else { return false }
        systemAlerts()
        // Runs 43623858065, 43628656647: "Läser in …" after 15 s on a just-erased Simulator. Wait up to 60 s.
        let samples = ["2009", "2010", "2011", "2012"]
        var cells: [XCUIElement] = []
        let end = Date().addingTimeInterval(60)
        repeat {
            pause(1)
            cells = app.images.allElementsBoundByIndex.filter { image in
                image.exists && samples.contains { image.label.contains($0) } && image.frame.width < 250
            }
        } while cells.isEmpty && Date() < end
        screen("bildbiblioteket", "Välj bilder: the photo library", counts: false)
        guard let width = cells.map(\.frame.width).max(), let top = cells.map(\.frame.minY).min() else {
            return miss("no grid of pictures")
        }
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: width / 2, dy: top + width / 2)).tap()
        taps += 1
        if let add = wait(["Lägg till", "Add", "Klar", "Done"], 3) { tapElement(add, "Lägg till in the photo library") }
        return wait(["1 foto*"], 20) != nil || waitEnabled(["Skapa frågor"], 10) || miss("the picture did not get in")
    }

    private func lowerQuestions(to target: Int) {
        let decrement = app.buttons["Decrement"]
        guard decrement.waitForExistence(timeout: 3) else { return }
        for _ in 0..<60 {
            if "\(decrement.value ?? "")" == "\(target)" { break }
            guard decrement.isEnabled else { break }
            decrement.tap(); testTaps += 1
        }
    }

    private func closeSheet() {
        if !tap(["Avbryt", "Cancel", "Stäng", "Close", "Klar", "Done"], "close the sheet", counted: false, quiet: true) {
            app.swipeDown(velocity: .fast)
        }
        pause(1)
    }

    // MARK: Helpers

    private func launch(_ value: String) {
        app?.terminate()
        app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = value
        // Angela Schrute's hook (60d83ce, Debug only): 1, 2 and 3 presses as Darwin notifications.
        app.launchEnvironment["LUMEN_TEST_PRESSES"] = "1"
        // A184 (D299/D303): a saved yes to third-party AI, so no sheet here (T70 tests the sheet).
        if !app.launchArguments.contains("-consent.ai.answer") { app.launchArguments += ["-consent.ai.answer", "yes"] }
        app.launch()
        log.append("launched with LUMEN_TEST_HEADER=\(value)")
    }

    private func relaunchToStart(keepHeader: Bool = false) {
        if !keepHeader || app == nil { launch(header) } else {
            let value = app.launchEnvironment["LUMEN_TEST_HEADER"] ?? header
            launch(value)
        }
        _ = wait(["Nytt prov"], 15)
    }

    /// One section: timed, taps counted, a failure photographed; the next section starts from a relaunch.
    @discardableResult
    private func section(_ name: String, _ body: () -> Bool) -> Bool {
        let t0 = Date()
        let taps0 = taps
        log.append("=== \(name)")
        let ok = body()
        let line = String(format: "%@ %@: %.0f s, %d tryck", ok ? "OK " : "FEL", name, Date().timeIntervalSince(t0), taps - taps0)
        sections.append(line)
        log.append(line)
        writeLog() // after every section: a run stopped by the time limit keeps what it did (43632852744 lost it all)
        if !ok {
            screen("fel-\(sections.count)", "Section failed: \(name)", counts: false)
            XCTFail("[a107] \(name)")
        }
        return ok
    }

    @discardableResult
    private func miss(_ what: String) -> Bool {
        log.append("MISS: \(what)")
        return false
    }

    private func note(_ what: String) {
        unclear.append(what)
        log.append("UNCLEAR: \(what)")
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

    private func waitEnabled(_ labels: [String], _ timeout: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        // 1.1 (D335/D344, T27 run 50367282397): Start has the open field first, and a List only makes the rows on the
        // screen, so "Starta prov" under Nästa prov can be below the fold. Not there at all: swipe up (at most 3 times).
        var swipes = 0
        var waited = 0
        repeat {
            if let element = find(labels), element.isEnabled { return true }
            if find(labels) == nil, waited >= 3, swipes < 3, app.keyboards.count == 0 {
                app.swipeUp(velocity: .slow); swipes += 1; waited = 0
                log.append("swipe up looking for \(labels[0]) (\(swipes))")
            }
            waited += 1
            pause(1)
        } while Date() < end
        return false
    }

    private func hittableTwin(_ labels: [String]) -> XCUIElement? {
        for label in labels {
            let predicate = label.hasSuffix("*")
                ? NSPredicate(format: "label BEGINSWITH[c] %@", String(label.dropLast()))
                : NSPredicate(format: "label ==[c] %@", label)
            if let hit = app.buttons.matching(predicate).allElementsBoundByIndex.first(where: { $0.exists && $0.isHittable }) { return hit }
        }
        return nil
    }

    /// 46721837927: "Hittade" did not come and the log said nothing of the screen; the texts on it, from one snapshot.
    private func screenTexts() -> String {
        guard let root = try? app.snapshot() else { return "-" }
        var out: [String] = []
        func walk(_ node: XCUIElementSnapshot) {
            guard out.count < 120 else { return }
            if [.staticText, .button].contains(node.elementType), !node.label.isEmpty { out.append(node.label) }
            node.children.forEach(walk)
        }
        walk(root)
        return out.joined(separator: " | ")
    }

    @discardableResult
    private func tap(_ labels: [String], _ step: String, counted: Bool = true, quiet: Bool = false) -> Bool {
        guard var element = wait(labels, quiet ? 1.5 : 6) else {
            if !quiet { log.append("MISS: \(step): '\(labels[0])' not found") }
            return false
        }
        // A132 (run 44163428569): Start's own "Klistra in" (empty field, text on the clipboard) stands behind a sheet
        // with the same label, and the first match was that one. Take a hittable button with the same label first.
        if !element.isHittable, let twin = hittableTwin(labels) { element = twin }
        var swipes = 0
        while !element.isHittable, swipes < 6 {
            app.swipeUp()
            swipes += 1
            if let again = find(labels) { element = again }
        }
        if swipes > 0 { note("\(step): '\(labels[0])' was below the screen (\(swipes) swipes)") }
        // Nightly 48066038307: "Hoppa över" went away between finding it and tapping it, and the query that failed
        // stopped the whole test. Look once more right before the tap.
        guard element.exists else { log.append("GONE: \(step): '\(labels[0])' went away before the tap"); return false }
        guard element.isHittable else { log.append("MISS: \(step): '\(labels[0])' not hittable"); return false }
        tapElement(element, step, counted: counted)
        return true
    }

    private func tapElement(_ element: XCUIElement, _ step: String, counted: Bool = true) {
        // Nightly 48066038307: a button that went away between finding and tapping failed the whole test. A snapshot
        // throws instead; tap where it was, or say it was gone.
        guard let shot = try? element.snapshot(), !shot.frame.isEmpty else {
            log.append("GONE: \(step) went away before the tap")
            return
        }
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: shot.frame.midX, dy: shot.frame.midY)).tap()
        if counted { taps += 1 } else { testTaps += 1 }
        log.append(String(format: "%@ at %6.1f s: %@", counted ? "TAP \(taps)" : "TEST TAP", Date().timeIntervalSince(started), step))
    }

    private func systemAlerts() {
        for _ in 0..<2 {
            let alert = springboard.alerts.firstMatch
            guard alert.waitForExistence(timeout: 2) else { return }
            log.append("SYSTEM ALERT: \(alert.label)")
            let allow = ["Tillåt", "Allow", "OK", "Tillåt när appen används", "Allow While Using App"]
            if let button = allow.lazy.map({ alert.buttons[$0] }).first(where: { $0.exists }) { button.tap() } else {
                alert.buttons.element(boundBy: alert.buttons.count - 1).tap()
            }
            taps += 1
        }
    }

    private func screen(_ name: String, _ note: String, counts: Bool = true) {
        if counts { shots += 1 }
        pause(1)
        let fileName = String(format: "a107-%02d-%@", shots, name)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = fileName
        attachment.lifetime = .keepAlways
        add(attachment)
        let tree = app.debugDescription
        log.append(String(format: "SCREEN %@ at %6.1f s — %@", fileName, Date().timeIntervalSince(started), note))
        log.append("  texts: " + Self.labels(in: tree, kind: "StaticText").prefix(50).joined(separator: " | "))
        log.append("  buttons: " + Self.labels(in: tree, kind: "Button").prefix(40).joined(separator: " | "))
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
        var lines = ["A107 (simulator, not a device), header x-earmind-test=\(header)",
                     "taps (a user's): \(taps), test taps: \(testTaps), screens: \(shots)", "", "Sections:"] + sections
        lines += ["", "Not obvious:"] + (unclear.isEmpty ? ["(none)"] : unclear.map { "- " + $0 }) + ["", "Log:"] + log + [""]
        let text = lines.joined(separator: "\n")
        try? text.write(to: out.appendingPathComponent("a107-log.txt"), atomically: true, encoding: .utf8)
        return text
    }

    private func finish() {
        let text = writeLog()
        let summary = XCTAttachment(string: text)
        summary.name = "a107-log"
        summary.lifetime = .keepAlways
        add(summary)
    }
}
#endif
