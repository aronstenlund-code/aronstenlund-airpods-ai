// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag).
#if LUMEN_SCREEN_TOUR
import XCTest

/// T83 (Toby (moln), Deangelo 2027-01-01): 1.1 nästa 78, 84 and 75 / D377 through the real views. The files are put
/// in "På min iPhone" by `scripts/apptest/t83.sh` and picked in the system's file picker. That `/exam read` is never
/// called is read by the script in the app's log. No sound is made: Spela is not pressed (0 ElevenLabs, 0 model calls).
@MainActor
final class P78ScanTests: XCTestCase {
    private var app: XCUIApplication!
    private var lines: [String] = []

    override func setUp() async throws {
        continueAfterFailure = true
        addTeardownBlock { @MainActor [weak self] in print((self?.lines ?? []).map { "T83 " + $0 }.joined(separator: "\n")) }
    }

    /// 78: a scanned PDF is read on the phone and comes up in Kolla texten.
    func testScannedPdfIsReadOnThePhone() {
        start()
        guard attachInSay("t83-skannad") else { return }
        check(element("noteCheck.sheet").waitForExistence(timeout: 40), "78: Kolla texten comes up")
        let field = app.textViews["noteCheck.text"]
        var read = ""
        let end = Date().addingTimeInterval(40)
        repeat { read = field.exists ? ((field.value as? String) ?? "") : ""; if read.isEmpty { pause(0.5) } } while read.isEmpty && Date() < end
        lines.append("78 read: \(read.replacingOccurrences(of: "\n", with: " / "))")
        check(read.contains("avdunstar"), "78: the page's words are read")
        check(!element("noteCheck.cut").exists, "78: one page, no line about 40 pages")
        check(find("Bilden sparas inte") != nil, "78: 'Bilden sparas inte'")
        check(find("EarMinds server") == nil, "78: no line about the server reading")
        shot("p78")
    }

    /// 84: a scan of 42 pages says that the first 40 are read, in Kolla texten.
    func testFortyPagesInSay() {
        start()
        guard attachInSay("t83-manga") else { return }
        // 42 pages are read one by one on the phone: slow in the Simulator. Said every minute what is on the screen.
        let sheet = element("noteCheck.sheet")
        let began = Date()
        for minute in 1...10 where !sheet.waitForExistence(timeout: 60) { dump("84 after \(minute) min") }
        lines.append(String(format: "84: waited %.0f s", Date().timeIntervalSince(began)))
        check(sheet.exists, "84: Kolla texten comes up")
        check(find("läser de första 40", 240) != nil, "84: the line about the first 40 pages")
        shot("p84-say")
    }

    /// D377: a scan without words offers the camera.
    func testScanWithoutWords() {
        start()
        guard attachInSay("t83-tom") else { return }
        check(find("har ingen text som går att läsa", 60) != nil, "78: the line about a file without text")
        check(element("noteCheck.again").exists || element("say.snap").exists, "78: a camera button")
        shot("p78-tom")
    }

    /// 75: a text over 40 000 characters is cut and says so, in Säg.
    func testLongFileInSay() {
        start()
        guard attachInSay("t83-lang") else { return }
        check(find("EarMind tar med de första", 30) != nil, "75: the line about the cut text in Säg")
        shot("p75-say")
    }

    /// 84 and 75 in Nytt prov: the scan's pages and the long text.
    func testNyttProv() {
        start()
        guard openNewQuiz() else { return }
        guard attachInNewQuiz("t83-manga") else { return }
        check(find("läser de första 40", 240) != nil, "84: Nytt prov says the first 40 pages (newDrill.pagesCut)")
        shot("p84-newdrill")
        app.terminate()
        start()
        guard openNewQuiz(), attachInNewQuiz("t83-lang") else { return }
        check(find("EarMind tar med de första", 30) != nil, "75: Nytt prov says the text is cut (newDrill.textCut)")
        shot("p75-newdrill")
    }

    // MARK: Steps

    private func start() {
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE", "-consent.ai.answer", "yes"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
        app.launch()
        if find("Välkommen till EarMind", 6) != nil {
            tap("Fortsätt")
            if find("Senare", 10) != nil { tap("Senare") }
        }
        pause(2)
        check(find("Nytt prov", 20) != nil, "Start is shown")
        plant()
    }

    /// Asks `t83.sh` to copy the files into the app's Documents and "På min iPhone".
    private func plant() {
        guard let out = ProcessInfo.processInfo.environment["LUMEN_T83_OUT"] else { return }
        let done = out + "/t83-plant.done"
        try? FileManager.default.removeItem(atPath: done)
        FileManager.default.createFile(atPath: out + "/t83-plant.request", contents: Data())
        let end = Date().addingTimeInterval(30)
        while !FileManager.default.fileExists(atPath: done), Date() < end { pause(0.5) }
        check(FileManager.default.fileExists(atPath: done), "the files were put on the phone")
    }

    private func attachInSay(_ file: String) -> Bool {
        let row = element("say.choice.material")
        guard row.waitForExistence(timeout: 10) else { check(false, "\(file): no 'Fler sätt' row"); return false }
        for n in 1...3 where !app.buttons["Lägg till fil"].exists {
            if !row.isHittable { app.swipeUp(velocity: .slow); pause(0.5) }
            if n == 2 { row.tap() } else { row.coordinate(withNormalizedOffset: CGVector(dx: n == 1 ? 0.8 : 0.3, dy: 0.5)).tap() }
            _ = app.buttons["Lägg till fil"].waitForExistence(timeout: 3)
        }
        tap("Lägg till fil")
        return pick(file)
    }

    private func openNewQuiz() -> Bool {
        tap("Nytt prov")
        let more = element("newDrill.moreWays")
        for _ in 0..<4 where !more.waitForExistence(timeout: 3) { app.swipeUp(); pause(0.5) }
        guard more.exists else { check(false, "no newDrill.moreWays in Nytt prov"); return false }
        return true
    }

    private func attachInNewQuiz(_ file: String) -> Bool {
        let more = element("newDrill.moreWays")
        if !more.isHittable { app.swipeUp(velocity: .slow); pause(0.5) }
        more.tap(); pause(1)
        tap("Lägg till dokument")
        return pick(file)
    }

    /// The picker opens on Senaste or Bläddra.
    private func pick(_ file: String) -> Bool {
        pause(3)
        var item = find("\(file)", 5)
        if item == nil {
            for tab in ["Bläddra", "Browse"] { if let t = find(tab, 2), t.isHittable { t.tap(); pause(2); break } }
            for place in ["På min iPhone", "On My iPhone"] { if let p = find(place, 2), p.isHittable { p.tap(); pause(2); break } }
            item = find("\(file)", 5)
            if item == nil, let folder = find("EarMind", 3), folder.isHittable { folder.tap(); pause(2); item = find("\(file)", 8) }
        }
        if item == nil {
            let tree = app.debugDescription.components(separatedBy: "\n")
                .filter { $0.contains("label:") || $0.contains("identifier:") }
                .map { $0.trimmingCharacters(in: .whitespaces).prefix(160) }
            print("picker: " + tree.suffix(60).joined(separator: "\npicker: "))
        }
        guard let item else { shot("filval-\(file)"); check(false, "\(file): not in the file picker"); return false }
        print("DIAG item \(item.label) type \(item.elementType.rawValue) hittable \(item.isHittable) frame \(item.frame)")
        tree("before tap")
        item.tap()
        pause(2); tree("2 s after tap")
        // Nytt prov takes several files: "Öppna" (the button itself, not "Öppna länk" behind the picker).
        let open = app.buttons["Öppna"].firstMatch
        if open.waitForExistence(timeout: 2), open.isHittable { open.tap(); print("DIAG tapped Öppna") }
        for n in 1...4 { pause(8); tree("\(n * 8) s after") }
        return true
    }

    private func tree(_ when: String) {
        let rows = app.debugDescription.components(separatedBy: "\n").filter { $0.contains("label:") || $0.contains("identifier:") }
            .map { String($0.trimmingCharacters(in: .whitespaces).prefix(170)) }
        print("DIAG == \(when) state \(app.state.rawValue)\nDIAG " + rows.prefix(140).joined(separator: "\nDIAG "))
    }

    // MARK: Helpers

    private func dump(_ when: String) {
        let labels = app.staticTexts.allElementsBoundByIndex.prefix(25).map(\.label).filter { !$0.isEmpty }
        print("T83 screen \(when): " + labels.joined(separator: " | "))
    }

    private func find(_ words: String, _ seconds: TimeInterval = 3) -> XCUIElement? {
        let hit = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", words)).firstMatch
        return hit.waitForExistence(timeout: seconds) ? hit : nil
    }

    private func tap(_ label: String) {
        let button = app.buttons[label].firstMatch
        let target = button.waitForExistence(timeout: 5) ? button : find(label, 2)
        guard let target else { check(false, "no '\(label)' to tap"); return }
        target.tap(); pause(1)
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    private func pause(_ seconds: TimeInterval) { RunLoop.current.run(until: Date().addingTimeInterval(seconds)) }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "t83-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func check(_ ok: Bool, _ what: String) {
        lines.append((ok ? "OK  " : "FEL ") + what)
        if !ok, app != nil { dump(what) }
        if !ok { XCTFail("[t83] \(what)") }
    }
}
#endif
