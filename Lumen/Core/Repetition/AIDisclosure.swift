import Foundation

/// A184 (D299, Deangelo 2026-12-02 after Oscar's O112 H4, App Store 5.1.2(i): "disclose … including with third-party
/// AI, and obtain explicit permission"): the first time something is to be sent to ElevenLabs or Anthropic outside the
/// listening modes, a short sheet says what is sent and to whom, and asks. The saved yes and the lock before every
/// such call are the core's (Angela Schrute's A183); here is what the views need around it.
enum AIDisclosure {
    /// Kelly (`upplysning-ai-och-mikrofon.md` §1): the link goes to `/integritet` (Ke78), which must be published
    /// first (Aron's yes; the page is older than Spela in själv, Skriv åt mig and the phone's own model, Oscar's H2).
    /// Set to true when the new page is out.
    static let showsPrivacyLink = false
    /// The page in the app's language. Kelly (2026-12-05): Ke78 is one page, Swedish first, with the English part at
    /// the anchor `#in-english`.
    static var privacyURL: URL? { privacyURL(english: AppLanguage.current == .en) }
    static func privacyURL(english: Bool) -> URL? {
        guard let page = ShopText.privacyURL else { return nil }
        return english ? URL(string: page.absoluteString + "#in-english") : page
    }
}

/// What a press that would send content out does, and what the sheet's answers leave on the screen. A value of its
/// own, so it is tested without a view. Only a yes is saved (by the core); "Inte nu" is asked again at the next press.
struct AIDisclosureFlow: Equatable {
    /// The sheet is up. (Set by the sheet's binding too: a swipe down is "Inte nu".)
    var isAsking = false
    /// "Inte nu" was the last answer: the line that says what still works is shown.
    private(set) var saidNotNow = false
    private var answeredYes = false
    /// A press waits for the sheet's answer.
    private var waits = false

    /// A press. `asks`: this press would send content to ElevenLabs or Anthropic, and no yes is saved.
    /// True: go on now. False: the sheet is shown first, and the press waits for `closed()`.
    mutating func press(asks: Bool) -> Bool {
        guard asks else {
            saidNotNow = false
            return true
        }
        answeredYes = false
        waits = true
        isAsking = true
        return false
    }

    /// "Jag förstår, fortsätt".
    mutating func yes() {
        answeredYes = true
        saidNotNow = false
        isAsking = false
    }

    /// "Inte nu".
    mutating func notNow() {
        answeredYes = false
        isAsking = false
    }

    /// The sheet is gone, by a button or by a swipe. True: the answer was yes, and the press that waited is done now
    /// (not before: it may open a sheet of its own). Anything else is "Inte nu".
    mutating func closed() -> Bool {
        isAsking = false
        guard waits else { return false }
        waits = false
        guard answeredYes else {
            saidNotNow = true
            return false
        }
        answeredYes = false
        return true
    }
}

/// Kelly's words (`docs/design/upplysning-ai-och-mikrofon.md` §1), as she wrote them.
enum AIDisclosureText {
    static var title: String { String(localized: "Så görs ljudet och texten") }
    /// The two who get the text are in bold (`attributed`).
    /// D308 (Kelly 2026-12-05): the help chat and Mina svar are behind the same yes, so they are named. (A recording in
    /// Mina svar is written out by the phone's own speech recognition; only its text goes to Claude.)
    static var body: String {
        String(localized: "Texter, frågor och svar läses upp av **ElevenLabs**. Skriv åt mig, Sammanfatta, Komprimera, provfrågor, Mina svar och hjälpchatten görs av **Claude från Anthropic**. Claude får texten, och för provfrågor även foton och dokument du lägger till. Allt skickas bara för att göra det du ber om.")
    }
    /// Kelly (2026-12-02 08:38, §1 rad 2 and §3): what is kept. D299 said "not saved with us", which is true only of
    /// photos and documents; texts and their sound are kept, to be played again.
    /// 1.1 nästa, point 46: not "on your account"; a new user has been told that none is needed.
    static var saved: String { String(localized: "Foton och dokument sparas inte. Det du vill spela igen sparas hos EarMind.") }
    static var stays: String { String(localized: "Din egen inspelning, videor och telefonens egen modell stannar på telefonen.") }
    /// D353 (a), Kelly (`docs/design/dela-till-earmind.md` §5): what happens to what is shared to EarMind. No line
    /// may say it never leaves the phone: a link and a Word document are read by the server. Not in the D299 sheet.
    static var sharedToEarMind: String {
        String(localized: "**Delat till EarMind:** text, pdf och bilder läses på telefonen. En länk eller ett Word-dokument läses av vår server när du lägger det i fältet. Det som står i fältet skickas till oss först när du trycker Spela i AirPods, och foton och dokument sparas inte.")
    }
    static var yes: String { String(localized: "Jag förstår, fortsätt") }
    static var notNow: String { String(localized: "Inte nu") }
    static var readMore: String { String(localized: "Läs mer om integritet") }
    static var afterNotNow: String { String(localized: "Du kan spela in själv och bifoga video utan det här.") }
    /// Inställningar: the switch for the saved yes (my words; Kelly said yes to them 2026-12-02 08:39).
    static var settingsSwitch: String { String(localized: "Låt ElevenLabs och Claude göra ljud och text") }

    /// The words with what stands between two stars in bold, and without the stars.
    static func attributed(_ words: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: words, options: options)) ?? AttributedString(words.replacingOccurrences(of: "**", with: ""))
    }
}
