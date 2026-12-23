// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import XCTest

/// T83 (Toby (moln) 2026-12-23, D362/N6, Angela Fable's and Angela Schrute's rows): the flashcards from the exam's row
/// `drill.flashcards` (scene `repFlashRow`: a demo exam, nothing kept yet). Vänd, "Inte än"/"Kan", the cross half way
/// keeps the place, the end with "Öva på de N igen" (only those), the row's line after "Inte än", and next time the
/// "Inte än" card first. On a wide window (iPad, standing and lying): the card at most 560, the buttons at most 440 and
/// in the middle. Demo data, no server calls (D180). Simulator only.
@MainActor
final class FlashcardsFlowTests: XCTestCase {
    private var app: XCUIApplication!
    private var log: [String] = []
    private var logFile: URL?

    func testFlashcards() throws {
        let env = ProcessInfo.processInfo.environment
        guard let folder = env["LUMEN_T83_OUT"] else { throw XCTSkip("T83 runs from scripts/apptest/t83.sh") }
        logFile = URL(fileURLWithPath: folder).appending(path: "t83-\(env["LUMEN_T83_DEVICE"] ?? "device").txt")
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-LumenScreenshot", "repFlashRow", "-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
        app.launch()
        defer { XCUIDevice.shared.orientation = .portrait }

        let row = element("drill.flashcards")
        XCTAssertTrue(row.waitForExistence(timeout: 20), "no Vändkort row on the exam")
        note("row: \(row.label)")
        XCTAssertTrue(row.label.contains("Öva utan ljud"), "the new row's line")
        row.tap()

        // (1) Two cards, then the cross half way.
        let first = front(1, 5)
        shoot("fram")
        widths("fram", ["flashcards.front", "flashcards.show"])
        turn()
        shoot("bak")
        widths("bak", ["flashcards.back", "flashcards.notYet", "flashcards.know"])
        tap("flashcards.notYet")
        _ = front(2, 5)
        turn()
        tap("flashcards.know")
        let third = front(3, 5)
        tap("flashcards.close")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the cross did not close the cards")
        note("row after closing half way: \(row.label)")
        XCTAssertTrue(row.label.contains("1 kort att öva mer på"), "the row does not say 1 card left")
        // The place survives a restart: the normal app (no scene, so nothing is seeded again), the same stored exam.
        restart()
        XCTAssertTrue(row.label.contains("1 kort att öva mer på"), "after a restart the row says: \(row.label)")
        shoot("efter-omstart")
        row.tap()
        XCTAssertEqual(front(3, 5), third, "not the same card after a restart")

        // (2) The rest: one more "Inte än" → 3 of 5, and a round with only the two.
        turn(); tap("flashcards.notYet")
        for number in 4...5 { _ = front(number, 5); turn(); tap("flashcards.know") }
        XCTAssertTrue(app.staticTexts["Du kan 3 av 5."].waitForExistence(timeout: 5), "the end: \(texts())")
        shoot("slut")
        widths("slut", ["flashcards.again"])
        let again = element("flashcards.again")
        note("again: \(again.label)")
        XCTAssertEqual(again.label, "Öva på de 2 igen")
        again.tap()
        XCTAssertEqual(front(1, 2), first, "the first Inte än card is not first in the new round")
        turn(); tap("flashcards.know")
        XCTAssertEqual(front(2, 2), third, "the second card of the round is not the second Inte än card")
        turn(); tap("flashcards.know")
        XCTAssertTrue(app.staticTexts["Du kan alla 2."].waitForExistence(timeout: 5), "the end of the short round: \(texts())")
        tap("flashcards.done")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Klar did not close the cards")
        note("row when all are known: \(row.label)")
        XCTAssertTrue(row.label.contains("Öva utan ljud"), "the row still counts cards that are known")

        // (3) "Inte än" on the second card → next time it comes first.
        row.tap()
        _ = front(1, 5)
        turn(); tap("flashcards.know")
        let second = front(2, 5)
        turn(); tap("flashcards.notYet")
        for number in 3...5 { _ = front(number, 5); turn(); tap("flashcards.know") }
        tap("flashcards.done")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Klar did not close the cards")
        row.tap()
        XCTAssertEqual(front(1, 5), second, "next time the Inte än card does not come first")
        note("next round starts with the Inte än card: \(second)")

        // (4) Lying, on a wide window.
        if app.windows.firstMatch.frame.width >= 712 {
            XCUIDevice.shared.orientation = .landscapeLeft
            pause(3)
            widths("liggande-fram", ["flashcards.front", "flashcards.show"])
            shoot("liggande-fram")
            turn()
            widths("liggande-bak", ["flashcards.back", "flashcards.notYet", "flashcards.know"])
            shoot("liggande-bak")
        }
        note("PASSED")
    }

    // MARK: - Helpers

    private func restart() {
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = ["-RepetitionMock", "YES", "-consent.ai.answer", "yes", "-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
        app.launch()
        let row = element("drill.flashcards")
        let exam = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Biologiprovet'")).firstMatch
        // A welcome page may come first on this launch without a scene.
        for _ in 0..<6 {
            if exam.waitForExistence(timeout: 5) { break }
            for label in ["Kom igång", "Fortsätt", "Hoppa över", "Inte nu", "Klar", "Stäng"] where app.buttons[label].exists {
                note("after restart: tapped \(label)")
                app.buttons[label].firstMatch.tap()
                break
            }
        }
        XCTAssertTrue(exam.exists, "no Biologiprovet after the restart: \(texts())")
        // The exam's screen is behind "Frågor och svar" under Nästa prov (the card itself starts the quiz).
        let open = app.buttons["Frågor och svar"].firstMatch
        for _ in 0..<3 where !(open.exists && open.isHittable) { app.swipeUp() }
        XCTAssertTrue(open.waitForExistence(timeout: 5), "no 'Frågor och svar' row: \(texts())")
        open.tap()
        if !row.waitForExistence(timeout: 8) {
            shoot("efter-omstart-provet")
            XCTFail("no Vändkort row after opening the exam: \(texts())")
        }
        note("restarted: \(row.label)")
    }

    /// The front of card `number` of `total`; returns what it asks.
    private func front(_ number: Int, _ total: Int) -> String {
        let position = app.staticTexts["Kort \(number) av \(total)"]
        XCTAssertTrue(position.waitForExistence(timeout: 8), "not card \(number) of \(total): \(texts())")
        let card = element("flashcards.front")
        XCTAssertTrue(card.waitForExistence(timeout: 5), "card \(number) does not show its front")
        note("card \(number)/\(total): \(card.label)")
        return card.label
    }

    private func turn() {
        tap("flashcards.show")
        XCTAssertTrue(element("flashcards.back").waitForExistence(timeout: 5), "the card did not turn")
        pause(0.4)
    }

    private func tap(_ id: String) {
        let button = element(id)
        XCTAssertTrue(button.waitForExistence(timeout: 5), "no \(id): \(texts())")
        button.tap()
        pause(0.6)
    }

    private func widths(_ name: String, _ ids: [String]) {
        let window = app.windows.firstMatch.frame
        var low = CGFloat.greatestFiniteMagnitude, high = -CGFloat.greatestFiniteMagnitude
        for id in ids {
            let frame = element(id).frame
            note(String(format: "%@ (window %.0f): %@ %.0f wide, centre off %.0f", name, window.width, id, frame.width, frame.midX - window.midX))
            if id.hasSuffix("front") || id.hasSuffix("back") {
                XCTAssertLessThanOrEqual(frame.width, 561, "\(name): the card is wider than 560")
                XCTAssertEqual(frame.midX, window.midX, accuracy: 3, "\(name): the card is not in the middle")
            } else {
                low = min(low, frame.minX)
                high = max(high, frame.maxX)
            }
        }
        // The buttons together (Inte än and Kan share the row).
        if high > low {
            XCTAssertLessThanOrEqual(high - low, 441, "\(name): the buttons are wider than 440")
            XCTAssertEqual((low + high) / 2, window.midX, accuracy: 3, "\(name): the buttons are not in the middle")
        }
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    private func texts() -> String { app.staticTexts.allElementsBoundByIndex.prefix(12).map { $0.label }.joined(separator: " | ") }

    private func note(_ line: String) {
        log.append(line)
        if let logFile { try? log.joined(separator: "\n").write(to: logFile, atomically: true, encoding: .utf8) }
    }

    private func pause(_ seconds: TimeInterval) { RunLoop.current.run(until: Date().addingTimeInterval(seconds)) }

    private func shoot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
