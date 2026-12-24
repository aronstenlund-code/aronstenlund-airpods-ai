// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import XCTest

/// T82 (Toby (moln) 2026-12-22, Angela Fable's row for 10f / D360, Ke110 §2): the readable column on an iPad, standing,
/// lying and in a narrow window. From the app's screenshot scenes (`-LumenScreenshot`, Debug only): Start with an
/// exam, Säg with a text, the player (`reading.*`: playing, paused, at the end), the band and the summary. Checked on
/// each: the filled buttons (`say.play`, `say.band.addText`, `practiceSummary.practise`, `reading.restart`) are at most
/// 440 points wide and in the middle; on a wide window the content lies within 672 points; nothing is outside the
/// window. The narrow window is made by dragging iPadOS's resize handle at the bottom right corner; if the Simulator
/// does not resize, that is logged as unclear, not as a fault. Demo data, no server calls (D180). Not a device test.
@MainActor
final class IPadWidthTests: XCTestCase {
    private var app: XCUIApplication!
    private var log: [String] = []
    private var faults: [String] = []
    private var folder: URL!
    private var device = "iPad"

    private let scenes: [(scene: String, title: String)] = [
        ("repHome", "Start med prov"),
        ("repSayText", "Säg med text"),
        ("repTextPlay", "Spelaren (uppläsningen)"),
        ("repTextPaused", "Spelaren pausad"),
        ("repTextEnd", "Spelaren i slutet (Börja om)"),
        ("repSayBand", "Bandet"),
        ("repSummary", "Sammanfattningen"),
    ]
    private let buttonIDs = ["say.play", "say.band.addText", "practiceSummary.practise", "reading.restart"]

    func testIPadWidth() throws {
        let env = ProcessInfo.processInfo.environment
        guard let out = env["LUMEN_IPAD_OUT"] else { throw XCTSkip("T82 runs from scripts/apptest/t82.sh") }
        folder = URL(fileURLWithPath: out)
        device = env["LUMEN_IPAD_DEVICE"] ?? "iPad"
        continueAfterFailure = true
        defer {
            XCUIDevice.shared.orientation = .portrait
            try? log.joined(separator: "\n").write(to: folder.appending(path: "t82-\(device).txt"), atomically: true, encoding: .utf8)
        }
        log.append("T82 iPad width, \(device) (simulator, not a device)")
        let only = env["LUMEN_IPAD_SCENES"] ?? ""
        let chosen = only.isEmpty ? scenes : scenes.filter { only.contains($0.scene) }
        for item in chosen {
            XCUIDevice.shared.orientation = .portrait
            start(item.scene)
            check("\(item.scene)-staende", item.title + " (stående)")
            XCUIDevice.shared.orientation = .landscapeLeft
            pause(3)
            check("\(item.scene)-liggande", item.title + " (liggande)")
            if item.scene == "repSayBand" {
                addText("\(item.scene)-till-liggande", item.title + " (liggande)")
                app.terminate()
                XCUIDevice.shared.orientation = .portrait
                start(item.scene)
                addText("\(item.scene)-till-staende", item.title + " (stående)")
            }
            app.terminate()
        }
        // The narrow window (split screen, small window).
        XCUIDevice.shared.orientation = .landscapeLeft
        for item in chosen {
            start(item.scene)
            narrow(item.scene)
            check("\(item.scene)-smalt", item.title + " (smalt fönster)", narrowPass: true)
            app.terminate()
        }
        log.append("")
        log.append("FYND: \(faults.count)")
        faults.forEach { log.append("  " + $0) }
        if !faults.isEmpty { XCTFail("T82: \(faults.count) fault(s): " + faults.prefix(5).joined(separator: " | ")) }
    }

    private func start(_ scene: String) {
        app = XCUIApplication()
        app.launchArguments = ["-LumenScreenshot", scene, "-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
        app.launch()
        pause(3)
    }

    /// The band's "Lägg till" button shows only while a text is being added: Skriv, then a few words.
    private func addText(_ name: String, _ title: String) {
        let write = app.descendants(matching: .any).matching(identifier: "say.band.add.write").firstMatch
        guard write.waitForExistence(timeout: 2), write.isHittable else { log.append("\(name): OKLART: no say.band.add.write to tap"); return }
        write.tap()
        pause(1)
        // The open field is a SwiftUI TextField, which XCTest may see as a text field or a text view.
        let field = app.textFields.firstMatch.waitForExistence(timeout: 3) ? app.textFields.firstMatch : app.textViews.firstMatch
        if !field.waitForExistence(timeout: 3) {
            // Run 51478390633, 11" lying: one tap on Skriv opened nothing. Tap again and wait longer.
            log.append("\(name): no field after the first tap on Skriv, tapping again")
            if write.exists && write.isHittable { write.tap() }
            if !app.textFields.firstMatch.waitForExistence(timeout: 8) && !app.textViews.firstMatch.exists {
                let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                shot.name = name + "-inget-falt"
                shot.lifetime = .keepAlways
                add(shot)
                log.append("\(name): OKLART: no text field after Skriv"); return
            }
        }
        let open = app.textFields.firstMatch.exists ? app.textFields.firstMatch : app.textViews.firstMatch
        open.tap()
        pause(1)
        open.typeText("Hund betyder dog.")
        pause(2)
        // Fable 2026-12-24: with the keyboard up one "Lägg till" must be reachable: the card's button, or the one in the
        // row above the keyboard (`say.band.addText.keyboard`) when the card's is behind it.
        let card = app.descendants(matching: .any).matching(identifier: "say.band.addText").firstMatch
        let above = app.descendants(matching: .any).matching(identifier: "say.band.addText.keyboard").firstMatch
        check(name, title + ", lägger till text")
        let cardUsable = card.exists && card.isHittable, aboveUsable = above.exists && above.isHittable
        log.append("  Lägg till: card \(cardUsable), above the keyboard \(aboveUsable)"
                   + (aboveUsable ? " ('\(above.label)')" : ""))
        if !cardUsable && !aboveUsable { faults.append("\(name): no 'Lägg till' can be tapped with the keyboard up"); return }
        (aboveUsable ? above : card).tap()
        pause(2)
        let added = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Hund betyder dog'")).firstMatch
        log.append("  after the tap: the text is on the band \(added.exists), keyboard up \(app.keyboards.firstMatch.exists)")
        if !added.exists { faults.append("\(name): the text did not reach the band") }
        check(name + "-tillagd", title + ", tillagd")
    }

    private func narrow(_ scene: String) {
        let before = app.windows.firstMatch.frame
        guard before.width >= 712 else { log.append("\(scene): the window is already narrow (\(Int(before.width)))"); return }
        let corner = app.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 1)).withOffset(CGVector(dx: -5, dy: -5))
        let target = app.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 1)).withOffset(CGVector(dx: 0, dy: -5))
        corner.press(forDuration: 0.3, thenDragTo: target)
        pause(2)
        log.append("\(scene): resize drag, window \(Int(before.width)) → \(Int(app.windows.firstMatch.frame.width))")
    }

    // MARK: - Checks

    private func check(_ name: String, _ title: String, narrowPass: Bool = false) {
        let window = app.windows.firstMatch.frame
        log.append("")
        log.append("\(name): \(title)")
        log.append(String(format: "  window %.0f×%.0f at (%.0f, %.0f)", window.width, window.height, window.minX, window.minY))
        if narrowPass && window.width >= 712 { log.append("  OKLART: the window did not get narrow (\(Int(window.width)) points)") }
        for id in buttonIDs {
            let element = app.descendants(matching: .any).matching(identifier: id).firstMatch
            guard element.exists, !element.frame.isEmpty else { continue }
            let frame = element.frame
            let off = frame.midX - window.midX
            log.append(String(format: "  %@ %.0f wide, centre off %.0f", id, frame.width, off))
            if frame.width > 441 { faults.append("\(name): \(id) is \(Int(frame.width)) wide (> 440)") }
            // In the band the button shares a row with Avbryt, so only its width is checked there.
            if abs(off) > 3 && id != "say.band.addText" { faults.append("\(name): \(id) is \(Int(off)) points off the middle") }
        }
        // The column: everything between the system's top and bottom bars (they follow the window, D361).
        var minX = CGFloat.greatestFiniteMagnitude, maxX = -CGFloat.greatestFiniteMagnitude
        var outside: [String] = []
        // With the keyboard up its keys (and the row above them) are the system's and follow the window (D361).
        let keyboard = app.keyboards.firstMatch
        let floor = keyboard.exists ? keyboard.frame.minY - 70 : window.maxY - 90
        for query in [app.staticTexts, app.buttons, app.textViews, app.textFields] {
            for element in query.allElementsBoundByIndex.prefix(60) where element.exists {
                let frame = element.frame
                if frame.isEmpty || frame.minY < window.minY + 90 || frame.maxY > floor { continue }
                if !window.insetBy(dx: -1, dy: -1).contains(frame) {
                    outside.append("\(element.label.isEmpty ? element.identifier : element.label) \(Int(frame.minX))…\(Int(frame.maxX))")
                    continue
                }
                minX = min(minX, frame.minX)
                maxX = max(maxX, frame.maxX)
            }
        }
        if maxX > minX {
            log.append(String(format: "  content %.0f…%.0f, %.0f wide (air left %.0f, right %.0f)", minX, maxX, maxX - minX,
                              minX - window.minX, window.maxX - maxX))
            if window.width >= 712 && maxX - minX > 674 { faults.append("\(name): content is \(Int(maxX - minX)) wide (> 672)") }
        }
        if !outside.isEmpty {
            log.append("  outside the window: " + outside.prefix(6).joined(separator: " | "))
            faults.append("\(name): \(outside.count) element(s) outside the window: \(outside.prefix(3).joined(separator: " | "))")
        }
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
        // Written after every check, so a failed tap later does not lose it.
        try? log.joined(separator: "\n").write(to: folder.appending(path: "t82-\(device).txt"), atomically: true, encoding: .utf8)
    }

    private func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }
}
#endif
