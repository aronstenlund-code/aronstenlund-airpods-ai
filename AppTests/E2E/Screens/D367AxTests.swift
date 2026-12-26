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
        // The card reads as one element (its children are hidden), so the answer has no frame of its own: the label is
        // checked here, and whether the end scrolls into view is read from the two pictures.
        let card = element("flashcards.back")
        check(card.waitForExistence(timeout: 5) && card.label.hasSuffix("genom klyvöppningarna."),
              "flashBack: the card's label ends with the last sentence")
        check(app.buttons["flashcards.notYet"].isHittable, "flashBack: Inte än can be pressed")
        for _ in 0..<4 { card.swipeUp(); pause(0.8) }
        shot("flashBack-scrolled")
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
                              ("repTextMaking", "*Ljudet görs. Du kan starta när början är klar.*")] {
            launch(scene, large: false)
            check(text(line).waitForExistence(timeout: 8), "\(scene): '\(line)'")
            shot(scene)
            app.terminate()
        }
    }

    /// Point 12 (0ea6f378): the empty Start has no book at the accessibility sizes, and has it at the standard size.
    func testEmptyStartBook() {
        continueAfterFailure = true
        summarise()
        for large in [false, true] {
            launch("repHomeEmpty", large: large)
            let size = large ? "largest" : "standard"
            let heading = text("Kom förberedd till provet")
            check(heading.waitForExistence(timeout: 8), "empty Start, \(size): the heading is there")
            // Run 51942866904: the book is decorative and not in the accessibility tree, at any size. So the gap
            // between "Fler sätt" and the heading is measured: a book at the largest size took a third of the screen.
            let more = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Fler sätt'")).firstMatch
            if more.waitForExistence(timeout: 5), heading.exists {
                let gap = Int(heading.frame.minY - more.frame.maxY)
                lines.append("    gap under Fler sätt, \(size): \(gap) pt")
                if large { check(gap < 80, "empty Start, largest: the heading stands right under Fler sätt (gap \(gap) pt)") }
            } else {
                check(false, "empty Start, \(size): Fler sätt and the heading found")
            }
            shot("home-empty-\(size)")
            app.terminate()
        }
    }

    /// Point 11 (Angela Schrute): the voice sheet shows the server's Swedish descriptions only in Swedish.
    func testVoiceDescriptions() {
        continueAfterFailure = true
        summarise()
        for english in [false, true] {
            launch("repSayVoices", large: false, english: english)
            let name = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Astrid'")).firstMatch
            check(name.waitForExistence(timeout: 8), "voice sheet, \(english ? "en" : "sv"): Astrid is listed")
            let described = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label CONTAINS 'Lugn, rikssvenska'")).firstMatch.exists
            check(described != english, "voice sheet, \(english ? "en: no" : "sv:") 'Lugn, rikssvenska' (seen: \(described))")
            shot("voices-\(english ? "en" : "sv")")
            app.terminate()
        }
    }

    // MARK: Helpers

    private func launch(_ scene: String, large: Bool, english: Bool = false) {
        app = XCUIApplication()
        app.launchArguments = ["-LumenScreenshot", scene, "-AppleLanguages", english ? "(en)" : "(sv)",
                               "-AppleLocale", english ? "en_US" : "sv_SE",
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
        // t62.sh does not export attachments; what is in its out folder is uploaded.
        if let out = ProcessInfo.processInfo.environment["LUMEN_T62_OUT"] {
            try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: out).appendingPathComponent("d367-\(name).png"))
        }
    }

    private func pause(_ seconds: Double) { RunLoop.current.run(until: Date().addingTimeInterval(seconds)) }
}
#endif
