import Foundation
import Testing
import UniformTypeIdentifiers
@testable import Lumen

/// D367 (point 7): the share sheet's rules (`Shared/ShareReading.swift`), which `LumenShare/ShareReader.swift`
/// follows. No item providers, no files: what one shared item becomes, and what the share is in the end.
struct D367ShareReadingTests {
    /// An item that offers these types, as `hasItemConformingToTypeIdentifier` answers for it.
    private func step(_ offered: UTType...) -> ShareReading.Step? {
        ShareReading.step(conformsTo: { wanted in offered.contains { $0.conforms(to: wanted) } })
    }

    @Test func aTextIsATextAndStaysAsItIs() {
        #expect(step(.plainText) == .text)
        #expect(step(.utf8PlainText) == .text, "a kind of text is a text")
        var gathered = ShareReading.Gathered()
        gathered.addText("Fotosyntes: koldioxid + vatten + ljus blir socker och syre.")
        let material = gathered.material
        #expect(material.text == "Fotosyntes: koldioxid + vatten + ljus blir socker och syre." && material.link == nil)
        #expect(!material.isEmpty)
    }

    @Test func aWebPageIsALink() throws {
        #expect(step(.url) == .address)
        let page = try #require(URL(string: "https://sv.wikipedia.org/wiki/Fotosyntes"))
        #expect(ShareReading.step(for: page) == .link("https://sv.wikipedia.org/wiki/Fotosyntes"))
        var gathered = ShareReading.Gathered()
        gathered.addLink("https://sv.wikipedia.org/wiki/Fotosyntes")
        gathered.addText("Fotosyntes – Wikipedia") // Safari's heading beside the address
        let material = gathered.material
        #expect(material.link == "https://sv.wikipedia.org/wiki/Fotosyntes" && material.text == nil, "the heading gives way to the link")
    }

    /// The extension never reads a pdf: it is copied, and the app reads it as Lägg till fil does (and says so when
    /// it holds no text). A pdf without text is therefore handed over like any other pdf.
    @Test func aPdfWithoutTextIsCopiedAsAFile() {
        #expect(step(.pdf) == .file(.pdf))
        #expect(step(.pdf, .plainText) == .file(.pdf), "a file goes before its text")
        #expect(step(ShareReading.word) == .file(ShareReading.word))
        #expect(ShareReading.step(for: URL(fileURLWithPath: "/tmp/Prov.PDF")) == .file)
        #expect(ShareReading.step(for: URL(fileURLWithPath: "/tmp/Prov.docx")) == .file)
        #expect(ShareReading.step(for: URL(fileURLWithPath: "/tmp/anteckning.txt")) == .textFile)
        var gathered = ShareReading.Gathered()
        #expect(gathered.nextFileNumber == 1)
        gathered.addFile("1-Prov.pdf")
        let material = gathered.material
        #expect(material.files == ["1-Prov.pdf"] && material.text == nil && material.link == nil)
        #expect(!material.isEmpty, "a pdf is something to hand over, text or not")
    }

    @Test func aTooLongTextIsCutAtTheFieldsLimit() {
        var gathered = ShareReading.Gathered()
        gathered.addText(String(repeating: "a", count: ShareInbox.maxChars + 500))
        #expect(gathered.material.text?.count == ShareInbox.maxChars + 500) // point 75: the field cuts it, and says so
    }

    @Test func picturesAndFilesStopAtTheInboxsLimits() {
        #expect(step(.jpeg) == .page && step(.png, .plainText) == .page, "a picture is a page")
        var gathered = ShareReading.Gathered()
        for _ in 0..<(ShareInbox.maxPages + 2) where gathered.takesPage { gathered.addPage(gathered.nextPageName) }
        #expect(gathered.material.pages.count == ShareInbox.maxPages && gathered.material.pages.first == "page-1.jpg")
        gathered.addPage("page-99.jpg")
        #expect(gathered.material.pages.count == ShareInbox.maxPages, "no more than the limit")
        for n in 0..<(ShareInbox.maxFiles + 1) { gathered.addFile("\(n).pdf") }
        #expect(gathered.material.files.count == ShareInbox.maxFiles && !gathered.takesFile)
    }

    @Test func somethingElseIsLeftWhereItWas() {
        #expect(step(.audio) == nil && step(.movie) == nil)
        #expect(ShareReading.Gathered().material.isEmpty)
    }
}

/// D367 (point 8): two capsules under Senaste that read the same. It happens for real: the title is the first sentence,
/// so two texts that begin the same way get the same title.
@MainActor
struct D367SenasteTitlesTests {
    @Test func twoTextsWithTheSameFirstLineAreToldApart() {
        let newer = "Fotosyntesen. Växter gör socker av ljus."
        let older = "Fotosyntesen. Syre blir över."
        #expect(SayText.title(newer) == SayText.title(older), "the case is real, not only the picture's")
        let titles = SaidText.numberedTitles([(title: SayText.title(newer), mark: nil), (title: SayText.title(older), mark: nil)])
        #expect(titles == ["Fotosyntesen", "Fotosyntesen 2"], "the newer keeps the name, the older is numbered")
    }

    @Test func aSoundMarkAlreadyTellsThemApart() {
        #expect(SaidText.numberedTitles([(title: "Fotosyntesen", mark: "Astrid"), (title: "Fotosyntesen", mark: nil)])
                == ["Fotosyntesen", "Fotosyntesen"])
        #expect(SaidText.numberedTitles([(title: "A", mark: nil), (title: "B", mark: nil), (title: "A", mark: nil), (title: "A", mark: nil)])
                == ["A", "B", "A 2", "A 3"])
    }
}
