// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag).
#if LUMEN_SCREEN_TOUR
import XCTest

/// Toby (moln) 2027-01-01, Aron "Test the new points": the parts of 1.1 nästa 18, 76, 80, 81, 82 and 83 that a
/// screen can show. 75, 78 and 79 are covered by the app's unit tests (`P75To79Tests`) and are not repeated here.
/// Debug scenes and the real Inställningar screen; no server, no model, 0 ElevenLabs. Simulator only.
@MainActor
final class P75To84ViewTests: XCTestCase {
    private var app: XCUIApplication!
    private var lines: [String] = []

    override func setUp() async throws {
        continueAfterFailure = true
        addTeardownBlock { @MainActor [weak self] in print((self?.lines ?? []).map { "P7584 " + $0 }.joined(separator: "\n")) }
    }

    /// 18 (D375) and 83: the control check says "svar på A-nivå"; at the largest text a picture of the symbols.
    func testPoints18and83() {
        for english in [false, true] {
            launch("repControls", large: false, english: english)
            let lang = english ? "en" : "sv"
            check(find(english ? "Press once for the long answer" : "Tryck 1 gång för svaret på A-nivå") != nil, "18 \(lang): 1 press")
            check(find(english ? "Press twice for the short answer" : "Tryck 2 gånger för ett kort svar på A-nivå") != nil, "18 \(lang): 2 presses")
            if !english { check(find("A-svar") == nil, "18 sv: no 'A-svar' on the screen") }
            shot("p18-\(lang)")
            app.terminate()
        }
        launch("repControls", large: true)
        shot("p83-largest")
        app.swipeUp(); pause(0.8)
        shot("p83-largest-scrolled")
        app.terminate()
    }

    /// 76: at the largest text "Kunde inte" stands above "Kunde", both whole and pressable.
    func testPoint76() {
        launch("flipCardsBack", large: true)
        let no = app.buttons["Kunde inte"], yes = app.buttons["Kunde"]
        check(no.waitForExistence(timeout: 8) && yes.exists, "76: both buttons are there")
        if no.exists, yes.exists {
            check(no.frame.maxY <= yes.frame.minY + 1, "76: Kunde inte above Kunde (\(no.frame) / \(yes.frame))")
            check(no.isHittable && yes.isHittable, "76: both can be pressed")
        }
        shot("p76")
        app.terminate()
    }

    /// 80 (Oscar L6, third finding): the compact player names what went away before "dem".
    func testPoint80() {
        for scene in ["repPausedLostOutput"] { // the quiz player; a read text has its own line (ReadingViews)
            launch(scene, large: true)
            let title = find("Ljudet till dina AirPods försvann"), next = find("Sätt tillbaka dem")
            check(title != nil && next != nil, "80 \(scene): both lines")
            if let title, let next { check(title.frame.minY <= next.frame.minY, "80 \(scene): the title first") }
            shot("p80-\(scene)")
            app.terminate()
        }
    }

    /// 81 and 82: Inställningar names ElevenLabs and Claude; Data och integritet has no "leverantör".
    func testPoints81and82() {
        launch("settings", large: false)
        let privacy = element("settings.privacy")
        for _ in 0..<8 where !(privacy.exists && privacy.isHittable) { app.swipeUp(); pause(0.5) }
        for _ in 0..<8 where !(privacy.exists && privacy.isHittable) { app.swipeDown(); pause(0.5) }
        guard privacy.exists, privacy.isHittable else { check(false, "82: no settings.privacy row"); return }
        privacy.tap(); pause(1.5)
        // 81: the AI card stands on this screen ("Integritet och samtycke"), not on Inställningar itself.
        let card = element("settings.ai")
        for _ in 0..<6 where !card.exists { app.swipeUp(); pause(0.5) }
        check(card.exists, "81: the AI card (settings.ai)")
        check(find("Låt ElevenLabs och Claude göra ljud och text") != nil, "81: the switch names ElevenLabs and Claude")
        shot("p81")
        for _ in 0..<6 { app.swipeDown() }
        var seen = Set<String>()
        for page in 0..<6 {
            for label in app.staticTexts.allElementsBoundByIndex.map(\.label) { seen.insert(label) }
            shot("p82-\(page)")
            app.swipeUp(); pause(0.8)
        }
        let all = seen.joined(separator: " ")
        check(all.contains("Claude från Anthropic"), "82: Claude från Anthropic")
        check(all.contains("ElevenLabs"), "82: ElevenLabs")
        check(!all.lowercased().contains("leverantör"), "82: no 'leverantör'")
        check(all.contains("Mina svar"), "82: the line about the help chat and Mina svar")
        lines.append("82 texts: " + all.prefix(2500))
        app.terminate()
    }

    private func launch(_ scene: String, large: Bool, english: Bool = false) {
        app = XCUIApplication()
        app.launchArguments = ["-LumenScreenshot", scene, "-AppleLanguages", english ? "(en)" : "(sv)",
                               "-AppleLocale", english ? "en_US" : "sv_SE", "-consent.ai.answer", "yes"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] }
        app.launch()
        pause(2.5)
    }

    private func find(_ words: String) -> XCUIElement? {
        let hit = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", words)).firstMatch
        return hit.waitForExistence(timeout: 3) ? hit : nil
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    private func pause(_ seconds: TimeInterval) { RunLoop.current.run(until: Date().addingTimeInterval(seconds)) }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "p7584-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func check(_ ok: Bool, _ what: String) {
        lines.append((ok ? "OK  " : "FEL ") + what)
        if !ok { XCTFail("[p7584] \(what)") }
    }
}
#endif
