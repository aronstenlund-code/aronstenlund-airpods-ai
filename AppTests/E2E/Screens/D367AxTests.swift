// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import XCTest

/// D367 (Angela Fable, 2c7e9840), her points in "1.1 nästa", through Debug scenes. Run by
/// `WF=t62 TESTCLASS=D367AxTests`. Scenes only, no server: 0 ElevenLabs, no model call. Simulator, never a device.
/// (a) the largest text: the flashcard's last sentence and the last "Inte än" row can be scrolled to;
/// (b) the sheet Uppspelning shows Röst and Hastighet without dragging at the largest text;
/// (c) the three new strings.
@MainActor
final class D367AxTests: XCTestCase {
    private var app: XCUIApplication!
    private var lines: [String] = []

    private func summarise() {
        addTeardownBlock { @MainActor [weak self] in
            guard let self else { return }
            let summary = XCTAttachment(string: (["D367 (simulator, not a device)", ""] + self.lines).joined(separator: "\n"))
            summary.name = "d367-log"
            summary.lifetime = .keepAlways
            self.add(summary)
            print(self.lines.map { "D367 " + $0 }.joined(separator: "\n"))
        }
    }

    func testLargestTextFlashcards() {
        continueAfterFailure = true
        summarise()
        launch("flashBack", large: true)
        shot("flashBack-before")
        let answer = text("*klyvöppningarna.")
        let below = app.buttons["flashcards.notYet"]
        check(answer.waitForExistence(timeout: 5), "flashBack: the answer is there")
        check(below.exists, "flashBack: Inte än is there")
        let card = element("flashcards.back")
        for _ in 0..<6 where answer.frame.maxY > below.frame.minY { card.swipeUp(); pause(0.8) }
        shot("flashBack-scrolled")
        check(answer.frame.maxY <= below.frame.minY + 1,
              "flashBack: the answer's end can be scrolled above the buttons (end \(Int(answer.frame.maxY)), buttons \(Int(below.frame.minY)))")
        app.terminate()

        launch("flashDone", large: true)
        shot("flashDone-before")
        let again = app.buttons["flashcards.again"]
        check(again.waitForExistence(timeout: 5), "flashDone: Öva på is there")
        let last = text("Fråga 18 *")
        for _ in 0..<10 where !(last.exists && last.frame.maxY <= again.frame.minY) { app.swipeUp(); pause(0.8) }
        shot("flashDone-scrolled")
        check(last.exists && last.frame.maxY <= again.frame.minY + 1, "flashDone: the last Inte än row can be scrolled above the buttons")
        app.terminate()
    }

    func testPlaybackSheetAtTheLargestText() {
        continueAfterFailure = true
        summarise()
        launch("repSayMore", large: true)
        pause(1.5)
        shot("sheet-largest")
        for label in ["Röst*", "Hastighet*"] {
            let row = app.descendants(matching: .any).matching(NSPredicate(format: "label LIKE %@", label)).firstMatch
            check(row.waitForExistence(timeout: 5) && row.frame.maxY <= app.frame.maxY && row.frame.minY > 0,
                  "sheet: '\(label)' is on the screen without dragging")
        }
        app.terminate()
    }

    func testNewStrings() {
        continueAfterFailure = true
        summarise()
        for (scene, line) in [("repHomeEmpty", "Fota ditt material. EarMind gör frågor och svar och förhör dig i dina AirPods."),
                              ("repSayVoices", "Varje del får en egen röst, samma varje gång."),
                              ("repSoundMaking", "*Ljudet görs. Du kan starta när början är klar.*")] {
            launch(scene, large: false)
            check(text(line).waitForExistence(timeout: 8), "\(scene): '\(line)'")
            shot(scene)
            app.terminate()
        }
    }

    // MARK: Helpers

    private func launch(_ scene: String, large: Bool) {
        app = XCUIApplication()
        app.launchArguments = ["-LumenScreenshot", scene, "-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE",
                               "-consent.ai.answer", "yes"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] }
        app.launch()
        pause(2.5)
    }

    private func text(_ pattern: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label LIKE %@", pattern)).firstMatch
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    private func check(_ ok: Bool, _ what: String) {
        lines.append((ok ? "OK  " : "FEL ") + what)
        if !ok { XCTFail("[d367] \(what)") }
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "d367-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func pause(_ seconds: Double) { RunLoop.current.run(until: Date().addingTimeInterval(seconds)) }
}
#endif
