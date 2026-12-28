// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag).
#if LUMEN_SCREEN_TOUR
import XCTest

/// T73 (Toby, Angela Schrute 2026-12-09 23:55 for Kelly's text review): Inställningar from top to bottom, page by page,
/// in the app's screenshot scenes `settings` and `settingsAdvanced` (`-LumenScreenshot`, the app's own Debug hook,
/// which shows only the top). Run by `scripts/apptest/settings_scroll.sh` on the small iPhone at the largest text size,
/// once in Swedish and once in English. Skipped in every other run (the screen tour runs the whole target).
///
/// Each page is a slow drag of about half the screen, so two pages overlap and no row falls between them. The loop
/// stops when a page looks the same as the one before (the end of the list) or after 25 pages.
///
/// Simulator only. A screenshot here is never a verification on a device.
@MainActor
final class SettingsScrollTests: XCTestCase {
    private var log: [String] = []
    private var shotNumber = 0

    func testSettingsScrolled() throws {
        let env = ProcessInfo.processInfo.environment
        guard let language = env["LUMEN_SETTINGS_LANG"], ["sv", "en"].contains(language) else {
            throw XCTSkip("T73 runs from scripts/apptest/settings_scroll.sh")
        }
        continueAfterFailure = true
        let prefix = env["LUMEN_SHOT_PREFIX"] ?? "settings-\(language)"
        for scene in ["settings", "settingsAdvanced"] {
            let app = XCUIApplication()
            app.launchArguments += ["-LumenScreenshot", scene, "-AppleLanguages", "(\(language))",
                                    "-AppleLocale", language == "sv" ? "sv_SE" : "en_US"]
            // D180: nothing here reaches a server, and if something did it would be marked as test traffic.
            app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
            app.launch()
            // 1.1 nästa, point 40: the advanced scene starts at Avancerat, the language row is above the screen.
            let topID = scene == "settingsAdvanced" ? "settings.advanced" : "settings.appLanguage"
            let top = app.descendants(matching: .any)[topID]
            if !top.waitForExistence(timeout: 15) {
                XCTFail("[\(prefix)] \(scene): the top row (\(topID)) did not appear")
                record("MISS: \(scene) top row not seen")
            }
            pause(1)
            var previous: Data?
            var pages = 0
            for page in 1...25 {
                let shot = XCUIScreen.main.screenshot()
                let png = shot.pngRepresentation
                if page > 1, png == previous {
                    record("end: \(scene) after \(pages) pages (page \(page) was the same as page \(page - 1))")
                    break
                }
                pages = page
                let attachment = XCTAttachment(screenshot: shot)
                // `<config>-NN-<screen>`, as screens_index.py reads it: one row per page, sv and en side by side.
                shotNumber += 1
                attachment.name = String(format: "%@-%02d-%@-%02d", prefix, shotNumber, scene, page)
                attachment.lifetime = .keepAlways
                add(attachment)
                record("shot: \(attachment.name ?? "") — \(scene) page \(page)")
                previous = png
                dragHalfAScreen(app)
            }
            if pages == 25 { record("note: \(scene) stopped at 25 pages before the end") }
            if pages < 2 { XCTFail("[\(prefix)] \(scene): the list did not scroll"); record("MISS: \(scene) did not scroll") }
            app.terminate()
        }
        let summary = XCTAttachment(string: log.joined(separator: "\n"))
        summary.name = "\(prefix)-settings-log"
        summary.lifetime = .keepAlways
        add(summary)
    }

    /// A slow drag from 75 % to 25 % of the screen's height: no fling, so the list stops where the finger stops.
    private func dragHalfAScreen(_ app: XCUIApplication) {
        let window = app.windows.firstMatch
        let from = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
        let to = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.3)
        // The scroll indicator fades out in about a second; until then two equal pages would not compare equal.
        pause(1.5)
    }

    private func record(_ line: String) {
        log.append(line)
        print("T73 \(line)")
    }

    private func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }
}
#endif
