import AVFoundation
import Foundation

/// D340 (1): one line said in the ear by the phone's own voice, when a text's sound did not come and the phone's
/// voice could not read the text either. With a locked phone nothing on the screen is seen, so it is said. No call
/// to anyone and no credits: Apple's voice on the phone.
@MainActor
protocol PhoneLineSpeaking: AnyObject {
    /// `language`: "sv-SE" or "en-US".
    func say(_ line: String, language: String)
}

@MainActor
final class SystemPhoneLine: PhoneLineSpeaking {
    private let synthesizer = AVSpeechSynthesizer()

    func say(_ line: String, language: String) {
        let utterance = AVSpeechUtterance(string: line)
        utterance.voice = AVSpeechSynthesisVoice(language: language)
        synthesizer.speak(utterance)
    }
}

enum NoSoundText {
    /// Kelly Ke111 §11, approved in D340; §25b (D366): "kunde inte göras".
    static var line: String { String(localized: "Ljudet kunde inte göras. Öppna EarMind.") }

    /// The voice for the line: the language the app is shown in.
    static var language: String { Bundle.main.preferredLocalizations.first?.hasPrefix("sv") == true ? "sv-SE" : "en-US" }

    /// How long a part's sound is waited for before the phone's own voice reads it.
    /// - Nothing was asked for (the start got no answer, or reading aloud is off): at once, nothing will come.
    /// - The phone already reads this text: at once.
    /// - No network: a few seconds, in case it is back at once.
    /// - Else as long as the sound of a part that long may take, a little less than the card waits before it
    ///   gives up (`SayText.giveUpAfter(waitingForChars:)`), so the phone's voice comes instead of "Försök igen".
    static func wait(asked: Bool, phoneReads: Bool, online: Bool, chars: Int) -> TimeInterval {
        if !asked || phoneReads { return 0 }
        if !online { return offline }
        return 20 + Double(min(95, max(0, chars) / 100))
    }

    static let offline: TimeInterval = 4
    /// D353 (Oscar's finding 6): said in the ear after `slowAfter` seconds without sound, once per text. Kelly's
    /// words (`docs/design/dela-till-earmind.md` §6). No "…" in what is said: the voice would read it out or pause oddly.
    static var slowLine: String { String(localized: "Det tar lite längre tid.") }
    static let slowAfter: TimeInterval = 20
    /// The line is not said when the phone's own voice takes over within this many seconds of it anyway.
    static let slowMargin: TimeInterval = 5

    static func saysSlow(waited: TimeInterval, limit: TimeInterval) -> Bool {
        waited >= slowAfter && limit - slowAfter >= slowMargin
    }
    /// Two looks for the same part further apart than this are two waits (the player was paused between them).
    static let gap: TimeInterval = 3
    /// The server's answer to Spela is waited for this long; then the text begins with the phone's own voice, and
    /// the server's sound is used when it comes.
    static let startAnswer: Duration = .seconds(15)
}
