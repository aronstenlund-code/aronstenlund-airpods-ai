// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import XCTest

/// T76 (Toby (moln) 2026-12-12, Angela Fable's question in her D313 review): the app on an iPad, turned to landscape.
/// Her run 48979776499 showed the app filling an iPad (A16) at iPad width, with the window handle, so it may turn too.
/// Eight of her screens, from the app's screenshot scenes (`-LumenScreenshot`, Debug only), each shot standing and
/// lying (light mode): Start with an exam, the Säg card with the keyboard up in the text field and in the style
/// field, Nytt prov with pages, the player on a question and paused, the reading, the Krediter sheet and the
/// third-party AI sheet. Logged per scene: the window, buttons outside it, and with the keyboard up whether Spela
/// (`say.play`) can be reached and lies above the keyboard. `scripts/apptest/ipad.sh`. Simulator only.
@MainActor
final class IPadLandscapeTests: XCTestCase {
    private var app: XCUIApplication!
    private var log: [String] = []
    private var folder: URL!

    private let scenes: [(scene: String, title: String)] = [
        ("repHomeStarted", "Start med prov"),
        ("repSayKeyboard", "Säg-kortet med text och tangentbordet uppe i textfältet"),
        ("repSayKeyboardStyle", "Säg-kortet med tangentbordet uppe i stilfältet"),
        ("repMaterial", "Nytt prov med sidor tillagda"),
        ("repPlayFirst", "Spelaren på en fråga"),
        ("repPaused", "Spelaren pausad"),
        ("repTextPlay", "Uppläsningen"),
        ("repCreditsSheet", "Krediter-bladet"),
        ("repAIOverNew", "Bladet om tredjeparts-AI"),
    ]

    func testLandscape() throws {
        // Swift 6: XCTest's setUp and tearDown are not on the main actor; the test starts and ends itself.
        let env = ProcessInfo.processInfo.environment
        guard let out = env["LUMEN_IPAD_OUT"] else { throw XCTSkip("T76 runs from scripts/apptest/ipad.sh") }
        folder = URL(fileURLWithPath: out)
        continueAfterFailure = true
        defer {
            XCUIDevice.shared.orientation = .portrait
            try? log.joined(separator: "\n").write(to: folder.appending(path: "t76-log.txt"), atomically: true, encoding: .utf8)
        }
        log.append("T76 iPad landscape (simulator, not a device), \(scenes.count) scenes")
        for (number, item) in scenes.enumerated() {
            let tag = String(format: "%02d-%@", number + 1, item.scene)
            XCUIDevice.shared.orientation = .portrait
            app = XCUIApplication()
            app.launchArguments = ["-LumenScreenshot", item.scene, "-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
            app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
            app.launch()
            pause(3)
            check(tag + "-staende", item.title + " (stående)")
            XCUIDevice.shared.orientation = .landscapeLeft
            pause(3)
            check(tag + "-liggande", item.title + " (liggande)")
            app.terminate()
        }
    }

    // MARK: - Checks

    private func check(_ name: String, _ title: String) {
        let window = app.windows.firstMatch.frame
        let screen = app.frame
        log.append("")
        log.append("\(name): \(title)")
        log.append(String(format: "  app %.0f×%.0f, window %.0f×%.0f at (%.0f, %.0f)", screen.width, screen.height,
                          window.width, window.height, window.minX, window.minY))
        let buttons = app.buttons.allElementsBoundByIndex.prefix(60).filter { $0.exists }
        let outside = buttons.filter { !$0.frame.isEmpty && !window.insetBy(dx: -1, dy: -1).contains($0.frame) }
            .map { "\($0.label.isEmpty ? $0.identifier : $0.label) \(Self.describe($0.frame))" }
        log.append("  buttons \(buttons.count), outside the window \(outside.count)\(outside.isEmpty ? "" : ": " + outside.prefix(8).joined(separator: " | "))")
        let keyboard = app.keyboards.firstMatch
        if name.contains("repSayKeyboard") {
            if keyboard.exists {
                // D324 (Fable): with the keyboard up Spela is in the row above the keys (`say.keyboardPlay`).
                // Run 48996277973: the app has no `say.keyboardPlay` yet (asked of Fable), so the row's Spela is also
                // found by its words in the toolbar ("Spela nu …").
                let byId = app.descendants(matching: .any).matching(identifier: "say.keyboardPlay").firstMatch
                let byWords = app.toolbars.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Spela'")).firstMatch
                let inRow = byId.exists ? byId : byWords
                let play = inRow.exists ? inRow : app.descendants(matching: .any).matching(identifier: "say.play").firstMatch
                let above = play.exists && play.frame.maxY <= keyboard.frame.minY + 1
                log.append("  keyboard \(Self.describe(keyboard.frame)); Spela (\(play.identifier.isEmpty ? play.label : play.identifier)) exists \(play.exists), hittable \(play.exists && play.isHittable), \(play.exists ? Self.describe(play.frame) : "-"), above the keyboard \(above)")
                if !(play.exists && play.isHittable && above) { log.append("  FYND: Spela kan inte nås ovanför tangentbordet") }
                let toolbar = app.toolbars.firstMatch
                if toolbar.exists {
                    let fits = toolbar.frame.maxY <= keyboard.frame.minY + 1
                    log.append("  the row above the keyboard \(Self.describe(toolbar.frame)), above it \(fits)")
                }
            } else {
                log.append("  no keyboard on the screen")
            }
        }
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private static func describe(_ frame: CGRect) -> String {
        String(format: "(%.0f, %.0f, %.0f×%.0f)", frame.minX, frame.minY, frame.width, frame.height)
    }

    private func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }
}
#endif
