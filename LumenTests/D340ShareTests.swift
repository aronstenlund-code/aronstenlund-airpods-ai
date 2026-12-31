import Foundation
import Testing
import UIKit
@testable import Lumen

/// D340 (2): "Spela i EarMind" in the share sheet. What was shared waits in the app group's inbox and the Säg field
/// takes it once: a text, a link, files or pages, the same things its "+" gives it. No server and no sound here.
@MainActor
struct D340ShareTests {
    private func makeInbox(_ name: String = "d340s") throws -> ShareInbox {
        ShareInbox(root: try A79A81RepetitionTests.folder(name).appendingPathComponent("ShareInbox", isDirectory: true))
    }

    private func leave(_ material: SharedMaterial, in inbox: ShareInbox, files: [String: Data] = [:]) throws {
        let folder = try inbox.begin(material.id)
        for (name, data) in files { try data.write(to: folder.appendingPathComponent(name)) }
        #expect(inbox.commit(material, in: folder))
    }

    private func makeModel(_ inbox: ShareInbox?) throws -> RepetitionModel {
        let folder = try A79A81RepetitionTests.folder("d340sm")
        let defaults = try #require(UserDefaults(suiteName: "d340s-\(UUID())"))
        let source = A78RepetitionTests.MockSource()
        let timer = A78RepetitionTests.MockTimer()
        let session = RepetitionSession(inputs: [], makeSource: { source }, makeTimer: { timer }, defaults: defaults,
                                        activatesAudioSession: false)
        let model = RepetitionModel(store: DrillStore(url: folder.appendingPathComponent("drills.json")), session: session,
                                    maker: MockDrillMaker(), audio: DeviceVoiceDrillAudio(folder: folder, makesSound: false),
                                    sharing: A79A81RepetitionTests.MockSharing(), remote: RemoteCommandHub(), defaults: defaults)
        model.shareInbox = inbox
        return model
    }

    // MARK: What is kept of a share

    @Test func aTextIsKeptAsItIs() {
        let chosen = SharedMaterial.chosen(texts: ["  Fotosyntesen gör socker av ljus.\n"], links: [])
        #expect(chosen.text == "Fotosyntesen gör socker av ljus.")
        #expect(chosen.link == nil)
    }

    @Test func aSharedPageIsALink() {
        let chosen = SharedMaterial.chosen(texts: [], links: ["https://sv.wikipedia.org/wiki/Fotosyntes"])
        #expect(chosen.text == nil)
        #expect(chosen.link == "https://sv.wikipedia.org/wiki/Fotosyntes")
    }

    /// Safari and news apps share the heading beside the address: the page is what was meant.
    @Test func aHeadingBesideALinkGivesWayToTheLink() {
        let chosen = SharedMaterial.chosen(texts: ["Fotosyntes – Wikipedia"], links: ["https://sv.wikipedia.org/wiki/Fotosyntes"])
        #expect(chosen.text == nil)
        #expect(chosen.link == "https://sv.wikipedia.org/wiki/Fotosyntes")
    }

    /// A marked passage shared with its page's address: the passage is what is read.
    @Test func aLongTextBesideALinkIsTheText() {
        let passage = String(repeating: "Växter gör socker och syre av koldioxid, vatten och ljus. ", count: 5)
        let chosen = SharedMaterial.chosen(texts: [passage], links: ["https://example.com/a"])
        #expect(chosen.text == passage.trimmingCharacters(in: .whitespaces))
        #expect(chosen.link == nil)
    }

    @Test func aTextThatIsOnlyAnAddressIsALink() {
        let chosen = SharedMaterial.chosen(texts: ["https://example.com/sida"], links: [])
        #expect(chosen.text == nil)
        #expect(chosen.link == "https://example.com/sida")
    }

    @Test func severalTextsAreOnePerLineAndNeverLongerThanTheField() {
        let two = SharedMaterial.chosen(texts: ["Första.", "  ", "Andra."], links: [])
        #expect(two.text == "Första.\nAndra.")
        let long = SharedMaterial.chosen(texts: [String(repeating: "a", count: ShareInbox.maxChars + 500)], links: [])
        #expect(long.text?.count == ShareInbox.maxChars + 500) // point 75: the field cuts it, and says so
        #expect(ShareInbox.maxChars == SaidText.maxChars)
    }

    @Test func nothingReadableIsNothing() {
        let chosen = SharedMaterial.chosen(texts: ["  \n"], links: ["mailto:a@example.com", "file:///tmp/a.txt"])
        #expect(chosen.text == nil)
        #expect(chosen.link == nil)
        #expect(SharedMaterial().isEmpty)
    }

    // MARK: The inbox

    @Test func aShareWaitsAndIsTakenOnce() throws {
        let inbox = try makeInbox()
        #expect(inbox.waiting() == nil)
        var material = SharedMaterial()
        material.text = "Cellandningen bryter ner sockret."
        try leave(material, in: inbox)
        #expect(inbox.waiting()?.id == material.id)
        let taken = try #require(inbox.take())
        #expect(taken.text == "Cellandningen bryter ner sockret.")
        #expect(taken.id == material.id)
        #expect(inbox.waiting() == nil)
        #expect(inbox.take() == nil)
        #expect(((try? FileManager.default.contentsOfDirectory(atPath: inbox.root.path)) ?? []).isEmpty)
    }

    /// The words are written last: a share that is still being written is not taken.
    @Test func halfAShareIsNotTaken() throws {
        let inbox = try makeInbox()
        let folder = try inbox.begin()
        try Data("sida".utf8).write(to: folder.appendingPathComponent("page-1.jpg"))
        #expect(inbox.waiting() == nil)
        #expect(inbox.take() == nil)
        #expect(FileManager.default.fileExists(atPath: folder.path)) // the extension is still writing it
    }

    @Test func theNewestShareReplacesTheOneBefore() throws {
        let inbox = try makeInbox()
        var first = SharedMaterial()
        first.text = "Första texten."
        try leave(first, in: inbox)
        var second = SharedMaterial()
        second.link = "https://example.com/ny"
        try leave(second, in: inbox)
        let taken = try #require(inbox.take())
        #expect(taken.link == "https://example.com/ny")
        #expect(taken.text == nil)
        #expect(inbox.take() == nil)
    }

    @Test func aShareNobodyOpenedIsNotPutInTheFieldDaysLater() throws {
        let inbox = try makeInbox()
        var material = SharedMaterial()
        material.text = "Gammal text."
        material.date = Date(timeIntervalSince1970: 1_000_000)
        try leave(material, in: inbox)
        let soon = material.date.addingTimeInterval(ShareInbox.keptFor - 60)
        let late = material.date.addingTimeInterval(ShareInbox.keptFor + 60)
        #expect(inbox.waiting(now: soon)?.id == material.id)
        #expect(inbox.waiting(now: late) == nil)
        #expect(inbox.take(now: late) == nil)
        #expect(((try? FileManager.default.contentsOfDirectory(atPath: inbox.root.path)) ?? []).isEmpty) // and it is removed
    }

    @Test func filesAreMovedOutAndPagesComeAsData() throws {
        let inbox = try makeInbox()
        let temporary = try A79A81RepetitionTests.folder("d340st")
        var material = SharedMaterial()
        material.files = ["Kapitel 3.pdf"]
        material.pages = ["page-1.jpg", "page-2.jpg"]
        try leave(material, in: inbox, files: ["Kapitel 3.pdf": Data("pdf".utf8), "page-1.jpg": Data("ett".utf8), "page-2.jpg": Data("två".utf8)])
        let taken = try #require(inbox.take(into: temporary))
        #expect(taken.pages == [Data("ett".utf8), Data("två".utf8)])
        #expect(taken.files.map(\.lastPathComponent) == ["Kapitel 3.pdf"])
        let moved = try #require(taken.files.first)
        #expect(try Data(contentsOf: moved) == Data("pdf".utf8))
        #expect(moved.path.hasPrefix(temporary.path))
        #expect(((try? FileManager.default.contentsOfDirectory(atPath: inbox.root.path)) ?? []).isEmpty)
    }

    @Test func aFileIsCopiedUnderANameThatIsOnlyAName() throws {
        let folder = try A79A81RepetitionTests.folder("d340sf")
        let source = folder.appendingPathComponent("anteckningar.pdf")
        try Data("pdf".utf8).write(to: source)
        let share = try makeInbox("d340sg").begin()
        #expect(ShareInbox.copyFile(at: source, into: share, number: 1) == "anteckningar.pdf")
        #expect(ShareInbox.copyFile(at: source, into: share, number: 2) == "2-anteckningar.pdf") // the same name twice
        #expect(ShareInbox.copyFile(at: folder.appendingPathComponent("finns-inte.pdf"), into: share, number: 3) == nil)
        #expect(ShareInbox.safeName("../../item.json", number: 4) == "file-4")
        #expect(ShareInbox.safeName("a/b/Prov.docx", number: 5) == "Prov.docx")
        #expect(ShareInbox.safeName(".hemlig", number: 6) == "file-6")
    }

    /// A photo is shrunk to a page before it is left for the app, as the app's own photographed pages are.
    @Test func aPictureBecomesAPage() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let large = UIGraphicsImageRenderer(size: CGSize(width: 3_000, height: 2_000), format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 3_000, height: 2_000))
        }
        let file = try A79A81RepetitionTests.folder("d340sp").appendingPathComponent("page-1.jpg")
        let png = try #require(large.pngData())
        #expect(ShareInbox.writePage(from: png, to: file))
        let written = try Data(contentsOf: file)
        let page = try #require(UIImage(data: written))
        #expect(Int(max(page.size.width, page.size.height) * page.scale) == ShareInbox.longestSide)
        #expect((1_066...1_067).contains(Int(min(page.size.width, page.size.height) * page.scale)))
        #expect(ShareInbox.longestSide == Int(ExamMaterials.longestSide))
        #expect(!ShareInbox.writePage(from: Data("inte en bild".utf8), to: file))
    }

    // MARK: The model: the field is told, and takes it once

    @Test func theModelSeesAShareWhenTheAppComesBack() throws {
        let inbox = try makeInbox()
        let model = try makeModel(inbox)
        model.lookForShared()
        #expect(model.sharedWaits == nil)
        var material = SharedMaterial()
        material.text = "Mitokondrien är cellens kraftverk."
        try leave(material, in: inbox)
        model.appBecameActive()
        #expect(model.sharedWaits == material.id)
        let taken = try #require(model.takeShared())
        #expect(taken.text == "Mitokondrien är cellens kraftverk.")
        #expect(model.sharedWaits == nil)
        #expect(model.takeShared() == nil)
        model.appBecameActive()
        #expect(model.sharedWaits == nil) // put in the field once
    }

    /// The share sheet opens the app with the widget's link to Start (`earmind://say`).
    @Test func theShareSheetsLinkLooksInTheInbox() throws {
        let inbox = try makeInbox()
        let model = try makeModel(inbox)
        var material = SharedMaterial()
        material.link = "https://example.com/artikel"
        try leave(material, in: inbox)
        #expect(PracticeWidgetSnapshot.isSayLink(ShareInbox.appLink))
        #expect(model.handle(ShareInbox.appLink))
        #expect(model.sharedWaits == material.id)
        #expect(model.takeShared()?.link == "https://example.com/artikel")
    }

    /// D366 (Fable): a share that cannot be read is said once on the Säg card, not only in the log.
    @Test func aShareThatCannotBeReadIsSaidOnce() throws {
        let inbox = try makeInbox("d366s")
        let model = try makeModel(inbox)
        model.lookForShared()
        #expect(model.shareFailed == nil, "an empty inbox is not a failure")
        let folder = try inbox.begin()
        try Data("{ not json".utf8).write(to: folder.appendingPathComponent(ShareInbox.itemName))
        model.lookForShared()
        #expect(model.shareFailed == ShareFailText.line)
        #expect(!FileManager.default.fileExists(atPath: folder.path), "the broken share goes, so it is said once")
        model.dismissShareFailed()
        model.appBecameActive()
        #expect(model.shareFailed == nil, "not said again the next time the app opens")
        // A good share afterwards: taken, and nothing is said.
        var material = SharedMaterial()
        material.text = "Fotosyntesen."
        try leave(material, in: inbox)
        model.lookForShared()
        #expect(model.takeShared()?.text == "Fotosyntesen." && model.shareFailed == nil)
    }

    /// Oscar (D366): only a broken item.json goes; a file that cannot be read just now (here: a folder where the
    /// file should be, which no read can open) stays, and nothing is said.
    @Test func aShareThatCannotBeReadJustNowIsKept() throws {
        let inbox = try makeInbox("d366k")
        let model = try makeModel(inbox)
        let folder = try inbox.begin()
        try FileManager.default.createDirectory(at: folder.appendingPathComponent(ShareInbox.itemName), withIntermediateDirectories: true)
        let look = inbox.look()
        #expect(look.unreadable.count == 1 && look.unreadableFolders.isEmpty)
        model.lookForShared()
        #expect(model.shareFailed == nil)
        #expect(FileManager.default.fileExists(atPath: folder.path), "kept, read again next time")
    }

    /// D366: the field asks for the share that waited, and it is gone (removed between the look and the take).
    @Test func aShareThatWaitedButCannotBeTakenIsSaid() throws {
        let inbox = try makeInbox("d366t")
        let model = try makeModel(inbox)
        var material = SharedMaterial()
        material.text = "Cellen."
        try leave(material, in: inbox)
        model.lookForShared()
        #expect(model.sharedWaits == material.id)
        inbox.clear()
        #expect(model.takeShared() == nil)
        #expect(model.shareFailed == ShareFailText.line)
        #expect(model.takeShared() == nil && model.shareFailed == ShareFailText.line, "nothing waited the second time; the line stays until closed")
    }

    @Test func withoutAnInboxNothingWaits() throws {
        let model = try makeModel(nil)
        model.appBecameActive()
        #expect(model.sharedWaits == nil)
        #expect(model.takeShared() == nil)
        #expect(model.shareFailed == nil, "D366: no app group is a build fault, only in the log")
    }

    @Test func theInboxIsInTheAppGroupTheWidgetUses() {
        #expect(ShareInbox.appGroup == ExamWidgetSnapshot.appGroup)
    }

    @Test func theSimulatorsShareWaitsInAFolderOfItsOwn() throws {
        let root = try A79A81RepetitionTests.folder("d340sx").appendingPathComponent("Pretend", isDirectory: true)
        #expect(PretendShare.inbox(["Lumen"], root: root) == nil)
        let inbox = try #require(PretendShare.inbox(["Lumen", "-SharedText", "Delad text."], root: root))
        #expect(inbox.root == root)
        #expect(inbox.take()?.text == "Delad text.")
        let link = try #require(PretendShare.inbox(["Lumen", "-SharedLink", "https://example.com"], root: root))
        #expect(link.take()?.link == "https://example.com")
    }

    // MARK: The extension in the app

    private func extensionInfo() throws -> [String: Any] {
        let plugIns = try #require(Bundle.main.builtInPlugInsURL)
        let file = plugIns.appendingPathComponent("LumenShare.appex/Info.plist")
        let data = try Data(contentsOf: file)
        let info = try PropertyListSerialization.propertyList(from: data, format: nil)
        return try #require(info as? [String: Any])
    }

    @Test func theExtensionIsInTheAppAsAShareExtension() throws {
        let info = try extensionInfo()
        #expect(info["CFBundleIdentifier"] as? String == "se.earmind.app.share")
        let about = try #require(info["NSExtension"] as? [String: Any])
        #expect(about["NSExtensionPointIdentifier"] as? String == "com.apple.share-services")
        #expect(about["NSExtensionPrincipalClass"] as? String == "LumenShare.ShareViewController")
        #expect(info["CFBundleShortVersionString"] as? String == Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String)
        #expect(info["CFBundleVersion"] as? String == Bundle.main.infoDictionary?["CFBundleVersion"] as? String)
    }

    /// The rule that decides where "Spela i EarMind" is offered: texts, pages on the web, PDF and Word files and
    /// pictures; not films, sound or anything else. (`UTI-CONFORMS-TO` is evaluated by the share sheet only, not by
    /// NSPredicate in a test, so the rule's words are checked.)
    @Test func theShareSheetOffersItForWhatCanBeReadAloud() throws {
        let info = try extensionInfo()
        let about = try #require(info["NSExtension"] as? [String: Any])
        let attributes = try #require(about["NSExtensionAttributes"] as? [String: Any])
        let rule = try #require(attributes["NSExtensionActivationRule"] as? String)
        let offered = ["public.plain-text", "public.url", "com.adobe.pdf", "org.openxmlformats.wordprocessingml.document", "public.image"]
        for type in offered { #expect(rule.contains("UTI-CONFORMS-TO \"\(type)\"")) }
        #expect(rule.components(separatedBy: "UTI-CONFORMS-TO").count - 1 == offered.count)
        for type in ["public.movie", "public.audio", "public.data", "public.item", "public.content"] { #expect(!rule.contains("\"\(type)\"")) }
        #expect(rule.hasPrefix("SUBQUERY(extensionItems"))
    }
}
