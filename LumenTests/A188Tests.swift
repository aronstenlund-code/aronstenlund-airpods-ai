import Foundation
import Testing
@testable import Lumen

/// A188 (D319, Deangelo's answers to the D313 questions): the App Store build shows only what is built and only lines
/// a person can read. Diagnostik under Avancerat and the row "Spotify – Kommer snart" are for us and our testers
/// (Debug and Beta); Info.plist declares nothing for Spotify until the feature exists; and the app's voice says
/// EarMind, as its texts do.
@MainActor
@Suite struct A188Tests {
    // MARK: Only what is built

    @Test func theAppStoreListHasNoRowThatSaysComingSoon() {
        let all = LumenCapability.all
        #expect(all.contains { $0.setup == .soon }, "the control: the whole list has a row that is not built")
        let store = LumenCapability.visible(all, forTesters: false)
        #expect(!store.contains { $0.setup == .soon })
        #expect(!store.contains { $0.id == "spotify" })
        #expect(store == all.filter { $0.setup != .soon }, "nothing else goes, and the order stays")
        #expect(store.contains { $0.id == "music" } && store.contains { $0.id == "call" }, "what is built stays")
        #expect(LumenCapability.visible(all, forTesters: true) == all, "our testers see the whole list")
    }

    /// A screenshot is a picture of the App Store build, so it hides what only testers see.
    @Test func aScreenshotShowsWhatTheAppStoreBuildShows() {
        #expect(!TestModeBuild.showsTesterRows(screenshot: true))
        #expect(TestModeBuild.showsTesterRows(screenshot: false) == TestModeBuild.isAvailable)
    }

    /// Oscar 2026-12-12: sharing is built, so the line for a share that cannot be made does not say it is coming.
    @Test func noLineAboutSharingSaysItIsComing() {
        #expect(DrillShareError.notAvailable.userMessage == "Delning går inte just nu.")
    }

    // MARK: Info.plist

    @Test func infoPlistDeclaresNothingForSpotify() {
        let info = Bundle.main.infoDictionary
        let types = info?["CFBundleURLTypes"] as? [[String: Any]] ?? []
        let schemes = types.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
        #expect(schemes.contains("earmind"), "the app's own links still open it")
        #expect(!schemes.contains { $0.lowercased().contains("spotify") })
        let names = types.compactMap { $0["CFBundleURLName"] as? String }
        #expect(!names.contains { $0.lowercased().contains("spotify") })
        let asked = info?["LSApplicationQueriesSchemes"] as? [String] ?? []
        #expect(!asked.contains { $0.lowercased().contains("spotify") })
    }

    /// Without the scheme Spotify cannot hand its token back, so the link is not offered: no "Koppla Spotify" that
    /// opens Spotify and never comes back.
    @Test func theSpotifyLinkIsOnlyOfferedWhenItsSchemeIsDeclared() {
        #expect(!MusicRemote.takesSpotifyRedirect(Bundle.main.infoDictionary))
        #expect(!MusicRemote.takesSpotifyRedirect(nil))
        let earmindOnly: [String: Any] = ["CFBundleURLTypes": [["CFBundleURLSchemes": ["earmind"]]]]
        #expect(!MusicRemote.takesSpotifyRedirect(earmindOnly))
        let declared: [String: Any] = ["CFBundleURLTypes": [["CFBundleURLSchemes": ["earmind", "lumen-spotify"]]]]
        #expect(MusicRemote.takesSpotifyRedirect(declared))
    }

    // MARK: The voice says EarMind

    @Test func theThreeSpokenLinesSayEarMind() {
        let quiz = SilentQuiz.startLine
        #expect(quiz == "Tyst förhör. Nicka för ja, skaka på huvudet för nej. Säg EarMind, sluta när du vill sluta.")
        let swedish = ExamSessionController.startLine(tasks: 4, language: .swedish)
        #expect(swedish == "Provsession, 4 uppgifter. Säg EarMind, uppgift ett. Eller EarMind, starta provtid nittio minuter.")
        let english = ExamSessionController.startLine(tasks: 4, language: .english)
        #expect(english == "Exam session, 4 tasks. Say EarMind, task one.")
        let tip = CommandTips.tip(.shorter, table: CommandTable(added: [:], removed: [:]))
        #expect(tip == "Tips: säg ”EarMind, svara kortare” om svaren är för långa.")
        for line in [quiz, swedish, english, tip] { #expect(!line.contains("Lumen"), "\(line)") }
    }
}
