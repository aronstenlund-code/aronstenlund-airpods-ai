import AppIntents
import Foundation
import Testing
import UIKit
@testable import Lumen

/// 1.1 nästa, points 75, 78 and 79 (D377).
@MainActor
@Suite struct P75To79Tests {
    /// Reads every page as the same lines, and counts the pages.
    private actor CountingReader: NoteReading {
        let page: [ScannedLine]
        private(set) var count = 0
        init(_ page: [ScannedLine]) { self.page = page }
        func lines(of page: Data) async -> [ScannedLine] {
            count += 1
            return self.page
        }
    }

    /// A scanned pdf: every page is a picture of the words, with no text layer.
    private func scan(_ pages: [String]) throws -> URL {
        let size = CGSize(width: 595, height: 842)
        let bounds = CGRect(origin: .zero, size: size)
        let data = UIGraphicsPDFRenderer(bounds: bounds).pdfData { context in
            for words in pages {
                let picture = UIGraphicsImageRenderer(size: size).image { image in
                    UIColor.white.setFill()
                    image.fill(bounds)
                    (words as NSString).draw(in: bounds.insetBy(dx: 50, dy: 60),
                                             withAttributes: [.font: UIFont.systemFont(ofSize: 28), .foregroundColor: UIColor.black])
                }
                context.beginPage()
                picture.draw(in: bounds)
            }
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("skannad-\(UUID().uuidString).pdf")
        try data.write(to: url)
        return url
    }

    // MARK: 78

    @Test func aScannedPdfIsReadOnThePhone() async throws {
        let url = try scan(["Fotosyntesen", "Cellandningen"])
        defer { try? FileManager.default.removeItem(at: url) }
        guard case .pages(let pages, cut: false) = await SayFile.read(url) else { Issue.record("a scan gives its pages"); return }
        #expect(pages.count == 2 && pages.allSatisfy { UIImage(data: $0) != nil })
        let line = ScannedLine(text: "Växter gör socker av ljus.", confidence: 0.9, box: CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.03))
        let reader = CountingReader([line])
        let read = try #require(await NoteScan.read(pages, after: .none, with: reader))
        #expect(read.pages == 2 && read.text.text == "Växter gör socker av ljus.\n\nVäxter gör socker av ljus.")
        #expect(await reader.count == 2)
    }

    /// Apple's own reading of a scan's page, as in the app.
    @Test func applesReaderFindsTheWordsOfAScan() async throws {
        let url = try scan(["Fotosyntesen gör socker av ljus och vatten."])
        defer { try? FileManager.default.removeItem(at: url) }
        guard case .pages(let pages, cut: false) = await SayFile.read(url) else { Issue.record("a scan gives its pages"); return }
        let read = try #require(await NoteScan.read(pages, after: .none, with: VisionNoteReader()))
        #expect(read.pages == 1 && read.text.text.localizedCaseInsensitiveContains("socker"), "\(read.text.text)")
    }

    @Test func aScanWithoutWordsSaysSoAndOffersTheCamera() async throws {
        let read = try #require(await NoteScan.read([Data([1])], after: .none, with: CountingReader([])))
        #expect(read.pages == 0 && read.text.isEmpty)
        #expect(SayFile.noTextLine("Blad.pdf") == "Blad.pdf har ingen text som går att läsa. Fota sidorna i stället.")
        #expect(SayMaterialStep.photo.title == "Fota sidorna")
    }

    /// D377: only the first forty pages of a scan are read, and that is said.
    @Test func aScanOfMoreThanFortyPagesSaysSo() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("lang-\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: url) }
        let bounds = CGRect(x: 0, y: 0, width: 60, height: 80)
        for (count, cut) in [(40, false), (41, true)] {
            try UIGraphicsPDFRenderer(bounds: bounds).pdfData { context in for _ in 0..<count { context.beginPage() } }.write(to: url)
            guard case .pages(let pages, let isCut) = await SayFile.read(url) else { Issue.record("empty pages are a scan"); return }
            #expect(pages.count == 40 && isCut == cut)
        }
        #expect(ExamMaterials.maxPages == 40 && DrillClient.maxPages == 40) // the number in the two lines
        #expect(SayFile.pagesCutLine == "Filen har för många sidor. EarMind läser de första 40.")
        #expect(DrillMaterial(pages: Array(repeating: Data([1]), count: 41)).pagesAreCut)
        #expect(!DrillMaterial(pages: Array(repeating: Data([1]), count: 40)).pagesAreCut)
    }

    @Test func aTextFileAndAFileThatCannotBeRead() async throws {
        let home = FileManager.default.temporaryDirectory
        let text = home.appendingPathComponent("p78-\(UUID().uuidString).txt"), broken = home.appendingPathComponent("p78-\(UUID().uuidString).pdf")
        defer { for url in [text, broken] { try? FileManager.default.removeItem(at: url) } }
        try Data("Fotosyntes".utf8).write(to: text)
        try Data("inte en pdf".utf8).write(to: broken)
        #expect(await SayFile.read(text) == .text("Fotosyntes"))
        #expect(await SayFile.read(broken) == .nothing)
    }

    /// The way the scan went to the server: `readText` is `/exam read`. No view may call it, and the reading of a file
    /// has no server to call.
    @Test func noViewSendsPagesToExamRead() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let features = root.appendingPathComponent("Lumen/Features")
        let files = try #require(FileManager.default.enumerator(at: features, includingPropertiesForKeys: nil))
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        #expect(files.contains { $0.lastPathComponent == "SayViews.swift" }) // the sources were found
        for file in files {
            #expect(try !String(contentsOf: file, encoding: .utf8).contains("readText("), "\(file.lastPathComponent) calls /exam read")
        }
        let reading = try String(contentsOf: root.appendingPathComponent("Lumen/Core/Repetition/SayFile.swift"), encoding: .utf8)
        #expect(!reading.contains("maker") && !reading.contains("DrillMaterial") && !reading.contains("URLSession"))
    }

    // MARK: 75

    /// 44 801 characters. (The "1" first: character 40 001 is then a letter, not a space, which the share trims away.)
    private var tooLong: String { "1" + String(repeating: "Växterna tar upp koldioxid. ", count: 1_600) }

    @Test(arguments: [40_001, 44_000]) func aShareThatIsTooLongSaysSo(_ count: Int) throws {
        let words = String(tooLong.prefix(count))
        let kept = try #require(SharedMaterial.chosen(texts: [words], links: []).text)
        let after = SayFieldCut.after(SayShare.fieldText(SharedToSay(id: UUID(), text: kept)), cut: nil)
        #expect(after.cut?.line == SayText.cutLine)
        #expect(after.text == String(words.prefix(40_000)))
    }

    @Test func aShareThatFitsSaysNothing() throws {
        let words = String(repeating: "a", count: 40_000)
        let kept = try #require(SharedMaterial.chosen(texts: [words], links: []).text)
        #expect(SayFieldCut.after(SayShare.fieldText(SharedToSay(id: UUID(), text: kept)), cut: nil) == SayFieldCut.After(text: nil, cut: nil))
    }

    @Test func nyttProvSaysWhatIsLeftOut() {
        let long = DrillMaterial(text: String(repeating: "a", count: 40_001))
        #expect(long.textIsCut && long.sentText.count == 40_000)
        let fits = DrillMaterial(text: String(repeating: "a", count: 40_000) + "\n")
        #expect(!fits.textIsCut && fits.sentText.count == 40_000)
    }

    // MARK: 82

    /// "Data och integritet" names the companies.
    @Test func noTextSaysOnlyProvider() throws {
        let path = try #require(Bundle.main.path(forResource: "sv", ofType: "lproj"))
        let data = try Data(contentsOf: URL(fileURLWithPath: path).appendingPathComponent("Localizable.strings"))
        let table = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        #expect(table.count > 1_000)
        #expect(table.values.compactMap { $0 as? String }.filter { $0.localizedCaseInsensitiveContains("leverantör") } == [])
    }

    // MARK: 79

    @Test func theQuizIsNotOfferedInGenvagar() {
        #expect(StartQuizIntent.isDiscoverable == false)
    }
}
