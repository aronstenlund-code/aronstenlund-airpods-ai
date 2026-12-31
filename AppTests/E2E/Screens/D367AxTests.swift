// Only in the LumenScreenTour UI-test target (AppTests/E2E/project-e2e.yml sets the flag), like ScreenTourTests.
#if LUMEN_SCREEN_TOUR
import UIKit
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

    /// Points 13, 14, 17 and 19 (Angela Fable, cb5c00db), through Debug scenes; nothing is made or played.
    /// Angela Fable 2026-12-27 10:30, points 21, 23, 24, 25 and 27 (20 is checked with 17 above).
    func testPoints20to27() {
        continueAfterFailure = true
        summarise()
        func any(_ words: String) -> XCUIElement {
            app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
        }
        // 21: the first start's Nytt prov.
        launch("repMaterialFirst", large: false)
        check(app.buttons["Fota sidor"].waitForExistence(timeout: 8), "21: Fota sidor")
        check(app.buttons["Senare"].exists, "21: Senare")
        check(element("newDrill.moreWays").exists, "21: Fler sätt")
        check(any("Bilder, text eller dokument.").exists, "21: the line under Fler sätt")
        shot("p21")
        app.terminate()

        // 23: the help's field keeps its label.
        launch("repHelp", large: false)
        let field = app.descendants(matching: .any)
            .matching(NSPredicate(format: "(label == 'Fråga om EarMind' OR placeholderValue == 'Fråga om EarMind') AND (elementType == %d OR elementType == %d)",
                                  XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue)).firstMatch
        check(field.waitForExistence(timeout: 8), "23: field 'Fråga om EarMind'")
        shot("p23")
        app.terminate()

        // 24: the heading over the listening consent in Inställningar.
        launch("repAIPrivacy", large: false)
        let heading = element("consent.listeningHeading")
        var swipes = 0
        while !heading.waitForExistence(timeout: 3), swipes < 4 { app.swipeUp(); swipes += 1 }
        check(heading.exists && heading.label == "Lyssnarlägena (beta)", "24: 'Lyssnarlägena (beta)' (is '\(heading.exists ? heading.label : "-")')")
        shot("p24")
        app.terminate()

        // 25: the try on a short text costs credits; used up, "Fyll på" opens Krediter.
        launch("repHelpTry", large: false)
        check(any("Klistra in eller skriv några meningar. Kostar krediter.").waitForExistence(timeout: 8), "25: 'Kostar krediter.'")
        app.terminate()
        launch("repHelpTryUsedUp", large: false)
        check(any("Inga krediter kvar.").waitForExistence(timeout: 8), "25: 'Inga krediter kvar.'")
        let refill = app.buttons["Fyll på"]
        check(refill.waitForExistence(timeout: 5), "25: Fyll på")
        shot("p25")
        if refill.exists {
            refill.tap(); pause(1.5)
            check(app.navigationBars["Krediter"].waitForExistence(timeout: 5), "25: Fyll på opens Krediter")
        }
        app.terminate()

        // 27: English says practice / practiced, never practis-.
        for scene in ["repSummary", "repList", "repHomeStarted"] {
            launch(scene, large: false, english: true)
            pause(2)
            check(!any("practis").exists && !any("Practis").exists, "27: no 'practis' in \(scene)")
            shot("p27-\(scene)")
            app.terminate()
        }
    }

    /// Angela Fable 2026-12-28 12:45, points 35 and 36: the largest text.
    func testPoints35and36() {
        continueAfterFailure = true
        summarise()
        // 35: Publicera prov's subject is a menu at this size, and it opens and takes a choice.
        launch("repPublish", large: true)
        let subject = app.buttons.matching(NSPredicate(format: "label == 'Ämne'")).firstMatch
        var swipes = 0
        while !(subject.exists && subject.isHittable), swipes < 6 { app.swipeUp(); swipes += 1 }
        check(subject.exists && subject.isHittable, "35: the subject menu 'Ämne' is there and hittable")
        if subject.exists && subject.isHittable {
            lines.append("    subject before: \(subject.value as? String ?? "-")")
            subject.tap(); pause(1.5)
            let physics = app.buttons["Fysik"]
            check(physics.waitForExistence(timeout: 5), "35: the menu opens (Fysik)")
            if physics.exists {
                physics.tap(); pause(1.5)
                check(subject.value as? String == "Fysik", "35: the choice is the menu's value (is '\(subject.value as? String ?? "-")')")
            }
        }
        shot("p35")
        app.terminate()

        // 36: the done sheet's two buttons stand at the bottom without scrolling.
        launch("repSummary", large: true)
        let again = element("practiceSummary.practise")
        let done = element("practiceSummary.done")
        check(again.waitForExistence(timeout: 8) && again.isHittable, "36: 'Öva … igen' is in sight")
        check(done.exists && done.isHittable, "36: 'Klar' is in sight")
        shot("p36")
        app.swipeUp(); pause(1)
        check(again.isHittable && done.isHittable, "36: both stay after scrolling")
        app.terminate()
    }

    /// Angela Fable 2026-12-28 23:05, points 42 to 44. The accent border (42) is for the eye, not for this test.
    func testPoints42to44() {
        continueAfterFailure = true
        summarise()
        func button(_ start: String) -> XCUIElement {
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
        }
        // 42: with a text in the field "Starta prov" is still there to press.
        launch("repSayText", large: false)
        let start = button("Starta prov")
        check(start.waitForExistence(timeout: 8) && start.isHittable && start.isEnabled, "42: 'Starta prov' can be pressed")
        shot("p42")
        app.terminate()

        // 43: the band's heading.
        launch("repSayLater", large: false)
        let heading = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Lägg till mer'")).firstMatch
        var swipes = 0
        while !heading.waitForExistence(timeout: 3), swipes < 3 { app.swipeUp(); swipes += 1 }
        check(heading.exists, "43: heading 'Lägg till mer'")
        shot("p43")
        app.terminate()

        // 44: at the largest text "Lägg till" stands under the exam's title and details, not beside them.
        launch("repSchoolsCards", large: true)
        let add = button("Lägg till ")
        check(add.waitForExistence(timeout: 8), "44: a 'Lägg till' button")
        if add.exists {
            let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS ' · '")).allElementsBoundByIndex
            let top = add.frame.minY
            let above = rows.contains { $0.frame.maxY <= top + 1 && $0.frame.maxY > top - 60 }
            lines.append("    add \(add.frame); rows \(rows.map { $0.frame })")
            check(above, "44: 'Lägg till' under the title and details")
        }
        shot("p44")
        app.terminate()
    }

    /// Angela Fable 2026-12-29 12:20, points 51 and 52.
    func testPoints51and52() {
        continueAfterFailure = true
        summarise()
        func any(_ words: String) -> XCUIElement {
            app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
        }
        launch("repSchoolsEmpty", large: false)
        check(any("Öppna ett av dina prov och välj Publicera prov i menyn med tre punkter").waitForExistence(timeout: 8),
              "51: the empty list says where to publish")
        check(!any("Publicera ditt nästa prov").exists, "51: the old text is gone")
        check(app.buttons["Hämta igen"].exists, "51: Hämta igen")
        shot("p51")
        app.terminate()

        launch("repSchoolSearchNone", large: false)
        check(any("Sök på orten").waitForExistence(timeout: 8), "52: the empty state says to search the town")
        check(!any("Hittar du inte skolan").exists, "52: no footer under the empty state")
        shot("p52")
        app.terminate()
    }

    /// Angela Fable 2026-12-29 22:05, points 53 to 61. A UI test cannot hear announcements or see VoiceOver's custom
    /// actions (P55To59VoiceOverTests in the build holds their words); here only what stays on screen without VoiceOver.
    func testPoints59and61WithoutVoiceOver() {
        continueAfterFailure = true
        summarise()
        launch("repText", large: false)
        let hint = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS 'Tryck på en mening för att börja där.'")).firstMatch
        var swipes = 0
        while !hint.waitForExistence(timeout: 3), swipes < 5 { app.swipeUp(); swipes += 1 }
        check(hint.exists, "59: without VoiceOver the line about pressing a sentence is there")
        shot("p59")
        app.terminate()

        launch("repAISheet", large: false)
        check(element("ai.saved").waitForExistence(timeout: 10), "61: the row about what is saved")
        shot("p61")
        app.terminate()
    }

    /// Angela Fable 2026-12-30 10:20, points 66 and 67. The hint on a grey Dela is for VoiceOver and is not read here.
    func testPoints66and67() {
        continueAfterFailure = true
        summarise()
        func any(_ words: String) -> XCUIElement {
            app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
        }
        launch("repSayNoText", large: false)
        check(any("Fota sidorna i stället").waitForExistence(timeout: 8), "66: the message about a file without text")
        check(element("say.snap").exists, "66: the camera button (say.snap)")
        check(!app.buttons["Fota sidorna"].exists, "66: no second 'Fota sidorna' under the message")
        shot("p66")
        app.terminate()

        // 73 replaced 67's line: without a network the box at the top says it, and under the questions stands the
        // ordinary line about what the friends get.
        launch("repExamOfflineLine", large: false)
        check(any("får kompisarna samma frågor").waitForExistence(timeout: 10), "73: the line about what the friends get")
        check(!any("Delas när du är uppkopplad.").exists, "73: no second line about the network")
        shot("p73")
        // The scene opens at the share line; the box is at the top of the list, off the screen until scrolled back.
        let box = any("Ingen internetanslutning")
        var swipes = 0
        while !box.waitForExistence(timeout: 3), swipes < 5 { app.swipeDown(); swipes += 1 }
        check(box.exists, "73: the box about the network")
        app.terminate()
    }

    /// 1.1 nästa, point 70: a list of over 150 lines, and a text of over 40 000 characters, pasted in the field: it is
    /// cut and the line under the field says so. Nothing is said or played (no server call).
    func testPoints70() {
        continueAfterFailure = true
        summarise()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for (text, words, what) in [
            ((1...200).map { "ord\($0) betyder sak\($0)" }.joined(separator: "\n"), "för många rader", "200 lines"),
            (String(repeating: "Fotosyntesen gör socker av ljus. ", count: 1300), "Texten var för lång", "42 900 characters"),
        ] {
            UIPasteboard.general.string = text
            launch("repHome", large: false)
            let paste = element("say.paste")
            guard paste.waitForExistence(timeout: 10) else { check(false, "70: no 'Klistra in' for \(what)"); app.terminate(); continue }
            let enabled = paste.isEnabled
            paste.tap()
            for word in ["Tillåt klistra in", "Allow Paste", "Tillåt"] {
                let button = springboard.buttons[word]
                if button.waitForExistence(timeout: 2) { button.tap(); break }
            }
            // Did anything arrive? Without this a paste the simulator did not do reads as a missing line.
            pause(2)
            // The system's paste control has not reacted to a test's tap (52967724906): then the field's own menu pastes.
            let typed = [app.textViews.firstMatch, app.textFields.firstMatch].first { $0.exists }
            if let typed, !((typed.value as? String ?? "").contains(String(text.prefix(12)))) {
                typed.tap()
                typed.press(forDuration: 1.3)
                let item = app.menuItems["Klistra in"]
                if item.waitForExistence(timeout: 4) { item.tap() }
                let allow = springboard.buttons["Tillåt klistra in"]
                if allow.waitForExistence(timeout: 3) { allow.tap() }
                pause(2)
            }
            // Either kind of field, and no crash when neither is there (52930425843): the message then says what is.
            let field = [app.textViews.firstMatch, app.textFields.firstMatch].first { $0.exists }
            let value = field?.value as? String ?? "(no field; app state \(app.state.rawValue), buttons \(app.buttons.allElementsBoundByIndex.prefix(8).map(\.label)))"
            check(value.contains(String(text.prefix(12))), "70: the pasted text is in the field, \(what) (button enabled \(enabled), field starts '\(value.prefix(300))')")
            let line = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
            var swipes = 0
            while !line.waitForExistence(timeout: 5), swipes < 3 { app.swipeUp(); swipes += 1 }
            check(line.exists, "70: the line about the cut text, \(what)")
            shot("p70")
            app.terminate()
        }
    }

    func testPoints13to19() {
        continueAfterFailure = true
        summarise()
        // 13: not enough credits for the exam: "Fyll på" under the cost line opens the credits.
        launch("repUnstartedTooMany", large: false)
        let refill = app.buttons.matching(NSPredicate(format: "label == 'Fyll på'")).firstMatch
        if refill.waitForExistence(timeout: 8) {
            check(true, "13: 'Fyll på' under the cost line")
            refill.tap(); pause(1.5)
            check(app.navigationBars["Krediter"].waitForExistence(timeout: 5), "13: 'Fyll på' opens Krediter")
        } else { check(false, "13: 'Fyll på' under the cost line") }
        shot("p13")
        app.terminate()

        // 14: the help's try row says it costs credits (the row is in the help itself, scene repHelp).
        launch("repHelp", large: false)
        let cost = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS 'EarMind gör 3 frågor med svar. Kostar krediter.'")).firstMatch
        var swipes = 0
        while !cost.waitForExistence(timeout: 3), swipes < 4 { app.swipeUp(); swipes += 1 }
        check(cost.exists, "14: 'Kostar krediter.' in the help")
        check(!app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Räknas mot'")).firstMatch.exists,
              "14: no 'Räknas mot'")
        shot("p14")
        app.terminate()

        // 17: the sheet about third-party AI, one sentence that names both companies.
        launch("repAISheet", large: false)
        let body = element("ai.body")
        check(body.waitForExistence(timeout: 10), "17: the AI sheet is up")
        let said = app.debugDescription
        // Punkt 20 (D369/D370) replaced the sentence.
        check(said.contains("Din text skickas till ElevenLabs för rösten. Text, foton och dokument skickas till Claude från Anthropic."),
              "17+20: the sentences name both companies and what is sent")
        let yes = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Jag förstår'")).firstMatch
        let no = app.buttons.matching(NSPredicate(format: "label == 'Inte nu'")).firstMatch
        check(yes.exists && no.exists, "17: Jag förstår and Inte nu")
        for button in app.buttons.allElementsBoundByIndex { lines.append("    button id=\(button.identifier) label=\(button.label)") }
        shot("p17")
        app.terminate()

        // 19: Nytt prov has Fota sidor and Fler sätt; the menu holds the five other ways.
        launch("repMaterial", large: false)
        let photo = app.buttons.matching(NSPredicate(format: "label == 'Fota sidor'")).firstMatch
        let more = element("newDrill.moreWays")
        check(photo.waitForExistence(timeout: 8), "19: Fota sidor")
        check(more.waitForExistence(timeout: 3), "19: Fler sätt")
        check(!app.buttons["Välj bilder"].exists, "19: Välj bilder is not a row of its own")
        if more.exists {
            more.tap(); pause(1.5)
            for way in ["Välj bilder", "Skriv text", "Lägg till dokument", "Klistra in länk", "Gör med ChatGPT*"] {
                let item = app.buttons.matching(NSPredicate(format: "label LIKE %@", way)).firstMatch
                check(item.waitForExistence(timeout: 3), "19: '\(way)' in the menu")
            }
            shot("p19-menu")
        }
        app.terminate()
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
