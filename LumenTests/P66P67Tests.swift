import Foundation
import Testing
@testable import Lumen

/// 1.1 nästa, punkt 66 and 67 (Kelly): one Fota when a file has no text, and why Dela is grey.
@MainActor
@Suite struct P66P67Tests {
    private func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }

    @Test func onlyTheToolRowOffersFota() {
        #expect(SayMaterialStep.photo.isInToolRow)
        #expect(!SayMaterialStep.retry.isInToolRow)
        #expect(!SayMaterialStep.settings.isInToolRow)
    }

    @Test func aGreyDelaSaysWhy() {
        #expect(ShareHint.hint(audioReady: true, offline: false) == nil)
        #expect(ShareHint.hint(audioReady: false, offline: false) == "Går att dela när ljudet är klart.")
        #expect(ShareHint.hint(audioReady: false, offline: true) == "Går att dela när ljudet är klart.")
        #expect(ShareHint.hint(audioReady: true, offline: true) == "Går att dela när du är uppkopplad.")
        #expect(ShareHint.offlineLine == "Delas när du är uppkopplad.")
        #expect(en("Går att dela när ljudet är klart.") == "Can be shared when the audio is ready.")
        #expect(en("Går att dela när du är uppkopplad.") == "Can be shared when you're online.")
        #expect(en("Delas när du är uppkopplad.") == "Shared when you're online.")
    }
}
