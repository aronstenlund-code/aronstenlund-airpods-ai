import Foundation
import UniformTypeIdentifiers

/// D367 (point 7): the share sheet's rules, without `NSItemProvider`, so the app's tests can read them (the test target
/// does not build the extension). `LumenShare/ShareReader.swift` loads what each item holds and follows these steps;
/// nothing here reads a file or waits. The behaviour is the one D340 (2) had in the extension.
enum ShareReading {
    static let word = UTType("org.openxmlformats.wordprocessingml.document") ?? .data

    /// What is done with one shared item, by the first type it has, in this order: a picture is a page, a pdf or Word
    /// file is copied, a text is a text, an address is looked at by `step(for:)`. Anything else is left where it was.
    enum Step: Equatable {
        case page
        case file(UTType)
        case text
        case address
    }

    static func step(conformsTo has: (UTType) -> Bool) -> Step? {
        if has(.image) { return .page }
        if let type = [UTType.pdf, word].first(where: has) { return .file(type) }
        if has(.plainText) { return .text }
        if has(.url) { return .address }
        return nil
    }

    /// An address: a web page is a link; a pdf or Word file on the phone is copied; another file on the phone is read
    /// as text.
    enum AddressStep: Equatable {
        case link(String)
        case file
        case textFile
    }

    static func step(for address: URL) -> AddressStep {
        guard address.isFileURL else { return .link(address.absoluteString) }
        return ["pdf", "docx"].contains(address.pathExtension.lowercased()) ? .file : .textFile
    }

    /// What is gathered while the items are read: the pages and files up to the inbox's limits, the texts and links
    /// as they came. `material` gives the share as it is written to the inbox (`SharedMaterial.chosen`).
    struct Gathered {
        private(set) var texts: [String] = []
        private(set) var links: [String] = []
        private(set) var pages: [String] = []
        private(set) var files: [String] = []

        init() {}

        var takesPage: Bool { pages.count < ShareInbox.maxPages }
        var takesFile: Bool { files.count < ShareInbox.maxFiles }
        /// The name the next page is written under ("page-1.jpg").
        var nextPageName: String { "page-\(pages.count + 1).jpg" }
        /// The number the next copied file is given (`ShareInbox.copyFile`).
        var nextFileNumber: Int { files.count + 1 }

        mutating func addPage(_ name: String) { if takesPage { pages.append(name) } }
        mutating func addFile(_ name: String) { if takesFile { files.append(name) } }
        mutating func addText(_ text: String) { texts.append(text) }
        mutating func addLink(_ link: String) { links.append(link) }

        var material: SharedMaterial {
            var material = SharedMaterial()
            material.pages = pages
            material.files = files
            let chosen = SharedMaterial.chosen(texts: texts, links: links)
            material.text = chosen.text
            material.link = chosen.link
            return material
        }
    }
}
