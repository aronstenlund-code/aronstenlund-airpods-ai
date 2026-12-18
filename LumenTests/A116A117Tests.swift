import Foundation
import Testing
@testable import Lumen

/// A116 (D204): a pasted link becomes an address the server takes. A117 (D205): the month's questions and the price
/// table come from the server (Kevin's K82), and the sheet's rows are made from them. No network, 0 ElevenLabs (D180).
@MainActor
@Suite struct A116A117Tests {
    // MARK: A116

    @Test func aPastedLinkBecomesAnAddressTheServerTakes() {
        #expect(FetchedPage.address("https://sv.wikipedia.org/wiki/Fotosyntes") == "https://sv.wikipedia.org/wiki/Fotosyntes")
        #expect(FetchedPage.address("  sv.wikipedia.org/wiki/Fotosyntes \n") == "https://sv.wikipedia.org/wiki/Fotosyntes")
        #expect(FetchedPage.address("HTTP://example.com") == "HTTP://example.com")
        #expect(FetchedPage.address("") == nil)
        #expect(FetchedPage.address("inte en länk") == nil)
        #expect(FetchedPage.address("fotosyntes") == nil)
    }

    @Test func kevinsAnswerIsDecoded() throws {
        let json = #"{"url": "https://example.com/a", "title": "Fotosyntes", "text": "Växter gör socker.", "chars": 18, "truncated": true}"#
        let page = try JSONDecoder().decode(FetchedPage.self, from: Data(json.utf8))
        #expect(page.title == "Fotosyntes")
        #expect(page.text == "Växter gör socker.")
        #expect(page.truncated == true)
        let short = try JSONDecoder().decode(FetchedPage.self, from: Data(#"{"text": "Hej."}"#.utf8))
        #expect(short.title == nil)
    }

    @Test func theServersWordsAreSaidWhenItRefusesAPage() {
        let body = #"{"error": {"code": "url_not_text", "message": "Länken går till en fil, inte en sida. Lägg till filen i stället."}}"#
        #expect(DrillClient.refusal(status: 415, data: Data(body.utf8)) == .refused("Länken går till en fil, inte en sida. Lägg till filen i stället."))
        #expect(DrillClient.refusal(status: 500, data: Data()) == .server("HTTP 500"))
    }

    // MARK: A117

    static let quotaJSON = """
    {"used": 88, "limit": 400, "left": 312, "suggest": 20, "per": "month", "resets": "2026-12-01",
     "prices": {"classes": [{"class": "normal", "max_chars": 800, "questions": 1, "tokens": 40},
                            {"class": "longer", "min_chars": 801, "max_chars": 1600, "questions": 1, "tokens": 60},
                            {"class": "too_long", "min_chars": 1601, "max_chars": 4000, "questions": 1, "tokens": 80}],
                "read": {"chars_per_question": 800},
                "free": ["shared", "published", "imported", "existing_audio"]}}
    """

    @Test func theQuotaWithItsPricesIsDecodedFromKevinsJSON() throws {
        let quota = try JSONDecoder().decode(DrillQuota.self, from: Data(Self.quotaJSON.utf8))
        #expect(quota.left == 312)
        #expect(quota.prices?.classes.map(\.name) == ["normal", "longer", "too_long"])
        #expect(quota.prices?.read?.chars_per_question == 800)
        // D351: the server no longer counts in questions; such a quota is not shown on Start or in the sheet.
        #expect(!CreditsText.shows(quota))
    }

    @Test func anOlderServerWithoutPricesStillGivesTheNumber() throws {
        let quota = try JSONDecoder().decode(DrillQuota.self, from: Data(#"{"used": 14, "limit": 15}"#.utf8))
        #expect(quota.prices == nil)
        #expect(!CreditsText.shows(quota))
    }

    /// D351: credits and the account without a limit are what the capsule shows.
    @Test func theCapsuleShowsCreditsOnly() {
        var credits = DrillQuota(used: 264, limit: 1500, per: "month", resets: "2026-12-01")
        credits.unit = "chars"
        credits.remaining = 1236
        #expect(CreditsText.shows(credits) && CreditsText.capsule(credits) == CreditText.capsule(credits.left))
        var owner = DrillQuota(used: 0, limit: 0)
        owner.unlimited = true
        #expect(CreditsText.shows(owner) && CreditsText.capsule(owner) == "Obegränsat")
    }
}
