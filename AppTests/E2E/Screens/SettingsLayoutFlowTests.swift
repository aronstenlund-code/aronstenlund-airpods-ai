// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import XCTest

/// T63 (Toby (moln), Deangelo 2026-11-27 05:19), rewritten for D360 (Kelly 10a and §22, Angela Schrute 2026-12-23).
/// From a new installation. `testSettingsLayout`: (1) on the first screen without scrolling: the language
/// (`settings.appLanguage`, D253), the reading's voice (`settings.readingVoice`) and speed (`settings.readingSpeed`) and
/// the credits; (2) the whole list top to bottom with Avancerat folded in: …, Påminnelser (no longer under Avancerat),
/// Historik, Integritet, the account, Feedback, Om appen, Avancerat, and last "Fler lägen (beta)" with the activation
/// words, the answers' voice and the study plan's reminder; (3) Avancerat folds out with its rows, and in again.
/// `testReadingVoiceSheet`: the reading voice's row opens its sheet, the sheet stays, and its Klar closes it.
/// Simulator only. `scripts/apptest/t62.sh` with TEST=SettingsLayoutFlowTests.
@MainActor
final class SettingsLayoutFlowTests: XCTestCase {
    private var app: XCUIApplication!
    private var log: [String] = []
    private var logFile: URL?

    /// In the order they stand: an identifier, or how the words begin for a row or a heading without one.
    private let order: [(name: String, id: String?, label: String?)] = [
        ("språk", "settings.appLanguage", nil),
        ("röst för uppläsning", "settings.readingVoice", nil),
        ("hastighet", "settings.readingSpeed", nil),
        ("krediter", "settings.credits", nil),
        ("påminnelser", nil, "Påminn mig att plugga"),
        ("historik", "settings.history", nil),
        ("integritet", "settings.privacy", nil),
        ("radera konto", "settings.deleteAccount", nil),
        ("feedback", "settings.feedback", nil),
        ("om appen", "settings.about", nil),
        ("avancerat", "settings.advanced", nil),
        ("fler lägen (beta)", nil, "Fler lägen (beta)"),
        ("aktiveringsord", "activation.words", nil),
        // The heading of the answers' voice section stands above its switch "Läs upp svaren".
        ("röst för svaren", nil, "Röst för svaren"),
        ("läs upp svaren", nil, "Läs upp svaren"),
        // Kelly §22 (c38e9ca2): the study plan's daily reminder has its own section, the last one.
        ("studieplan", nil, "Studieplan"),
        ("påminn mig varje dag", nil, "Påminn mig varje dag"),
    ]

    func testSettingsLayout() throws {
        try openSettings("t63-log.txt")
        // (1) The top, without scrolling.
        for id in ["settings.appLanguage", "settings.readingVoice", "settings.readingSpeed", "settings.credits"] {
            let item = element(id)
            let seen = item.exists && item.isHittable
            note("top \(id): on the first screen \(seen)")
            XCTAssertTrue(seen, "\(id) is not on the first screen of Inställningar")
        }
        XCTAssertFalse(element("settings.voiceCommands").exists, "Röstkommandon shows before Avancerat is folded out")
        // (2) The whole order. A Form only has the rows near the screen, so the order is the order in which they first
        // appear while scrolling. One snapshot per screen (run 51262810373: one query per row timed out).
        var seen: [String] = []
        for step in 0..<30 {
            seen += try onScreen(excluding: seen)
            if step % 2 == 0 { shoot("ordning-\(step)") }
            if seen.count == order.count || !drag(up: false) { break }
        }
        note("order: " + seen.joined(separator: ", "))
        XCTAssertEqual(seen, order.map { $0.name }, "the order in Inställningar is not D360's")
        // (3) Avancerat folds out, and in again.
        for _ in 0..<12 where !(element("settings.appLanguage").exists && element("settings.appLanguage").isHittable) { _ = drag(up: true) }
        let advanced = element("settings.advanced")
        XCTAssertTrue(scroll(to: advanced), "no Avancerat row")
        advanced.tap()
        pause(1)
        shoot("installningar-avancerat")
        for (name, id) in [("Röstkommandon", "settings.voiceCommands"), ("Minne", "settings.memory"), ("Anteckningar", "settings.notes"),
                           ("Studiekort", "settings.studyCards"), ("Förberedelser", "settings.preparations"),
                           ("Egna kommandon", "settings.customCommands"), ("Diagnostik", "settings.diagnostics")] {
            let found = scroll(to: element(id))
            note("advanced \(name): \(found)")
            XCTAssertTrue(found, "\(name) is not under Avancerat")
        }
        XCTAssertTrue(scroll(to: advanced, up: true), "Avancerat not found again")
        advanced.tap()
        pause(1)
        note("after the second tap: Röstkommandon exists \(element("settings.voiceCommands").exists)")
        XCTAssertFalse(element("settings.voiceCommands").exists, "Avancerat did not fold in again")
    }

    /// Run 51256121724: the sheet's bar was there, and gone a moment later at the tap on its Klar. What is on the screen
    /// second by second, so it can be told whether the sheet closes by itself. Nothing is played or chosen.
    func testReadingVoiceSheet() throws {
        try openSettings("t63-voice-log.txt")
        let voice = element("settings.readingVoice")
        XCTAssertTrue(voice.waitForExistence(timeout: 5) && voice.isHittable, "no reading voice row")
        voice.tap()
        let bar = app.navigationBars["Röst"]
        let opened = bar.waitForExistence(timeout: 8)
        note("voice sheet opened: \(opened)")
        XCTAssertTrue(opened, "the reading voice row did not open the voice sheet")
        var open: [Bool] = []
        for second in 1...6 {
            pause(1)
            let bars = app.navigationBars.allElementsBoundByIndex.map { $0.identifier }
            open.append(bars.contains("Röst"))
            note("voice sheet after \(second) s: bars \(bars), search field \(app.searchFields.firstMatch.exists), "
                 + "reading voice row hittable \(voice.exists && voice.isHittable)")
            if second == 1 || second == 6 { shoot("rostbladet-\(second)") }
        }
        note("texts: \(app.staticTexts.allElementsBoundByIndex.prefix(16).map { $0.label })")
        XCTAssertTrue(open.allSatisfy { $0 }, "the voice sheet's bar did not stay: \(open)")
        // Its Klar: the hittable one (the sheet lies over the settings' own Klar).
        let done = app.buttons.matching(identifier: "Klar").allElementsBoundByIndex.last(where: { $0.isHittable })
        note("a hittable Klar: \(done != nil)")
        done?.tap()
        pause(1.5)
        note("after Klar: Röst bar \(bar.exists), settings' Klar \(app.buttons["Klar"].firstMatch.exists)")
        XCTAssertFalse(bar.exists, "the voice sheet did not close with Klar")
    }

    // MARK: - Helpers

    private func openSettings(_ name: String) throws {
        let env = ProcessInfo.processInfo.environment
        guard let folder = env["LUMEN_T62_OUT"] else { throw XCTSkip("T63 runs from scripts/apptest/t62.sh") }
        logFile = URL(fileURLWithPath: folder).appending(path: name)
        continueAfterFailure = true
        app = XCUIApplication()
        // 46208873230: "-settings.showsAdvanced NO" as a launch argument sits in the argument domain, above what
        // @AppStorage writes, so the tap on Avancerat could never fold it out. A new installation has it folded in.
        app.launchArguments += ["-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
        // A184 (D299/D303): a saved yes to third-party AI, so no sheet here (T70 tests the sheet).
        app.launchArguments += ["-consent.ai.answer", "yes"]
        app.launch()
        // The second test of the class finds the welcome already passed.
        if app.staticTexts["Välkommen till EarMind"].waitForExistence(timeout: 20) {
            for label in ["Fortsätt", "Senare"] {
                let button = app.buttons[label]
                if button.waitForExistence(timeout: 10) { button.tap() }
                pause(1)
            }
        }
        let open = app.buttons["Inställningar"]
        XCTAssertTrue(open.waitForExistence(timeout: 15), "the Inställningar button on Start")
        open.tap()
        // Run 51271125785: on the just-erased Simulator one tap did not open the sheet.
        if !app.buttons["Klar"].waitForExistence(timeout: 10) {
            note("no settings sheet after the first tap; on the screen: \(app.staticTexts.allElementsBoundByIndex.prefix(12).map { $0.label }), "
                 + "alerts \(XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.count)")
            shoot("inte-oppnad")
            if open.exists && open.isHittable { open.tap() }
        }
        XCTAssertTrue(app.buttons["Klar"].waitForExistence(timeout: 20), "the settings sheet")
        pause(1.5)
        shoot("installningar-overst")
    }

    /// The rows of `order` on the screen now and not yet seen, top to bottom.
    private func onScreen(excluding seen: [String]) throws -> [String] {
        let window = app.windows.firstMatch.frame
        var rows: [(id: String, label: String, frame: CGRect)] = []
        func walk(_ node: any XCUIElementSnapshot) {
            rows.append((node.identifier, node.label, node.frame))
            node.children.forEach(walk)
        }
        walk(try app.snapshot())
        var found: [(String, CGFloat)] = []
        for item in order where !seen.contains(item.name) {
            let match = rows.first { row in
                if row.frame.isEmpty || row.frame.midY <= window.minY + 90 || row.frame.midY >= window.maxY - 30 { return false }
                if let id = item.id { return row.id == id }
                return row.label.lowercased().hasPrefix((item.label ?? "").lowercased())
            }
            if let match { found.append((item.name, match.frame.minY)) }
        }
        return found.sorted { $0.1 < $1.1 }.map { $0.0 }
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// One held drag; `up` goes back towards the top. False when the sheet is gone.
    private func drag(up: Bool) -> Bool {
        let (from, to) = up ? (0.35, 0.8) : (0.75, 0.4)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to)),
                   withVelocity: .default, thenHoldForDuration: 0.3)
        pause(0.4)
        return app.buttons["Klar"].exists
    }

    /// Held drags (no flick, as the screen tour), up to 20, until the element is hittable.
    private func scroll(to target: XCUIElement, up: Bool = false) -> Bool {
        for _ in 0..<20 {
            if target.exists && target.isHittable { return true }
            if !drag(up: up) { note("the sheet closed while scrolling"); return false }
        }
        return target.exists && target.isHittable
    }

    /// Written at once, so a failed tap later does not lose it.
    private func note(_ line: String) {
        log.append(line)
        if let logFile { try? log.joined(separator: "\n").write(to: logFile, atomically: true, encoding: .utf8) }
    }

    private func pause(_ seconds: TimeInterval) { RunLoop.current.run(until: Date().addingTimeInterval(seconds)) }

    private func shoot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "t63-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
