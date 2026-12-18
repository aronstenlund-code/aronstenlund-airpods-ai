import Testing
import UIKit
@testable import Lumen

/// D341 (Angela Fable's part): the rest of a paragraph that came in a file of its own (`continues`) is drawn in
/// the same paragraph on the screen, after a space; other parts still begin a paragraph of their own.
@MainActor
struct D341SentenceTextTests {
    @Test func aContinuingPartStaysInTheSameParagraph() {
        let parts = [
            ReadingParagraph(sentences: ["Fotosyntes"], isHeading: true),
            ReadingParagraph(sentences: ["Växter tar upp ljus."]),
            ReadingParagraph(sentences: ["De gör socker av det."], continues: true),
            ReadingParagraph(sentences: ["Syre blir över."]),
        ]
        let coordinator = SentenceText.Coordinator()
        coordinator.parts = parts
        let view = UITextView()
        coordinator.build(in: view)
        #expect(view.attributedText.string == "Fotosyntes\nVäxter tar upp ljus. De gör socker av det.\nSyre blir över.")
    }
}
