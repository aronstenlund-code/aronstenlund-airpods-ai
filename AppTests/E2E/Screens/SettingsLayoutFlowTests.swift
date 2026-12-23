// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import XCTest

/// T63 (Toby (moln), Deangelo 2026-11-27 05:19), rewritten for D360 (Kelly 10a, Angela Schrute 2026-12-23): the order in
/// Inställningar from a new installation. (1) On the first screen without scrolling: the language (`settings.appLanguage`,
/// D253), the reading's voice (`settings.readingVoice`) and speed (`settings.readingSpeed`) and the credits. (2) The whole
/// list top to bottom with Avancerat folded in: …, Påminnelser (no longer under Avancerat), Historik, Integritet, the
/// account, Feedback, Om appen, Avancerat, and last "Fler lägen (beta)" with the activation words, "Läs upp svaren" and
/// the answers' voice. (3) The reading voice opens its sheet. (4) Avancerat folds out with its rows, and in again.
/// Simulator only. `scripts/apptest/t62.sh` with TEST=SettingsLayoutFlowTests.
@MainActor
final class SettingsLayoutFlowTests: XCTestCase {
    private var app: XCUIApplication!
    private var log: [String] = []
    private var logFile: URL?

    /// Written at once, so a failed tap later does not lose it.
    private func note(_ line: String) {
        log.append(line)
        save()
    }

    private func save() {
        if let logFile { try? log.joined(separator: "\n").write(to: logFile, atomically: true, encoding: .utf8) }
    }

    func testSettingsLayout() throws {
        let env = ProcessInfo.processInfo.environment
        guard let folder = env["LUMEN_T62_OUT"] else { throw XCTSkip("T63 runs from scripts/apptest/t62.sh") }
        continueAfterFailure = true
        app = XCUIApplication()
        logFile = URL(fileURLWithPath: folder).appending(path: "t63-log.txt")
        // 46208873230: "-settings.showsAdvanced NO" as a launch argument sits in the argument domain, above what
        // @AppStorage writes, so the tap on Avancerat could never fold it out. A new installation has it folded in.
        app.launchArguments += ["-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
        // A184 (D299/D303): a saved yes to third-party AI, so no sheet here (T70 tests the sheet).
        if !app.launchArguments.contains("-consent.ai.answer") { app.launchArguments += ["-consent.ai.answer", "yes"] }
        app.launch()
        defer { save() }
        XCTAssertTrue(app.staticTexts["Välkommen till EarMind"].waitForExistence(timeout: 30), "Välkommen")
        for label in ["Fortsätt", "Senare"] {
            let button = app.buttons[label]
            if button.waitForExistence(timeout: 10) { button.tap() }
            pause(1)
        }
        let open = app.buttons["Inställningar"]
        XCTAssertTrue(open.waitForExistence(timeout: 15), "the Inställningar button on Start")
        open.tap()
        XCTAssertTrue(app.buttons["Klar"].waitForExistence(timeout: 10), "the settings sheet")
        pause(1.5)
        shoot("installningar-overst")

        // (1) The top, without scrolling.
        for id in ["settings.appLanguage", "settings.readingVoice", "settings.readingSpeed", "settings.credits"] {
            let item = element(id)
            let seen = item.exists && item.isHittable
            log.append("top \(id): on the first screen \(seen)\(item.exists ? " (\(item.label.prefix(60)))" : "")")
            XCTAssertTrue(seen, "\(id) is not on the first screen of Inställningar")
        }
        // (2) The whole order, top to bottom. A Form only has the rows near the screen, so the order is the order in
        // which they first appear while scrolling (each screen sorted by its place).
        XCTAssertFalse(element("settings.voiceCommands").exists, "Röstkommandon shows before Avancerat is folded out")
        let expected: [(String, XCUIElement)] = [
            ("språk", element("settings.appLanguage")),
            ("röst för uppläsning", element("settings.readingVoice")),
            ("hastighet", element("settings.readingSpeed")),
            ("krediter", element("settings.credits")),
            ("påminnelser", labelled("Påminn mig att plugga")),
            ("historik", element("settings.history")),
            ("integritet", element("settings.privacy")),
            ("radera konto", element("settings.deleteAccount")),
            ("feedback", element("settings.feedback")),
            ("om appen", element("settings.about")),
            ("avancerat", element("settings.advanced")),
            ("fler lägen (beta)", labelled("Fler lägen (beta)")),
            ("aktiveringsord", element("activation.words")),
            // The heading of the answers' voice section stands above its switch "Läs upp svaren".
            ("röst för svaren", labelled("Röst för svaren")),
            ("läs upp svaren", labelled("Läs upp svaren")),
            // Kelly §22 (c38e9ca2): the study plan's daily reminder has its own section, the last one.
            ("studieplan", labelled("Studieplan")),
            ("påminn mig varje dag", labelled("Påminn mig varje dag")),
        ]
        var seen: [String] = []
        for step in 0..<30 {
            let window = app.windows.firstMatch.frame
            let now = expected.filter { name, item in
                !seen.contains(name) && item.exists && !item.frame.isEmpty && item.frame.midY > window.minY + 90
                    && item.frame.midY < window.maxY - 30
            }.map { ($0.0, $0.1.frame.minY) }.sorted { $0.1 < $1.1 }
            seen += now.map { $0.0 }
            if step % 2 == 0 { shoot("ordning-\(step)") }
            if seen.count == expected.count || !drag(up: false) { break }
        }
        note("order: " + seen.joined(separator: ", "))
        let wanted = expected.map { $0.0 }
        XCTAssertEqual(seen.filter { wanted.contains($0) }, wanted, "the order in Inställningar is not D360's")
        for _ in 0..<12 where !(element("settings.appLanguage").exists && element("settings.appLanguage").isHittable) { _ = drag(up: true) }
        // (3) The reading voice opens its own sheet; nothing is played or chosen.
        let voice = element("settings.readingVoice")
        if voice.exists, voice.isHittable {
            voice.tap()
            let bar = app.navigationBars["Röst"]
            XCTAssertTrue(bar.waitForExistence(timeout: 8), "the reading voice row did not open the voice sheet")
            // Run 51256121724: the bar was there, and gone a moment later at the tap on its Klar. What is on the screen,
            // second by second, so it can be told whether the sheet closes by itself.
            var open: [Bool] = []
            for second in 1...6 {
                pause(1)
                let bars = app.navigationBars.allElementsBoundByIndex.map { $0.identifier }
                let done = app.buttons.matching(identifier: "Klar").allElementsBoundByIndex.map { $0.isHittable }
                open.append(bar.exists)
                note("voice sheet after \(second) s: Röst bar \(bar.exists), bars \(bars), Klar hittable \(done), "
                     + "search field \(app.searchFields.firstMatch.exists), reading voice row hittable \(voice.exists && voice.isHittable)")
                if second == 1 || second == 6 { shoot("rostbladet-\(second)") }
            }
            note("voice sheet texts: \(app.staticTexts.allElementsBoundByIndex.prefix(16).map { $0.label })")
            XCTAssertTrue(open.allSatisfy { $0 }, "the voice sheet's bar did not stay: \(open)")
            // Its Klar: the hittable one (the sheet lies over the settings' own Klar).
            if let done = app.buttons.matching(identifier: "Klar").allElementsBoundByIndex.last(where: { $0.isHittable }) {
                done.tap()
                pause(1.5)
            }
            note("after Klar: Röst bar \(bar.exists), settings' Klar \(app.buttons["Klar"].firstMatch.exists)")
            XCTAssertFalse(bar.exists, "the voice sheet did not close with Klar")
        }
        // (3) Avancerat folds out, and in again.
        let advanced = element("settings.advanced")
        XCTAssertTrue(scroll(to: advanced), "no Avancerat row")
        advanced.tap()
        pause(1)
        shoot("installningar-avancerat")
        for (name, id) in [("Röstkommandon", "settings.voiceCommands"), ("Minne", "settings.memory"), ("Anteckningar", "settings.notes"),
                           ("Studiekort", "settings.studyCards"), ("Förberedelser", "settings.preparations"),
                           ("Egna kommandon", "settings.customCommands"), ("Diagnostik", "settings.diagnostics")] {
            let found = scroll(to: element(id))
            log.append("advanced \(name): \(found)")
            XCTAssertTrue(found, "\(name) is not under Avancerat")
        }
        XCTAssertTrue(scroll(to: advanced, up: true), "Avancerat not found again")
        advanced.tap()
        pause(1)
        log.append("after the second tap: Röstkommandon exists \(element("settings.voiceCommands").exists)")
        XCTAssertFalse(element("settings.voiceCommands").exists, "Avancerat did not fold in again")
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// A row or a heading without an identifier, by how its words begin (whatever the letter case).
    private func labelled(_ start: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH[c] %@", start)).firstMatch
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
            let (from, to) = up ? (0.3, 0.8) : (0.8, 0.3)
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to)),
                       withVelocity: .default, thenHoldForDuration: 0.3)
            pause(0.4)
            if !app.buttons["Klar"].exists { log.append("the sheet closed while scrolling"); return false }
        }
        return target.exists && target.isHittable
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
