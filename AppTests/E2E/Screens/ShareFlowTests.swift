// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like SayFlowTests.
#if LUMEN_SCREEN_TOUR
import UIKit
import XCTest

/// T80 (Toby (moln), Deangelo 2026-12-18, D353/D355/D351 (3)): "Spela i EarMind" in the share sheet on `next`.
/// - The app is not brought up by the share (`ShareInbox.opensApp = false`): shared from Safari with EarMind closed,
///   and with EarMind in the background; the extension says "Det ligger i EarMind …" and EarMind stays where it was.
///   Opened afterwards, the field has what was shared.
/// - A written text that was never played and that a share replaced stands under Senaste after the app is killed.
/// - A share older than 24 h, and a half share older than an hour, are removed when the app looks (`sweep`); a new
///   half share is kept. The old ones are put in the app group's folder by the runner, with dates in the past.
/// The runner does what the test cannot (`scripts/apptest/t80.sh`): `t80-plant.request` and `t80-check.request`.
/// D367 (point 8): two unplayed texts with the same first sentence read "Fotosyntesen" and "Fotosyntesen 2".
/// Shared pages are example.com/example.org (the server's fetch-url, no model). Fake audio, nothing is played:
/// 0 ElevenLabs (D180), no model call (D323). Simulator only, never a device test.
@MainActor
final class ShareFlowTests: XCTestCase {
    private var app: XCUIApplication!
    private var springboard: XCUIApplication!
    private var safari: XCUIApplication!
    private var started = Date()
    private var shots = 0
    private var log: [String] = []
    private var sections: [String] = []
    private var findings: [String] = []
    private var out: URL!
    private var hasGroup = false

    static let run = Int(Date().timeIntervalSince1970) % 1_000_000

    func testShare() throws {
        continueAfterFailure = true
        guard let outPath = ProcessInfo.processInfo.environment["LUMEN_T80_OUT"] else { throw XCTSkip("T80 runs from scripts/apptest/t80.sh") }
        out = URL(fileURLWithPath: outPath)
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        addTeardownBlock { @MainActor [weak self] in self?.finish() }

        app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE", "-consent.ai.answer", "yes"]
        app.launchEnvironment["LUMEN_TEST_HEADER"] = "1"
        app.launch()
        guard section("Första starten till Start", { firstStart() }) else { return }
        app.terminate()
        section("Gammal delning (över 24 h) och halv delning (över 1 h) tas bort när appen tittar", { oldShares() })
        section("Delning från Safari med appen stängd: appen öppnas inte, fältet har sidan sedan", { shareClosed() })
        section("Skriven ospelad text, delning i bakgrunden, döda appen: texten under Senaste", { unplayedAfterKill() })
        section("Två texter med samma första mening: \"Fotosyntesen\" och \"Fotosyntesen 2\" under Senaste (D367)", { sameTitle() })
    }

    // MARK: Sections

    private func firstStart() -> Bool {
        guard wait(["Välkommen till EarMind"], 30) != nil else { return miss("Välkommen not shown") }
        tap(["Fortsätt"], "Fortsätt")
        if wait(["Senare"], 3) != nil { tap(["Senare"], "Senare (before D354)") }
        pause(2)
        return wait(["Inställningar"], 15) != nil || miss("Start not shown")
    }

    private func oldShares() -> Bool {
        let reply = runner("plant")
        log.append("T80 plant: \(reply)")
        if reply.hasPrefix("no answer") { hasGroup = false; return miss("the runner did not answer 'plant' (\(reply)); nothing about sharing was tested") }
        guard reply.hasPrefix("ok") else {
            note("the Simulator build has no app group folder (\(reply)); the cleaning is a phone row (9al–9an) and LumenTests' D353OscarFixesTests")
            hasGroup = false
            return true
        }
        hasGroup = true
        app.launch()
        _ = wait(["Inställningar"], 20)
        pause(4)
        var ok = true
        let field = fieldText ?? ""
        if field.contains("Gammal delning T80") { ok = miss("the share older than 24 h was put in the field") }
        let listing = runner("check")
        log.append("T80 the inbox after the app looked: \(listing)")
        guard listing.hasPrefix("left:") else { return miss("the runner did not answer 'check' (\(listing)); what was removed is not known") }
        if listing.contains("old-finished") { ok = miss("the finished share older than 24 h is still in the inbox") }
        if listing.contains("old-half") { ok = miss("the half share older than an hour is still in the inbox") }
        if !listing.contains("new-half") { ok = miss("the half share of a minute ago was removed (it should wait for the extension)") }
        screen("gammal-delning", "Start after the old shares")
        app.terminate()
        return ok
    }

    private func shareClosed() -> Bool {
        guard hasGroup else { note("no app group folder: the share sheet cannot hand anything over in this build"); return true }
        app.terminate()
        guard shareFromSafari("https://example.com", "stangd") else { return false }
        var ok = true
        log.append("T80 EarMind's state after the share (app closed): \(app.state.rawValue)")
        if app.state == .runningForeground { ok = miss("the share brought EarMind up (opensApp is false, D351 (3))") }
        app.launch()
        let end = Date().addingTimeInterval(40)
        while !(fieldText ?? "").localizedCaseInsensitiveContains("example"), Date() < end { pause(0.5) }
        let field = fieldText ?? ""
        log.append("T80 the field after opening: \(field.prefix(160))")
        log.append("T80 inboxes after EarMind opened (stangd): \(runner("where-stangd-oppnad"))") // taken, or left waiting?
        screen("stangd-oppnad", "EarMind opened after the share")
        if !field.localizedCaseInsensitiveContains("example") { ok = miss("the field does not have the shared page after EarMind was opened") }
        return ok
    }

    private func unplayedAfterKill() -> Bool {
        guard hasGroup else { note("no app group folder: the unplayed text after a share is a phone row"); return true }
        if app.state != .runningForeground { app.activate() }
        _ = wait(["Inställningar"], 15)
        stopOnCard()
        clearField()
        let words = "Ospelad text T80 \(Self.run). Den skrevs men spelades aldrig."
        guard focusField() else { return miss("the field got no keyboard") }
        field.typeText(words)
        pause(1)
        keysDown()
        guard (fieldText ?? "").contains("Ospelad text T80") else { return miss("the written text is not in the field") }
        XCUIDevice.shared.press(.home)
        pause(2)
        guard shareFromSafari("https://example.org", "bakgrund") else { return false }
        var ok = true
        log.append("T80 EarMind's state after the share (in the background): \(app.state.rawValue)")
        if app.state == .runningForeground { ok = miss("the share brought EarMind up from the background (D351 (3))") }
        app.activate()
        let end = Date().addingTimeInterval(40)
        while (fieldText ?? "").contains("Ospelad text T80"), Date() < end { pause(0.5) }
        let replaced = element("say.share.replaced").waitForExistence(timeout: 3)
        log.append("T80 the field after coming back: \((fieldText ?? "").prefix(160)); say.share.replaced \(replaced)")
        log.append("T80 inboxes after EarMind came back (bakgrund): \(runner("where-bakgrund-tillbaka"))")
        screen("bakgrund-tillbaka", "EarMind back after the share, the written text replaced")
        if (fieldText ?? "").contains("Ospelad text T80") { ok = miss("the share did not take the field's place when EarMind came back") }
        app.terminate()
        app.launch()
        _ = wait(["Inställningar"], 20)
        pause(2)
        var seen = Self.labels(in: app.debugDescription)
        for _ in 0..<2 { app.swipeUp(); pause(0.8); seen += Self.labels(in: app.debugDescription) }
        let kept = seen.first { $0.contains("Ospelad text T80") }
        log.append("T80 after the kill, under Senaste: \(kept ?? "(not there)")")
        screen("efter-dodad", "EarMind after it was killed: Senaste")
        if kept == nil { ok = miss("the written, unplayed text is not under Senaste after the app was killed (D353 (4))") }
        return ok
    }

    /// D367 (point 8): two written, unplayed texts that begin alike, each replaced by a share, then the app killed.
    private func sameTitle() -> Bool {
        guard hasGroup else { note("no app group folder: the two alike titles are not reached this way"); return true }
        for (words, tag) in [("Fotosyntesen. Syre blir över.", "lika-1"), ("Fotosyntesen. Växter gör socker av ljus.", "lika-2")] {
            if app.state != .runningForeground { app.activate() }
            _ = wait(["Inställningar"], 15)
            stopOnCard()
            clearField()
            guard focusField() else { return miss("the field got no keyboard (\(tag))") }
            field.typeText(words)
            pause(1)
            keysDown()
            guard (fieldText ?? "").contains("Fotosyntesen") else { return miss("the written text is not in the field (\(tag))") }
            XCUIDevice.shared.press(.home)
            pause(2)
            guard shareFromSafari("https://example.com/?\(tag)", tag) else { return false }
            app.activate()
            let end = Date().addingTimeInterval(40)
            while (fieldText ?? "").contains("Fotosyntesen"), Date() < end { pause(0.5) }
            if (fieldText ?? "").contains("Fotosyntesen") { return miss("the share did not take the field's place (\(tag))") }
        }
        app.terminate()
        app.launch()
        _ = wait(["Inställningar"], 20)
        pause(2)
        var seen = Self.labels(in: app.debugDescription)
        for _ in 0..<2 { app.swipeUp(); pause(0.8); seen += Self.labels(in: app.debugDescription) }
        let titles = Set(seen.filter { $0.contains("Fotosyntesen") })
        log.append("T80 labels with Fotosyntesen under Senaste: \(titles.sorted().joined(separator: " || "))")
        screen("lika-rubriker", "Senaste with two texts that begin alike")
        var ok = true
        if !titles.contains(where: { $0.contains("Fotosyntesen 2") }) { ok = miss("no capsule says 'Fotosyntesen 2' (D367 point 8)") }
        if !titles.contains(where: { !$0.contains("Fotosyntesen 2") }) { ok = miss("no capsule says 'Fotosyntesen' without the number") }
        return ok
    }

    // MARK: Safari and the share sheet

    /// Opens `address` in Safari, Dela › "Spela i EarMind" › OK. True when the extension said it is in EarMind.
    private func shareFromSafari(_ address: String, _ shot: String) -> Bool {
        XCUIDevice.shared.system.open(URL(string: address)!)
        guard safari.wait(for: .runningForeground, timeout: 20) else { return miss("Safari did not open \(address)") }
        for label in ["Fortsätt", "Continue", "Inte nu", "Not Now"] where safari.buttons[label].exists { safari.buttons[label].tap(); pause(1) }
        pause(4)
        screen("safari-\(shot)", "Safari with \(address)", in: safari)
        guard openShareSheet() else {
            log.append("safari buttons: \(Self.labels(in: safari.debugDescription, kind: "Button").prefix(30).joined(separator: " | "))")
            return miss("no Dela in Safari")
        }
        pause(2)
        guard let target = shareTarget() else {
            screen("delningsblad-\(shot)", "The share sheet without Spela i EarMind", in: safari)
            log.append("share sheet: \(Self.labels(in: safari.debugDescription).prefix(40).joined(separator: " | "))")
            return miss("'Spela i EarMind' is not in Safari's share sheet")
        }
        screen("delningsblad-\(shot)", "The share sheet", in: safari)
        target.tap()
        log.append("TAP \(target.label)")
        // Run 50404542450: the Simulator is English, so Safari hosts the extension in English ("It's in EarMind …").
        let said = safari.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@ OR label BEGINSWITH %@ OR label BEGINSWITH %@ OR label BEGINSWITH %@", "Det ligger i EarMind", "It's in EarMind", "Det gick inte", "Couldn")).firstMatch
        let end = Date().addingTimeInterval(20)
        var line: String?
        while line == nil, Date() < end {
            if said.exists { line = said.label }
            for label in Self.labels(in: safari.debugDescription) where Self.saidInEarMind(label) || label.hasPrefix("Det gick inte") || label.hasPrefix("Couldn") { line = label }
            pause(0.5)
        }
        screen("tillagg-\(shot)", "The extension", in: safari)
        log.append("T80 the extension says: \(line ?? "(nothing in 20 s)")")
        // Run 50407887377: the extension said saved, the app found nothing. Where did it write?
        log.append("T80 inboxes after the share (\(shot)): \(runner("where-\(shot)"))")
        let okButton = safari.buttons["OK"]
        if okButton.waitForExistence(timeout: 5) { okButton.tap(); pause(1) }
        guard let line, Self.saidInEarMind(line) else { return miss("the extension did not say 'Det ligger i EarMind …' (\(line ?? "nothing"))") }
        return true
    }

    private static func saidInEarMind(_ label: String) -> Bool {
        label.hasPrefix("Det ligger i EarMind") || label.hasPrefix("It's in EarMind") || label.hasPrefix("It’s in EarMind")
    }

    private func openShareSheet() -> Bool {
        if openShareSheetOnce() { return true }
        // Run 50404542450, second share: More and Page Menu existed but were not hittable (the bar was folded away).
        // A tap at the bottom edge brings Safari's bar back; then try again.
        log.append("Safari's bar is folded; tapping the bottom edge")
        safari.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.96)).tap()
        pause(2)
        if openShareSheetOnce() { return true }
        safari.swipeDown(velocity: .slow)
        pause(2)
        return openShareSheetOnce()
    }

    private func openShareSheetOnce() -> Bool {
        for label in ["Dela", "Share"] {
            let button = safari.buttons[label]
            if button.waitForExistence(timeout: 3), button.isHittable { button.tap(); log.append("TAP Safari \(label)"); return true }
        }
        // iOS 26: Dela can be in the ⋯ menu of the tab bar.
        for more in ["Mer", "More", "Fler", "Sidmeny", "Page Menu"] {
            let button = safari.buttons[more]
            guard button.exists, button.isHittable else { continue }
            button.tap(); log.append("TAP Safari \(more)"); pause(1.5)
            for label in ["Dela", "Share"] {
                let item = safari.descendants(matching: .any).matching(NSPredicate(format: "label ==[c] %@", label)).firstMatch
                if item.waitForExistence(timeout: 3) { item.tap(); log.append("TAP Safari \(more) › \(label)"); return true }
            }
        }
        return false
    }

    /// The extension in the share sheet's row of apps, or behind "Fler" at the row's end.
    private func shareTarget() -> XCUIElement? {
        let names = NSPredicate(format: "label CONTAINS[c] 'EarMind'")
        let row = safari.descendants(matching: .any).matching(names).firstMatch
        if row.waitForExistence(timeout: 5) { return row }
        for _ in 0..<3 {
            safari.collectionViews.firstMatch.cells.firstMatch.swipeLeft()
            pause(1)
            if row.exists { return row }
        }
        for more in ["Fler", "More"] {
            let button = safari.descendants(matching: .any).matching(NSPredicate(format: "label ==[c] %@", more)).firstMatch
            if button.exists { button.tap(); pause(1.5); if row.waitForExistence(timeout: 5) { return row } }
        }
        return nil
    }

    // MARK: The runner (scripts/apptest/t80.sh)

    /// Writes `t80-<what>.request` and waits for `t80-<what>.done`, whose text is the answer.
    private func runner(_ what: String) -> String {
        let done = out.appendingPathComponent("t80-\(what).done")
        try? FileManager.default.removeItem(at: done)
        try? Data().write(to: out.appendingPathComponent("t80-\(what).request"))
        let end = Date().addingTimeInterval(60)
        while Date() < end {
            if let text = try? String(contentsOf: done, encoding: .utf8) { return text.trimmingCharacters(in: .whitespacesAndNewlines) }
            pause(0.5)
        }
        return "no answer from the runner in 60 s"
    }

    // MARK: The field

    private var field: XCUIElement {
        let byLabel = app.textFields.matching(NSPredicate(format: "label BEGINSWITH[c] 'Säg i AirPods'")).firstMatch
        if byLabel.exists { return byLabel }
        return app.textViews.matching(NSPredicate(format: "label BEGINSWITH[c] 'Säg i AirPods'")).firstMatch
    }

    private var fieldText: String? { field.exists ? field.value as? String : nil }

    private func focusField() -> Bool {
        for _ in 0..<3 {
            guard field.waitForExistence(timeout: 5) else { return false }
            if field.isHittable { field.tap() } else { field.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
            let end = Date().addingTimeInterval(4)
            repeat { if app.keyboards.count > 0 { pause(0.5); return true }; pause(0.5) } while Date() < end
        }
        return false
    }

    private func clearField() {
        guard let clear = find(["Rensa texten"]), clear.isHittable else { return }
        clear.tap(); pause(1)
    }

    private func keysDown() {
        let done = app.buttons.matching(NSPredicate(format: "label ==[c] 'Klar'")).firstMatch
        if done.exists, done.isHittable { done.tap(); pause(1) }
        if app.keyboards.count > 0 { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.07)).tap(); pause(1) }
    }

    private func stopOnCard() {
        if let stop = find(["Stoppa"]), stop.isHittable { stop.tap(); pause(1.5) }
    }

    // MARK: Helpers

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    private func find(_ labels: [String]) -> XCUIElement? {
        for label in labels {
            let predicate = label.hasSuffix("*")
                ? NSPredicate(format: "label BEGINSWITH[c] %@", String(label.dropLast()))
                : NSPredicate(format: "label ==[c] %@", label)
            let button = app.buttons.matching(predicate).firstMatch
            if button.exists { return button }
            let any = app.descendants(matching: .any).matching(predicate).firstMatch
            if any.exists { return any }
        }
        return nil
    }

    private func wait(_ labels: [String], _ timeout: TimeInterval) -> XCUIElement? {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if let element = find(labels) { return element }
            pause(0.25)
        } while Date() < end
        return nil
    }

    @discardableResult
    private func tap(_ labels: [String], _ step: String) -> Bool {
        guard let element = wait(labels, 8) else { log.append("MISS tap: \(step)"); return false }
        if element.isHittable { element.tap() } else { element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
        log.append("TAP \(step)")
        return true
    }

    private func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }

    @discardableResult
    private func section(_ name: String, _ body: () -> Bool) -> Bool {
        let t0 = Date()
        log.append("=== \(name)")
        let ok = body()
        let line = String(format: "%@ %@: %.0f s", ok ? "OK " : "FEL", name, Date().timeIntervalSince(t0))
        sections.append(line)
        log.append(line)
        writeLog()
        if !ok {
            screen("fel-\(sections.count)", "Section failed: \(name)", counts: false)
            XCTFail("[t80] \(name)")
        }
        return ok
    }

    private func miss(_ what: String) -> Bool {
        log.append("MISS: \(what)")
        findings.append("FEL: " + what)
        return false
    }

    private func note(_ what: String) {
        log.append("UNCLEAR: \(what)")
        findings.append("Oklart: " + what)
    }

    private func screen(_ name: String, _ note: String, counts: Bool = true, in shown: XCUIApplication? = nil) {
        if counts { shots += 1 }
        pause(0.5)
        let fileName = String(format: "t80-%02d-%@", shots, name)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = fileName
        attachment.lifetime = .keepAlways
        add(attachment)
        let tree = (shown ?? app).debugDescription
        log.append(String(format: "SCREEN %@ at %6.1f s — %@", fileName, Date().timeIntervalSince(started), note))
        log.append("  texts: " + Self.labels(in: tree, kind: "StaticText").prefix(40).joined(separator: " | "))
        log.append("  buttons: " + Self.labels(in: tree, kind: "Button").prefix(30).joined(separator: " | "))
    }

    nonisolated static func labels(in tree: String, kind: String? = nil) -> [String] {
        tree.split(separator: "\n").compactMap { line -> String? in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if let kind, !trimmed.hasPrefix(kind + ",") { return nil }
            guard let start = trimmed.range(of: "label: '") else { return nil }
            let rest = trimmed[start.upperBound...]
            guard let end = rest.range(of: "'", options: .backwards), end.lowerBound > rest.startIndex else { return nil }
            let label = String(rest[..<end.lowerBound])
            return label.isEmpty ? nil : label
        }
    }

    @discardableResult
    private func writeLog() -> String {
        var lines = ["T80 (simulator, inte enhet), delning till EarMind (D353), x-earmind-test=1", "", "Avsnitt:"] + sections
        lines += ["", "Fynd:"] + (findings.isEmpty ? ["(inga)"] : findings.map { "- " + $0 }) + ["", "Log:"] + log + [""]
        let text = lines.joined(separator: "\n")
        try? text.write(to: out.appendingPathComponent("t80-log.txt"), atomically: true, encoding: .utf8)
        return text
    }

    private func finish() {
        let text = writeLog()
        let summary = XCTAttachment(string: text)
        summary.name = "t80-log"
        summary.lifetime = .keepAlways
        add(summary)
    }
}
#endif
