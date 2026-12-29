import Foundation
import Testing
@testable import Lumen

/// 1.1 nästa, punkt 55, 57 and 59 (Kelly): what VoiceOver hears when the first sound is ready, when publishing or a
/// school search ends, and the actions that start a text at a paragraph.
@MainActor
@Suite struct P55To59VoiceOverTests {
    private func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }

    @Test func theFirstSoundReadyIsSaid() {
        #expect(ReadingStarts.soundReady(isText: false) == "Första frågan är klar. Du kan starta provet.")
        #expect(ReadingStarts.soundReady(isText: true) == "Ljudet för texten är klart. Du kan starta.")
        #expect(en("Första frågan är klar. Du kan starta provet.") == "The first question is ready. You can start the quiz.")
        #expect(en("Ljudet för texten är klart. Du kan starta.") == "Sound for the text is ready. You can start.")
    }

    @Test func publishingAndSearchAreSaid() {
        #expect(PublishAnnouncement.published == "Provet är publicerat.")
        #expect(PublishAnnouncement.noSchool == "Ingen skola heter så. Sök på orten i stället.")
        #expect(en("Provet är publicerat.") == "The quiz is published.")
        #expect(en("Ingen skola heter så. Sök på orten i stället.") == "No school has that name. Search for the town instead.")
    }

    @Test func aTextHasAnActionPerParagraph() {
        let parts = [
            ReadingParagraph(sentences: ["Fotosyntes"], isHeading: true, continues: false),
            ReadingParagraph(sentences: ["Växter tar ljus.", "De gör socker."], isHeading: false, continues: false),
            ReadingParagraph(sentences: [], isHeading: false, continues: false),
            ReadingParagraph(sentences: ["Syre blir över."], isHeading: false, continues: false),
        ]
        let starts = ReadingStarts.starts(parts)
        #expect(starts.map(\.name) == ["Börja vid stycke 1", "Börja vid stycke 2", "Börja vid stycke 3"])
        #expect(starts.map(\.sentence) == [0, 1, 3]) // the first sentence of each, counted through the whole text
        #expect(en("Börja vid stycke %lld") == "Start at paragraph %lld")
    }
}
