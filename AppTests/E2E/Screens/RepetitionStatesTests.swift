// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import XCTest

/// T23 (Toby 2): the states of A99 and A100 that a test account cannot reach for real, through Angela's Debug scenes
/// (`-LumenScreenshot <scene>`, `RepetitionScreenshots.swift`). No server, no ElevenLabs (D180).
/// - (1) A100: `repHomeNew` has no Fler lägen and no BETA line; `repHomeStarted` has both.
/// - (2) D175: `repQuotaUsedUp` says before Skapa frågor that nothing is left. D351 (Angela Fable): in credits
///   ("Du har inga krediter kvar …"), no line in questions.
///   `repHelpTryUsedUp` says "Inga krediter kvar." and `repCredits` shows 1 236 credits, no "Frågor kvar".
/// - (3) D176: `repLength` shows "Lite längre än vanligt" and "Mycket lång" on the question rows, `repLengthEdit` the
///   note in the editor. Generated questions are nearly always normal (Oscar O60: 57/58), so a real one is rare.
/// - (5) D366: the fault lines and their buttons (`say.material.*`), and lost AirPods in both players.
/// - (4) K62/A100: `repSoundProblem` and `repHomeSoundProblem` show "Uppläsningen är tillfälligt avstängd" (A112, D200; before: "Ljudet kan inte göras just nu") and no frozen
///   "Ljud: x av y klara". Test accounts get fake audio (K62b), so the real error cannot be caused from a test.
/// These are staged states: they show what the views do with the value, not that the server sends it.
/// `LUMEN_T23_STATES` must be set (from `scripts/apptest/states.sh`). Simulator only, never a device.
@MainActor
final class RepetitionStatesTests: XCTestCase {
    private var lines: [String] = []

    func testStates() throws {
        continueAfterFailure = true
        guard ProcessInfo.processInfo.environment["LUMEN_T23_STATES"] != nil else {
            throw XCTSkip("runs from scripts/apptest/states.sh")
        }
        check("repHomeNew", "(1) new user's Start", has: [], hasNot: ["Fler lägen", "Beta · använder mikrofonen"])
        check("repHomeStarted", "(1) Start after the first exam", has: ["Fler lägen", "Beta · använder mikrofonen"], hasNot: [])
        // D351 (acca209): the scene is `stagedCredits(0)`; the largest text size says only "Inga krediter kvar."
        check("repQuotaUsedUp", "(2) Nytt prov with no credits left (D351)", has: [], hasNot: ["*frågor kvar*"],
              hasAny: ["Du har inga krediter kvar*", "Inga krediter kvar*"])
        check("repHelpTryUsedUp", "(2) the help's try page with 0 credits (D351)", has: ["Inga krediter kvar*"],
              hasNot: ["*frågor kvar*"])
        check("repCredits", "(2) the credits sheet, 1 236 credits (D351)", has: ["*1?236*"],
              hasNot: ["Frågor kvar*", "*frågor kvar*", "Vad det kostar"])
        check("repLength", "(3) question list with length classes", has: ["Lite längre än vanligt", "Mycket lång"], hasNot: [])
        check("repLengthEdit", "(3) editor of a very long question", has: ["Frågan och svaret är mycket långa*"], hasNot: [])
        check("repSoundProblem", "(4) question list when the sound cannot be made", has: ["*Uppläsningen är tillfälligt avstängd*"], hasNot: ["Ljud: * av * klara", "*Ljudet kan inte göras just nu*"])
        check("repHomeSoundProblem", "(4) Start when the sound cannot be made", has: ["*Uppläsningen är tillfälligt avstängd*"], hasNot: ["Ljud: * av * klara", "*Ljudet kan inte göras just nu*"])
        // D366 (Angela Fable, acf981a0): the fault lines on the Säg card, each with its button, and the lost AirPods in
        // both players. Staged scenes: the line and the button are shown; what the button then does is not tried here.
        check("repSayServerNo", "(5) the server said no: Försök igen (D366)", has: ["Försök igen"], hasNot: []) // the main button, no id of its own
        check("repSayLinkOffline", "(5) a link without a network: Försök igen", has: ["Försök igen"], hasNot: [],
              ids: ["say.material.retry"])
        // Punkt 66 (1.1 nästa): Fota stands in the tool row, so the line has no second camera button.
        check("repSayNoText", "(5) a PDF without text: the line, one Fota", has: ["*Fota sidorna i stället*", "Fota"], hasNot: [])
        check("repSayCamera", "(5) the camera refused: Öppna Inställningar", has: ["*får inte använda kameran*"], hasNot: [],
              ids: ["say.material.settings"])
        check("repSayShareFailed", "(5) what was shared could not be read", has: ["Det du delade gick inte att läsa*"], hasNot: [])
        check("repSayCut", "(5) a text that was too long", has: ["Texten var för lång*"], hasNot: [])
        check("repTextLostOutput", "(5) lost AirPods in the reading player",
              has: ["Ljudet till dina AirPods försvann. Tryck på spela när de är tillbaka."], hasNot: [])
        check("repPausedLostOutput", "(5) lost AirPods in the quiz player",
              has: ["Ljudet till dina AirPods försvann.", "Sätt tillbaka dem och tryck en gång för att fortsätta."],
              hasNot: ["Pausad", "Tryck på AirPods för att fortsätta"])
        let summary = XCTAttachment(string: (["T23 states (Debug scenes, simulator, not a device)", ""] + lines).joined(separator: "\n") + "\n")
        summary.name = "t23-states-log"
        summary.lifetime = .keepAlways
        add(summary)
    }

    /// T22 (D179): the name is EarMind wherever a user can see it. The icon's name on the home screen, then every Debug
    /// scene of the first start and the repetition mode: any text with "Earmind" (that exact spelling) is a finding.
    /// The wake word (A97) is spoken, not shown, and is not checked here.
    func testNameIsEarMind() throws {
        continueAfterFailure = true
        guard ProcessInfo.processInfo.environment["LUMEN_T23_STATES"] != nil else {
            throw XCTSkip("runs from scripts/apptest/states.sh")
        }
        var report: [String] = []
        // The icon: install happened through xcodebuild; the home screen shows CFBundleDisplayName under it.
        let app = XCUIApplication()
        // A184 (D299/D303): a saved yes to third-party AI, so no sheet here (T70 tests the sheet).
        if !app.launchArguments.contains("-consent.ai.answer") { app.launchArguments += ["-consent.ai.answer", "yes"] }
        app.launch()
        app.terminate()
        XCUIDevice.shared.press(.home)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let icons = springboard.icons.allElementsBoundByIndex.map(\.label)
        let ours = icons.filter { $0.range(of: "earmind", options: .caseInsensitive) != nil || $0 == "Lumen" }
        report.append("icon: \(ours.isEmpty ? "not found among \(icons.count) icons" : ours.joined(separator: ", "))")
        if !ours.contains("EarMind") { XCTFail("[t22] the icon's name is \(ours) (D179: EarMind)") }
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "t22-home-screen"
        shot.lifetime = .keepAlways
        add(shot)

        let scenes = ["fsWelcome", "fsReadMore", "fsNewDrill", "repHome", "repHomeEmpty", "repHomeNew", "repHomeStarted",
                      "repMaterial", "repMakeError", "repVoice", "repList", "repEdit", "repShare", "repShareReady",
                      "repControls", "repControlsDone", "repControlsMissing", "repPlayFirst", "repPlayThink",
                      "repPlayAnswer", "repPaused", "repWaiting", "repPublish", "repSchools", "repSchoolsEmpty",
                      "repPublication", "repHelp", "repHelpAnswer", "repHelpTry", "repHelpTryUsedUp", "repCredits", "repQuotaUsedUp", "repLength",
                      "repLengthEdit", "repSoundProblem", "repHomeSoundProblem", "gptSteps", "gptFound", "gptWrong"]
        var wrong = 0
        for scene in scenes {
            let app = XCUIApplication()
            app.launchArguments = ["-LumenScreenshot", scene, "-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
            // A184 (D299/D303): a saved yes to third-party AI, so no sheet here (T70 tests the sheet).
            if !app.launchArguments.contains("-consent.ai.answer") { app.launchArguments += ["-consent.ai.answer", "yes"] }
            app.launch()
            RunLoop.current.run(until: Date().addingTimeInterval(2))
            let texts = Set(Self.labels(in: app.debugDescription))
            let bad = texts.filter { $0.contains("Earmind") }.sorted()
            let good = texts.filter { $0.contains("EarMind") }.count
            report.append("\(bad.isEmpty ? "OK " : "FEL") \(scene): \(good) texts with EarMind" + (bad.isEmpty ? "" : "; Earmind in: " + bad.joined(separator: " | ")))
            if !bad.isEmpty {
                wrong += 1
                let shot = XCTAttachment(screenshot: app.screenshot())
                shot.name = "t22-\(scene)"
                shot.lifetime = .keepAlways
                add(shot)
            }
            app.terminate()
        }
        if wrong > 0 { XCTFail("[t22] 'Earmind' on \(wrong) of \(scenes.count) scenes") }
        let summary = XCTAttachment(string: (["T22 EarMind (Debug scenes, simulator, not a device)", ""] + report).joined(separator: "\n") + "\n")
        summary.name = "t22-name-log"
        summary.lifetime = .keepAlways
        add(summary)
    }

    /// Launches a scene and looks for texts. A pattern with * matches any text (as in a shell glob).
    private func check(_ scene: String, _ what: String, has: [String], hasNot: [String], hasAny: [String] = [],
                       ids: [String] = []) {
        let app = XCUIApplication()
        app.launchArguments = ["-LumenScreenshot", scene, "-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        // A184 (D299/D303): a saved yes to third-party AI, so no sheet here (T70 tests the sheet).
        if !app.launchArguments.contains("-consent.ai.answer") { app.launchArguments += ["-consent.ai.answer", "yes"] }
        app.launch()
        RunLoop.current.run(until: Date().addingTimeInterval(2.5))
        let tree = app.debugDescription
        var texts = Self.labels(in: tree)
        let shown = ids.filter { app.descendants(matching: .any).matching(identifier: $0).firstMatch.waitForExistence(timeout: 3) }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "t23-\(scene)"
        shot.lifetime = .keepAlways
        add(shot)
        // Run 50304698417 (next, D335/D344): Start is taller with the field open, and a List only makes the rows on
        // the screen, so "Fler lägen" was below the fold. Read the whole page: three swipes up, all texts together.
        for _ in 0..<3 {
            app.swipeUp()
            RunLoop.current.run(until: Date().addingTimeInterval(0.8))
            texts += Self.labels(in: app.debugDescription).filter { !texts.contains($0) }
        }
        var problems: [String] = []
        for id in ids where !shown.contains(id) {
            problems.append("no element \(id)")
        }
        for pattern in has where !texts.contains(where: { Self.matches($0, pattern) }) { problems.append("missing '\(pattern)'") }
        for pattern in hasNot {
            if let found = texts.first(where: { Self.matches($0, pattern) }) { problems.append("has '\(found)'") }
        }
        if !hasAny.isEmpty {
            if let hit = hasAny.first(where: { pattern in texts.contains(where: { Self.matches($0, pattern) }) }) {
                lines.append("    \(scene) matched '\(hit)'")
            } else {
                problems.append("none of " + hasAny.map { "'\($0)'" }.joined(separator: ", "))
            }
        }
        lines.append("\(problems.isEmpty ? "OK " : "FEL") \(scene): \(what)" + (problems.isEmpty ? "" : " — " + problems.joined(separator: "; ")))
        lines.append("    texts: " + texts.prefix(40).joined(separator: " | "))
        for problem in problems { XCTFail("[t23] \(scene): \(problem)") }
        app.terminate()
    }

    nonisolated static func matches(_ text: String, _ pattern: String) -> Bool {
        NSPredicate(format: "SELF LIKE %@", pattern).evaluate(with: text)
    }

    /// Every label in a `debugDescription` tree ("…, label: 'Fler lägen'").
    nonisolated static func labels(in tree: String) -> [String] {
        tree.split(separator: "\n").compactMap { line -> String? in
            guard let start = line.range(of: "label: '") else { return nil }
            let rest = line[start.upperBound...]
            guard let end = rest.range(of: "'", options: .backwards), end.lowerBound > rest.startIndex else { return nil }
            return String(rest[..<end.lowerBound])
        }
    }
}
#endif
