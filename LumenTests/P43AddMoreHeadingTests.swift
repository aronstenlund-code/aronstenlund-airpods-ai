import Foundation
import Testing
@testable import Lumen

/// 1.1 nästa, punkt 43 (Kelly): the heading over Skriv, Spela in and Video on the band says "Lägg till mer"; the
/// button that makes the band keeps "Lägg till en text till".
@MainActor
@Suite struct P43AddMoreHeadingTests {
    private func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }

    @Test func theBandHeadingSaysAddMore() {
        #expect(SayStartText.addMoreHeading == "Lägg till mer")
        #expect(en("Lägg till mer") == "Add more")
        #expect(SayStartText.addMore == "Lägg till en text till")
    }
}
