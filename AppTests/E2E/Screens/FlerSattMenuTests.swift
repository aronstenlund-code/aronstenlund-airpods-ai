// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import XCTest

/// T85 (Toby (moln) 2026-12-23, Angela Fable's row for Kelly §20 point 3): the menu "Fler sätt" open, as a picture
/// (iPhone 17 Pro, light, Swedish). Demo scene, 0 ElevenLabs. Simulator only.
@MainActor
final class FlerSattMenuTests: XCTestCase {
    func testMenu() throws {
        let env = ProcessInfo.processInfo.environment
        guard let folder = env["LUMEN_T85_OUT"] else { throw XCTSkip("T85 runs from scripts/apptest/t85.sh") }
        let app = XCUIApplication()
        app.launchArguments = ["-LumenScreenshot", "repSaySimple", "-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
        app.launch()
        // The scene has a text in the field; the menu is asked for with an empty field.
        var row = app.descendants(matching: .any).matching(identifier: "say.choice.material").firstMatch
        if !row.waitForExistence(timeout: 10) {
            app.terminate()
            app.launchArguments[1] = "repHome"
            app.launch()
            row = app.descendants(matching: .any).matching(identifier: "say.choice.material").firstMatch
        }
        for _ in 0..<3 where !(row.exists && row.isHittable) { app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: 10), "no Fler sätt row")
        // The right part of the row opens the menu on the first tap (D357's runs).
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        let menu = app.buttons.allElementsBoundByIndex.map { $0.label }.filter { !$0.isEmpty }
        let picture = XCUIScreen.main.screenshot().pngRepresentation
        try picture.write(to: URL(fileURLWithPath: folder).appending(path: "shots/fler-satt-meny.png"))
        try menu.joined(separator: "\n").write(to: URL(fileURLWithPath: folder).appending(path: "t85-iphone.txt"), atomically: true, encoding: .utf8)
    }
}
#endif
