import Foundation
import Testing
@testable import Lumen

/// Kelly 1.1 nästa, punkt 17 (D369): the AI sheet before the first sound is one sentence. Both companies, what is
/// sent and that it is only for that still stand in it (5.1.1), in both languages. No network, 0 ElevenLabs.
@MainActor
@Suite struct P17AISheetLineTests {
    private func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }

    @Test func theSentenceNamesBothAndWhatIsSent() {
        #expect(AIDisclosureText.sheetLine == "Din text skickas till **ElevenLabs** (rösten) och **Claude från Anthropic** (texten) bara för att göra det.")
        #expect(en(AIDisclosureText.sheetLine) == "Your text is sent to **ElevenLabs** (the voice) and **Claude from Anthropic** (the text) only to do this.")
        let shown = String(AIDisclosureText.attributed(AIDisclosureText.sheetLine).characters)
        #expect(!shown.contains("**"))
        #expect(shown.contains("ElevenLabs") && shown.contains("Claude från Anthropic"))
    }
}
