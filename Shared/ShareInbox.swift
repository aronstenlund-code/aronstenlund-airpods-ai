import Foundation
import ImageIO
import UniformTypeIdentifiers

// D340 (2): "Spela i EarMind" in the share sheet (Anteckningar, Safari, Filer, Bilder). The share extension is its
// own process, so what was shared waits in the app group's folder until the app's Säg field takes it. It is the
// same material the field's "+" takes today (a text, a link, a file, photographed pages): no new kinds of data, and
// the folder is emptied when the field has taken it. The extension sends nothing; the field reads what it takes as
// the "+" does: text, PDF and pictures on the phone, a link or a Word document by the server (D353, Kelly §5).

/// What the share extension left for the app: the words about it (`item.json`) beside the files themselves.
struct SharedMaterial: Codable, Equatable, Sendable {
    var id = UUID()
    var date = Date()
    /// A shared text, at most `ShareInbox.keptChars`.
    var text: String?
    /// A shared page (Safari): its address. The app reads it as a pasted link is read today.
    var link: String?
    /// Names of the shared files (PDF, Word) in the item's folder.
    var files: [String] = []
    /// Names of the shared pictures in the item's folder, shrunk to pages (JPEG).
    var pages: [String] = []

    var isEmpty: Bool { text == nil && link == nil && files.isEmpty && pages.isEmpty }

    /// A text shorter than this that comes with a link is the page's heading: the page is what was shared.
    static let headingChars = 200

    /// What to keep of the shared texts and links. Several texts are joined, one per line. A text that is only an
    /// address is a link. A short text beside a link (a heading) gives way to the link; a long one is what is read.
    static func chosen(texts: [String], links: [String]) -> (text: String?, link: String?) {
        var words: [String] = []
        var addresses = links.compactMap(webAddress)
        for text in texts {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            if !trimmed.contains(where: \.isWhitespace), let address = webAddress(trimmed) {
                addresses.append(address)
            } else {
                words.append(trimmed)
            }
        }
        let joined = String(words.joined(separator: "\n").prefix(ShareInbox.keptChars))
        if let address = addresses.first, joined.count < headingChars { return (nil, address) }
        return (joined.isEmpty ? nil : joined, nil)
    }

    /// An http(s) address with a host, or nil.
    static func webAddress(_ string: String) -> String? {
        guard let url = URL(string: string), let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host(), host.contains(".") else { return nil }
        return string
    }
}

/// What the Säg field takes: the same four things its "+" gives it.
struct SharedToSay: Equatable, Sendable {
    var id: UUID
    var text: String?
    var link: String?
    /// The files, moved to the app's own temporary folder (gone at the next share, or when the system clears it).
    var files: [URL] = []
    /// The pictures as pages, to be read on the phone as photographed notes are.
    var pages: [Data] = []
}

/// The folder in the app group. One share waits at a time: a new one replaces the one before it.
struct ShareInbox: Sendable {
    static let appGroup = "group.se.earmind.app"
    static let folderName = "ShareInbox"
    static let itemName = "item.json"
    /// As the Säg field (`SaidText.maxChars`).
    static let maxChars = 40_000
    /// 1.1 nästa, point 75: a little more than the field takes is kept, so the field sees that the text was too long
    /// and says so when it cuts it. (Cut here at the field's own limit, the end was lost without a word.)
    static let keptChars = maxChars + 1_000
    static let maxFiles = 3
    static let maxPages = 10
    static let maxFileBytes = 30_000_000
    /// A share nobody opened is not put in the field days later.
    static let keptFor: TimeInterval = 24 * 3600
    /// The longest side of a shared picture as a page, as the app's own photographed pages (`ExamMaterials`).
    static let longestSide = 1_600
    /// Where the app opens: Start, where the Säg field is (the widget's link too).
    static let appLink = URL(string: "earmind://say")!
    /// D351 (3): the share sheet does not bring the app up by itself (an undocumented way; a risk in the review)
    /// until Aron has tried it on his phone. Its line "Det ligger i EarMind …" is the way. Tested (D353).
    static let opensApp = false
    /// D353 (Oscar's finding 1): a folder the extension never finished (no `item.json`; it was stopped while
    /// copying) is removed after an hour.
    static let unfinishedKeptFor: TimeInterval = 3600

    let root: URL

    /// The app group's folder; nil when the group is not there (an unsigned build without the entitlement).
    static func shared(_ files: FileManager = .default) -> ShareInbox? {
        files.containerURL(forSecurityApplicationGroupIdentifier: appGroup).map { ShareInbox(root: $0.appendingPathComponent(folderName, isDirectory: true)) }
    }

    // MARK: The extension's side

    /// A new, empty folder for one share. What waited before is removed: the newest share is the one that counts.
    func begin(_ id: UUID = UUID()) throws -> URL {
        let files = FileManager.default
        clear()
        let folder = root.appendingPathComponent(id.uuidString, isDirectory: true)
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// The share is complete: its words are written last, so the app never takes half a share. The share takes its
    /// folder's id: the app finds a share by the two being the same (Toby's T80, 2026-12-19: the extension's reader
    /// gave the material an id of its own, and the app never took a real share).
    @discardableResult
    func commit(_ material: SharedMaterial, in folder: URL) -> Bool {
        var material = material
        if let id = UUID(uuidString: folder.lastPathComponent) { material.id = id }
        guard !material.isEmpty, let data = try? JSONEncoder().encode(material) else { return false }
        return (try? data.write(to: folder.appendingPathComponent(Self.itemName), options: .atomic)) != nil
    }

    // MARK: The app's side

    /// The share that waits, if it is complete and not too old.
    func waiting(now: Date = Date()) -> SharedMaterial? {
        committed().filter { now.timeIntervalSince($0.material.date) < Self.keptFor }.max { $0.material.date < $1.material.date }?.material
    }

    /// The Säg field takes the share: the text and the link as they are, the pictures as data, the files moved to
    /// `temporary`. The inbox is empty afterwards.
    func take(into temporary: URL = FileManager.default.temporaryDirectory, now: Date = Date()) -> SharedToSay? {
        let files = FileManager.default
        guard let material = waiting(now: now) else {
            for old in committed() { try? files.removeItem(at: old.folder) } // too old to be put in the field
            return nil
        }
        let folder = root.appendingPathComponent(material.id.uuidString, isDirectory: true)
        var taken = SharedToSay(id: material.id, text: material.text, link: material.link)
        taken.pages = material.pages.prefix(Self.maxPages).compactMap { try? Data(contentsOf: folder.appendingPathComponent($0)) }
        if !material.files.isEmpty {
            let home = temporary.appendingPathComponent(Self.folderName, isDirectory: true)
            try? files.removeItem(at: home) // the files of the share before this one
            let place = home.appendingPathComponent(material.id.uuidString, isDirectory: true)
            try? files.createDirectory(at: place, withIntermediateDirectories: true)
            for name in material.files.prefix(Self.maxFiles) {
                let to = place.appendingPathComponent(name)
                if (try? files.moveItem(at: folder.appendingPathComponent(name), to: to)) != nil { taken.files.append(to) }
            }
        }
        for old in committed() { try? files.removeItem(at: old.folder) }
        return taken
    }


    /// Everything in the inbox is removed (a new share begins; the account is deleted).
    func clear() {
        let files = FileManager.default
        for item in (try? files.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? [] { try? files.removeItem(at: item) }
    }

    func committed() -> [(folder: URL, material: SharedMaterial)] {
        let files = FileManager.default
        let folders = (try? files.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        return folders.compactMap { folder in
            guard let data = try? Data(contentsOf: folder.appendingPathComponent(Self.itemName)),
                  let material = try? JSONDecoder().decode(SharedMaterial.self, from: data),
                  material.id.uuidString == folder.lastPathComponent else { return nil }
            return (folder, material)
        }
    }

    // MARK: Files and pictures into a share's folder

    /// A name that is only a name: no folders in it, and not the item's own file.
    static func safeName(_ name: String, number: Int) -> String {
        let last = (name as NSString).lastPathComponent.replacingOccurrences(of: ":", with: "-")
        return last.isEmpty || last == itemName || last.hasPrefix(".") ? "file-\(number)" : last
    }

    /// Copies a shared file into the folder, if it is not too large. Returns its name there.
    static func copyFile(at source: URL, into folder: URL, number: Int) -> String? {
        let files = FileManager.default
        guard let size = try? source.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > 0, size <= maxFileBytes else { return nil }
        var name = safeName(source.lastPathComponent, number: number)
        if files.fileExists(atPath: folder.appendingPathComponent(name).path) { name = "\(number)-\(name)" }
        return (try? files.copyItem(at: source, to: folder.appendingPathComponent(name))) != nil ? name : nil
    }

    /// A shared picture as a page: drawn upright, at most `longestSide` on its longest side, written as JPEG. The
    /// picture is never held whole in memory (a share extension has little).
    static func writePage(from source: CGImageSource, to file: URL) -> Bool {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longestSide,
        ]
        guard let page = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              let out = CGImageDestinationCreateWithURL(file as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(out, page, [kCGImageDestinationLossyCompressionQuality: 0.7] as CFDictionary)
        return CGImageDestinationFinalize(out)
    }

    static func writePage(fromFile source: URL, to file: URL) -> Bool {
        CGImageSourceCreateWithURL(source as CFURL, nil).map { writePage(from: $0, to: file) } ?? false
    }

    static func writePage(from data: Data, to file: URL) -> Bool {
        CGImageSourceCreateWithData(data as CFData, nil).map { writePage(from: $0, to: file) } ?? false
    }
}
