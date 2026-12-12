// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import XCTest

/// T75 (Toby (moln), Deangelo 2026-12-12, D319/A188): what the App Store build shows, through the app's screenshot
/// scenes, which A188 makes pictures of that build (`-LumenScreenshot`, Debug only):
/// (1) `settingsAdvanced`: Avancerat folded out, but no Diagnostik (`settings.rawTranscript`, `settings.diagnostics`);
///     the control is another Avancerat row (`settings.customCommands`), so the screen really is the folded-out one.
/// (2) `canDo` ("Vad kan EarMind?"): no row says "Kommer snart" and the row "Spotify" (kör spellistan) is gone; the
///     built row "Öppna musik" (it opens Spotify) stays. The control is that rows are there at all.
/// The test build itself keeps Diagnostik (T3 and T63 open the rows every night). The voice saying EarMind is not
/// heard here (no hook for what is spoken); Angela Schrute's unit tests cover the three lines. `scripts/apptest/t75.sh`
/// (t62.sh with TEST=A188Tests) also checks the built app's Info.plist for Spotify. Simulator only.
@MainActor
final class A188Tests: XCTestCase {
    private var app: XCUIApplication!
    private var log: [String] = []
    private var folder: URL!

    // Swift 6: XCTest's setUp and tearDown are not on the main actor; each test starts and ends itself instead.
    private func begin() throws {
        let env = ProcessInfo.processInfo.environment
        guard let out = env["LUMEN_T62_OUT"] else { throw XCTSkip("T75 runs from scripts/apptest/t75.sh") }
        folder = URL(fileURLWithPath: out)
        continueAfterFailure = true
    }

    private func writeLog() {
        let file = folder.appending(path: "t75-log.txt")
        let before = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
        try? (before + log.joined(separator: "\n") + "\n").write(to: file, atomically: true, encoding: .utf8)
        log = []
    }

    func testSettingsAdvancedHasNoDiagnostics() throws {
        try begin()
        defer { writeLog() }
        launch("settingsAdvanced")
        var sawControl = false
        var found: [String] = []
        for page in 1...20 {
            if element("settings.customCommands").exists { sawControl = true }
            for id in ["settings.rawTranscript", "settings.diagnostics"] where element(id).exists && !found.contains(id) {
                found.append(id)
            }
            for word in ["Diagnostik", "Rå transkription och svar"] where app.staticTexts[word].exists && !found.contains(word) {
                found.append(word)
            }
            let before = app.debugDescription
            app.swipeUp(velocity: .slow)
            pause(1)
            if app.debugDescription == before { log.append("settingsAdvanced: the end after \(page) pages"); break }
        }
        shot("t75-installningar-avancerat")
        log.append("settingsAdvanced: control settings.customCommands \(sawControl), tester rows \(found.isEmpty ? "none" : found.joined(separator: ", "))")
        XCTAssertTrue(sawControl, "T75: no Avancerat row (settings.customCommands) in the scene settingsAdvanced, so the search proves nothing")
        XCTAssertTrue(found.isEmpty, "T75 (A188): the screenshot of Avancerat shows \(found.joined(separator: ", ")); the App Store build has no Diagnostik")
    }

    func testCanDoHasNoComingSoon() throws {
        try begin()
        defer { writeLog() }
        launch("canDo")
        var texts = Set<String>()
        for page in 1...25 {
            for text in app.staticTexts.allElementsBoundByIndex.prefix(80) where text.exists { texts.insert(text.label) }
            for button in app.buttons.allElementsBoundByIndex.prefix(80) where button.exists { texts.insert(button.label) }
            let before = app.debugDescription
            app.swipeUp(velocity: .slow)
            pause(1)
            if app.debugDescription == before { log.append("canDo: the end after \(page) pages"); break }
        }
        shot("t75-vad-kan-earmind")
        let soon = texts.filter { $0.localizedCaseInsensitiveContains("kommer snart") || $0.localizedCaseInsensitiveContains("coming soon") }
        // Run 48991292330: "Öppna musik" ("Öppnar Spotify med sökningen") is a built row and stays (it opens Spotify, or
        // the web). What A188 hides is the row "Spotify" that said Kommer snart ("EarMind, kör spellistan Plugg").
        let spotify = texts.filter { label in
            let head = label.split(separator: ",").first.map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
            return head.caseInsensitiveCompare("Spotify") == .orderedSame || label.localizedCaseInsensitiveContains("kör spellistan")
        }
        log.append("canDo: \(texts.count) texts; 'Kommer snart': \(soon.isEmpty ? "none" : soon.joined(separator: " | ")); Spotify: \(spotify.isEmpty ? "none" : spotify.joined(separator: " | "))")
        XCTAssertGreaterThan(texts.count, 10, "T75: 'Vad kan EarMind?' has almost no rows, so the search proves nothing")
        XCTAssertTrue(soon.isEmpty, "T75 (A188): 'Vad kan EarMind?' in the screenshot says Kommer snart: \(soon.joined(separator: " | "))")
        XCTAssertTrue(spotify.isEmpty, "T75 (A188): 'Vad kan EarMind?' in the screenshot shows the Spotify row: \(spotify.joined(separator: " | "))")
    }

    // MARK: - Helpers

    private func launch(_ scene: String) {
        app = XCUIApplication()
        app.launchArguments = ["-LumenScreenshot", scene, "-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
        app.launch()
        pause(3)
        log.append("launched -LumenScreenshot \(scene)")
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }
}
#endif
