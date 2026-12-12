// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import XCTest

/// T77 (Toby (moln) 2026-12-12, D319, Angela Fable's D313 part 2, D324). Through the app's screenshot scenes, which run
/// the mock repetition flow (MockHelp answers, no server, no model, no ElevenLabs):
/// (1) `testKeyboardOnStart`: the Säg field on Start is tapped three times, with the keyboard laid down in between. The
///     test writes the moment of each tap to `kb-taps.txt`; `scripts/apptest/t77.sh` records the screen and measures,
///     frame by frame, how much of the lower half is dark while the keyboard comes up (light mode). Before D324 the
///     lower half went empty and dark for 0.1–0.3 s.
/// (2) `testHelpLastAnswerAboveKeyboard`: five questions in the help chat (longer than the screen), the keyboard down,
///     the field tapped again: the last answer must be above the keyboard, not behind it (Fable's question 3).
/// `scripts/apptest/t77.sh`. Simulator only.
@MainActor
final class D313KeyboardTests: XCTestCase {
    private var app: XCUIApplication!
    private var log: [String] = []
    private var folder: URL!

    // Swift 6: XCTest's setUp and tearDown are not on the main actor; each test starts and ends itself instead.
    private func begin(_ scene: String) throws {
        let env = ProcessInfo.processInfo.environment
        guard let out = env["LUMEN_T77_OUT"] else { throw XCTSkip("T77 runs from scripts/apptest/t77.sh") }
        folder = URL(fileURLWithPath: out)
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = ["-LumenScreenshot", scene, "-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
        app.launch()
        pause(3)
        log.append("launched -LumenScreenshot \(scene)")
    }

    private func writeLog(_ name: String) {
        try? (log.joined(separator: "\n") + "\n").write(to: folder.appending(path: name), atomically: true, encoding: .utf8)
    }

    func testKeyboardOnStart() throws {
        try begin("repHome")
        defer { writeLog("t77-start-log.txt") }
        let write = element("say.choice.write")
        if write.waitForExistence(timeout: 10), write.isHittable { write.tap(); pause(1.5) }
        let field = sayField
        guard field.waitForExistence(timeout: 10) else {
            log.append("FEL no field 'Säg i AirPods' on Start")
            return XCTFail("T77: no Säg field on Start (say.choice.write, then the field)")
        }
        var taps: [String] = []
        for round in 1...3 {
            if app.keyboards.firstMatch.exists { laydown() }
            pause(1.5)
            shot("t77-start-fore-tryck-\(round)")
            let when = Date().timeIntervalSince1970
            field.tap()
            taps.append(String(format: "%.3f", when))
            let up = app.keyboards.firstMatch.waitForExistence(timeout: 5)
            pause(1.5)
            let play = element("say.keyboardPlay")
            log.append("round \(round): tapped at \(taps.last!), keyboard \(up), say.keyboardPlay \(play.exists) \(play.exists ? describe(play.frame) : "-")")
            shot("t77-start-tangentbord-\(round)")
        }
        try? (taps.joined(separator: "\n") + "\n").write(to: folder.appending(path: "kb-taps.txt"), atomically: true, encoding: .utf8)
    }

    func testHelpLastAnswerAboveKeyboard() throws {
        try begin("repHelp")
        defer { writeLog("t77-help-log.txt") }
        // MockHelp: "tryck" → the presses, "väd" → not about EarMind, anything else → "Det vet jag inte", "nytt prov" →
        // the steps. The last answer ("1. Tryck Nytt prov …") is the only one with its words.
        let questions = ["Hur fungerar trycken?", "Hur ändrar jag rösten?", "Hur blir vädret i morgon?",
                         "Vad gör tre tryck i AirPods?", "Hur gör jag ett nytt prov?"]
        let field = element("help.field")
        guard field.waitForExistence(timeout: 10) else {
            log.append("FEL no help.field")
            return XCTFail("T77: no help.field in the scene repHelp")
        }
        for (number, question) in questions.enumerated() {
            field.tap()
            pause(0.5)
            field.typeText(question)
            let send = element("help.send")
            if send.exists, send.isHittable { send.tap() } else { field.typeText("\n") }
            pause(2.5)
            log.append("question \(number + 1): \(question)")
        }
        shot("t77-hjalp-efter-fem")
        // Run 49019238822: the chat's label is "EarMind: 1. Tryck Nytt prov.\n2. …" (the speaker first).
        let last = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '1. Tryck Nytt prov'")).firstMatch
        guard last.waitForExistence(timeout: 10) else {
            log.append("FEL the last answer ('1. Tryck Nytt prov …') did not come")
            // Run 48996281127: what the chat shows instead (the texts, last 25).
            let texts = app.staticTexts.allElementsBoundByIndex.prefix(80).filter { $0.exists }.map { "\($0.label.prefix(70)) \(describe($0.frame))" }
            log.append("texts on the screen (\(texts.count)): " + texts.suffix(25).joined(separator: " | "))
            return XCTFail("T77: the last help answer did not come")
        }
        check(last, "after the fifth question")
        // Run 49021267958: a swipe on the chat scrolled it to the top and left the keyboard up. The help chat has no
        // Klar above the keys (its Klar closes the sheet), so the keyboard is dragged down from just above the field,
        // as a person does (scrollDismissesKeyboard), and the chat is not scrolled first.
        let keyboard = app.keyboards.firstMatch
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let x = field.frame.midX
        let from = origin.withOffset(CGVector(dx: x, dy: field.frame.minY - 12))
        let to = origin.withOffset(CGVector(dx: x, dy: app.windows.firstMatch.frame.maxY - 10))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.1)
        pause(1.5)
        log.append("keyboard after dragging it down: \(keyboard.exists); the last answer \(describe(last.frame))")
        guard !keyboard.exists else {
            log.append("FYND the keyboard in the help chat could not be laid down (a drag from above the field; no Klar above the keys)")
            shot("t77-hjalp-tangentbord-kvar")
            return
        }
        shot("t77-hjalp-tangentbord-nere")
        field.tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 5)
        pause(1.5)
        shot("t77-hjalp-falt-igen")
        check(last, "after the field was tapped again")
    }

    // MARK: - Helpers

    private func check(_ answer: XCUIElement, _ moment: String) {
        let keyboard = app.keyboards.firstMatch
        let window = app.windows.firstMatch.frame
        guard keyboard.exists else {
            log.append("\(moment): no keyboard; the last answer \(describe(answer.frame))")
            return
        }
        let top = keyboard.frame.minY
        // The field's bar lies on the keyboard; the answer's last line must be above the bar, and on the screen.
        let bar = element("help.field").frame.minY
        let limit = min(top, bar)
        let bottom = answer.frame.maxY
        let visible = bottom <= limit + 1 && bottom > window.minY + 60
        log.append("\(moment): keyboard top \(Int(top)), field bar top \(Int(bar)), the last answer \(describe(answer.frame)) → \(visible ? "above the keyboard" : "NOT above the keyboard")")
        if !visible { log.append("FEL the last answer is behind the keyboard or the field (\(moment))") }
        XCTAssertTrue(visible, "T77 (Fable's question 3): the last help answer is not above the keyboard \(moment): \(describe(answer.frame)), keyboard top \(Int(top))")
    }

    /// The keyboard down: the field's "Klar" in the row above the keys when there is one, else a swipe down on the
    /// list (scrollDismissesKeyboard), else the keyboard's own key.
    private func laydown() {
        let done = app.toolbars.buttons["Klar"]
        if done.exists, done.isHittable { done.tap(); log.append("TEST TAP Klar (the keyboard down)"); return }
        app.swipeDown(velocity: .slow)
        pause(1)
        if app.keyboards.firstMatch.exists, let key = ["Klar", "Done", "return", "retur"].lazy.map({ self.app.keyboards.buttons[$0] }).first(where: { $0.exists }) {
            key.tap()
        }
        log.append("TEST keyboard down (swipe)")
    }

    private var sayField: XCUIElement {
        let byLabel = app.textViews.matching(NSPredicate(format: "label BEGINSWITH[c] 'Säg i AirPods'")).firstMatch
        if byLabel.exists { return byLabel }
        return app.textFields.matching(NSPredicate(format: "label BEGINSWITH[c] 'Säg i AirPods'")).firstMatch
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func describe(_ frame: CGRect) -> String {
        String(format: "(%.0f, %.0f, %.0f×%.0f)", frame.minX, frame.minY, frame.width, frame.height)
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
