// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import XCTest

/// T84 (Toby (moln) 2026-12-23, D364, Angela Fable's row): the part of the VoiceOver fixes a UI test can read without
/// VoiceOver itself: (4) the chosen voice has the trait *selected* and no separate "Vald"; (5) a band row's name carries
/// its length and there is no second stop for the length; (6) the capsules under "Senaste" are 44 points high.
/// The double tap in the player and the announcements need VoiceOver on a phone. Demo scenes, 0 ElevenLabs.
@MainActor
final class D364VoiceOverTests: XCTestCase {
    private var app: XCUIApplication!
    private var log: [String] = []
    private var logFile: URL?

    func testD364() throws {
        let env = ProcessInfo.processInfo.environment
        guard let folder = env["LUMEN_T84_OUT"] else { throw XCTSkip("T84 runs from scripts/apptest/t84.sh") }
        logFile = URL(fileURLWithPath: folder).appending(path: "t84-\(env["LUMEN_T84_DEVICE"] ?? "device").txt")
        continueAfterFailure = true

        // (6) Senaste.
        launch("repSayStart")
        let chips = app.buttons.matching(identifier: "say.recent")
        XCTAssertTrue(chips.firstMatch.waitForExistence(timeout: 20), "no capsules under Senaste")
        for chip in chips.allElementsBoundByIndex {
            note(String(format: "say.recent '%@': %.0f x %.0f", chip.label, chip.frame.width, chip.frame.height))
            XCTAssertGreaterThanOrEqual(chip.frame.height, 43.5, "a Senaste capsule is lower than 44")
        }
        shoot("senaste")

        // (5) The band's rows.
        launch("repSayBand")
        let rows = app.descendants(matching: .any).matching(identifier: "say.band.clip")
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 20), "no rows on the band")
        for index in 0..<rows.count {
            let row = rows.element(boundBy: index)
            let texts = row.descendants(matching: .staticText).allElementsBoundByIndex.map { $0.label }
            note("band row \(index + 1): row '\(row.label)', texts \(texts)")
            XCTAssertLessThanOrEqual(texts.count, 1, "the row's name and length are two stops: \(texts)")
        }
        shoot("bandet")

        // (4) The chosen voice.
        launch("repSayVoices")
        let elsa = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Elsa'")).firstMatch
        XCTAssertTrue(elsa.waitForExistence(timeout: 20), "no voice Elsa in the sheet: \(labels())")
        elsa.tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        let again = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Elsa'")).firstMatch
        if again.exists {
            note("Elsa after choosing: '\(again.label)' selected=\(again.isSelected)")
            XCTAssertTrue(again.isSelected, "the chosen voice is not marked selected")
            let others = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Astrid' OR label BEGINSWITH 'Gustav'"))
            for other in others.allElementsBoundByIndex { XCTAssertFalse(other.isSelected, "\(other.label) is selected too") }
            XCTAssertEqual(app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Vald'")).count, 0, "'Vald' is still read as its own word")
        } else {
            note("the sheet closed after choosing: \(labels())")
        }
        shoot("rost")
    }

    private func launch(_ scene: String) {
        app?.terminate()
        app = XCUIApplication()
        app.launchArguments = ["-LumenScreenshot", scene, "-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
        app.launch()
    }

    private func labels() -> String { app.buttons.allElementsBoundByIndex.prefix(15).map { $0.label }.joined(separator: " | ") }

    private func note(_ line: String) {
        log.append(line)
        if let logFile { try? log.joined(separator: "\n").write(to: logFile, atomically: true, encoding: .utf8) }
    }

    private func shoot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
