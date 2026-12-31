import Foundation
import Testing
@testable import Lumen

/// A184 (D299, Deangelo 2026-12-02 after Oscar's O112 H4: App Store 5.1.2(i)): the short sheet that is shown the first
/// time something is to be sent to ElevenLabs or Anthropic outside the listening modes. Kelly's words
/// (`docs/design/upplysning-ai-och-mikrofon.md` §1). What a press does with and without a yes, what "Inte nu" leaves
/// on the screen, and the words in both languages. No network, 0 ElevenLabs.
@MainActor
@Suite struct A184AIDisclosureTests {
    private func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }

    /// With a yes saved (or when the phone does it itself) a press goes on at once, and nothing is shown.
    @Test func aPressGoesOnWhenNothingIsToBeAsked() {
        var flow = AIDisclosureFlow()
        let goesOn = flow.press(asks: false)
        #expect(goesOn)
        #expect(!flow.isAsking && !flow.saidNotNow)
    }

    /// Without a yes the sheet comes first, and the press waits.
    @Test func aPressThatWouldSendShowsTheSheetFirst() {
        var flow = AIDisclosureFlow()
        let goesOn = flow.press(asks: true)
        #expect(!goesOn, "nothing is sent before the answer")
        #expect(flow.isAsking)
    }

    /// "Jag förstår, fortsätt": the sheet goes away, and when it is gone the press is done again.
    @Test func yesDoesThePressAgainWhenTheSheetIsGone() {
        var flow = AIDisclosureFlow()
        _ = flow.press(asks: true)
        flow.yes()
        #expect(!flow.isAsking && !flow.saidNotNow)
        let first = flow.closed(), second = flow.closed()
        #expect(first, "the press that waited is done now")
        #expect(!second, "once")
        #expect(!flow.saidNotNow)
    }

    /// "Inte nu": nothing is done, and the line says what still works. The next press asks again.
    @Test func notNowLeavesTheLineAndTheNextPressAsksAgain() {
        var flow = AIDisclosureFlow()
        _ = flow.press(asks: true)
        flow.notNow()
        let done = flow.closed()
        #expect(!done, "the press is not done")
        #expect(!flow.isAsking && flow.saidNotNow)
        let goesOn = flow.press(asks: true)
        #expect(!goesOn && flow.isAsking, "it is asked again; no was not saved")
        flow.yes()
        let doneNow = flow.closed()
        #expect(doneNow && !flow.saidNotNow, "the line goes away with a yes")
    }

    /// A swipe down on the sheet is "Inte nu": never a yes.
    @Test func aSwipeDownIsNotNow() {
        var flow = AIDisclosureFlow()
        _ = flow.press(asks: true)
        flow.isAsking = false // what the sheet's binding does at a swipe
        let done = flow.closed()
        #expect(!done)
        #expect(flow.saidNotNow)
    }

    /// The line goes away when a press needs no question (the phone's own way, or a yes given in Inställningar).
    @Test func theLineGoesAwayWhenAPressGoesOn() {
        var flow = AIDisclosureFlow()
        _ = flow.press(asks: true)
        flow.notNow()
        _ = flow.closed()
        let goesOn = flow.press(asks: false)
        #expect(goesOn && !flow.saidNotNow)
    }

    /// Kelly's words, as she wrote them (§1). After D308 the sheet also comes before the help chat and Mina svar, so
    /// the text names them (Kelly 2026-12-05). A recording in Mina svar is written out on the phone and never sent,
    /// so the line about what stays on the phone is as before.
    @Test func theWordsAreKellys() {
        #expect(AIDisclosureText.title == "Så görs ljudet och texten")
        #expect(AIDisclosureText.body == "Texter, frågor och svar läses upp av **ElevenLabs**. Skriv åt mig, Sammanfatta, Komprimera, provfrågor, Mina svar och hjälpchatten görs av **Claude från Anthropic**. Claude får texten, och för provfrågor även foton och dokument du lägger till. Allt skickas bara för att göra det du ber om.")
        #expect(AIDisclosureText.saved == "Foton och dokument sparas inte. Det du vill spela igen sparas hos EarMind.")
        #expect(AIDisclosureText.stays == "Din egen inspelning, videor och telefonens egen modell stannar på telefonen.")
        #expect(AIDisclosureText.yes == "Jag förstår, fortsätt" && AIDisclosureText.notNow == "Inte nu")
        #expect(AIDisclosureText.readMore == "Läs mer om integritet")
        #expect(AIDisclosureText.afterNotNow == "Du kan spela in själv och bifoga video utan det här.")
    }

    @Test func theEnglishWordsAreKellys() {
        #expect(en("Så görs ljudet och texten") == "How the sound and text are made")
        #expect(en(AIDisclosureText.body) == "Texts, questions and answers are read aloud by **ElevenLabs**. Write it for me, Summarize, Compress, quiz questions, My answers and the help chat are done by **Claude from Anthropic**. Claude gets the text, and for quiz questions also the photos and documents you add. Everything is sent only to do what you ask.")
        #expect(en(AIDisclosureText.saved) == "Photos and documents aren't saved. What you want to play again is saved with EarMind.")
        #expect(en(AIDisclosureText.stays) == "Your own recordings, videos and the phone's own model stay on your phone.")
        #expect(en("Jag förstår, fortsätt") == "I understand, continue" && en("Inte nu") == "Not now")
        #expect(en("Läs mer om integritet") == "Read more about privacy")
        #expect(en(AIDisclosureText.afterNotNow) == "You can still record yourself and attach videos without this.")
    }

    /// Inställningar › Integritet och samtycke: the switch for the saved yes (my words; Kelly said yes to them).
    @Test func theSwitchInSettingsSaysWhoDoesWhat() {
        #expect(AIDisclosureText.settingsSwitch == "Låt ElevenLabs och Claude göra ljud och text")
        #expect(en(AIDisclosureText.settingsSwitch) == "Let ElevenLabs and Claude make sound and text")
    }

    /// The two who get the text are in bold, and the stars are not shown.
    @Test func theNamesAreBoldAndTheStarsAreGone() {
        let shown = AIDisclosureText.attributed(AIDisclosureText.body)
        let plain = String(shown.characters)
        #expect(!plain.contains("*"))
        #expect(plain.contains("ElevenLabs") && plain.contains("Claude från Anthropic"))
        let bold = shown.runs.filter { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true }
            .map { String(shown[$0.range].characters) }
        #expect(bold == ["ElevenLabs", "Claude från Anthropic"])
    }

    /// The core's question (A183) is answered by the desk from the moment it serves the consent, and the switch in
    /// Inställningar reads the same saved answer.
    @Test func theDeskAnswersTheCoresQuestion() throws {
        let defaults = try #require(UserDefaults(suiteName: "A184.\(UUID().uuidString)"))
        let consent = AIConsent(defaults: defaults, isRequired: true)
        #expect(consent.asker == nil && consent.wouldAsk)
        let desk = AIDisclosureDesk()
        desk.serve(consent)
        #expect(consent.asker != nil)
        #expect(desk.consent === consent && !desk.saidNotNow)
        consent.grant()
        #expect(desk.consent?.isGranted == true && !consent.wouldAsk)
        consent.revoke()
        #expect(desk.consent?.isGranted == false && consent.wouldAsk, "taken back in Inställningar: asked again")
    }

    /// Toby (T71): "EarMind skriver" stood in the help chat under the sheet while it asked, although nothing had been
    /// sent. While the sheet is up the answer's place is not shown; with an answer or a line it always is.
    @Test func theHelpChatSaysNothingIsBeingWrittenWhileTheSheetIsUp() {
        #expect(!HelpChatView.showsAnswerPlace(hasAnswerOrLine: false, sheetIsUp: true))
        #expect(HelpChatView.showsAnswerPlace(hasAnswerOrLine: false, sheetIsUp: false), "really waiting for an answer")
        #expect(HelpChatView.showsAnswerPlace(hasAnswerOrLine: true, sheetIsUp: true))
        #expect(HelpChatView.showsAnswerPlace(hasAnswerOrLine: true, sheetIsUp: false))
    }

    /// Toby (T71): a typed question stayed in the field. The app's log (48345244391) showed that neither Skicka nor a
    /// submit ever came: the keyboard's send key gives a field of several rows a new line. A new line typed at the
    /// end is the send key, and the question before it is what is sent; lines inside a pasted text are left alone.
    @Test func theKeyboardsSendKeySendsTheQuestion() {
        #expect(HelpChatView.typedSend(old: "Hur gör jag ett prov?", new: "Hur gör jag ett prov?\n") == "Hur gör jag ett prov?")
        #expect(HelpChatView.typedSend(old: "  Hur?  ", new: "  Hur?  \n") == "Hur?")
        #expect(HelpChatView.typedSend(old: "", new: "\n") == "", "nothing written: nothing to send, and no empty line is kept")
        #expect(HelpChatView.typedSend(old: "Hur", new: "Hur g") == nil, "an ordinary letter")
        #expect(HelpChatView.typedSend(old: "", new: "Rad ett\nRad två\n") == nil, "a pasted text keeps its lines")
        #expect(HelpChatView.typedSend(old: "Hur\n", new: "Hur") == nil, "a line taken away")
    }

    /// The block is on in the app now that there is a way to say yes (A183 left it off until the sheet was there).
    @Test func theBlockIsOnInTheApp() {
        #expect(AIConsent.isRequiredInApp)
    }

    /// Kelly: the link goes to /integritet (Ke78), which must be published first (Aron's yes). Until then it is
    /// not shown.
    @Test func thePrivacyLinkWaitsForThePage() {
        #expect(!AIDisclosure.showsPrivacyLink)
        #expect(AIDisclosure.privacyURL?.absoluteString.hasSuffix("/integritet") == true)
        // Kelly (2026-12-05): the page is one page, Swedish first, with the English part at an anchor.
        #expect(AIDisclosure.privacyURL(english: false)?.absoluteString == "https://earmind.vercel.app/integritet")
        #expect(AIDisclosure.privacyURL(english: true)?.absoluteString == "https://earmind.vercel.app/integritet#in-english")
    }
}
