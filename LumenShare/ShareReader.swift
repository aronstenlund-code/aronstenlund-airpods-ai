import Foundation
import UniformTypeIdentifiers

/// D340 (2): reads what the share sheet handed over into one share's folder. Texts and addresses as they are, PDF
/// and Word files copied, pictures shrunk to pages. Everything else is left where it was.
@MainActor
enum ShareReader {
    static let word = UTType("org.openxmlformats.wordprocessingml.document") ?? .data

    static func read(_ providers: [NSItemProvider], into folder: URL) async -> SharedMaterial {
        var texts: [String] = []
        var links: [String] = []
        var material = SharedMaterial()
        for provider in providers {
            if has(provider, .image) {
                guard material.pages.count < ShareInbox.maxPages else { continue }
                let name = "page-\(material.pages.count + 1).jpg"
                if await writtenPage(of: provider, to: folder.appendingPathComponent(name)) { material.pages.append(name) }
            } else if let type = [UTType.pdf, word].first(where: { has(provider, $0) }) {
                guard material.files.count < ShareInbox.maxFiles else { continue }
                if let name = await copiedFile(of: provider, as: type, into: folder, number: material.files.count + 1) { material.files.append(name) }
            } else if has(provider, .plainText) {
                if let text = await loadedString(of: provider) { texts.append(text) }
            } else if has(provider, .url), let shared = await loadedURL(of: provider) {
                if !shared.isFileURL {
                    links.append(shared.absoluteString)
                } else if ["pdf", "docx"].contains(shared.pathExtension.lowercased()) {
                    guard material.files.count < ShareInbox.maxFiles else { continue }
                    if let name = ShareInbox.copyFile(at: shared, into: folder, number: material.files.count + 1) { material.files.append(name) }
                } else if let text = try? String(contentsOf: shared, encoding: .utf8) {
                    texts.append(text)
                }
            }
        }
        let chosen = SharedMaterial.chosen(texts: texts, links: links)
        material.text = chosen.text
        material.link = chosen.link
        return material
    }

    private static func has(_ provider: NSItemProvider, _ type: UTType) -> Bool {
        provider.hasItemConformingToTypeIdentifier(type.identifier)
    }

    private static func loadedString(of provider: NSItemProvider) async -> String? {
        await withCheckedContinuation { continuation in
            _ = provider.loadObject(ofClass: String.self) { text, _ in continuation.resume(returning: text) }
        }
    }

    private static func loadedURL(of provider: NSItemProvider) async -> URL? {
        await withCheckedContinuation { continuation in
            _ = provider.loadObject(ofClass: URL.self) { shared, _ in continuation.resume(returning: shared) }
        }
    }

    /// The file is only there while the handler runs, so it is copied inside it.
    private static func copiedFile(of provider: NSItemProvider, as type: UTType, into folder: URL, number: Int) async -> String? {
        await withCheckedContinuation { continuation in
            _ = provider.loadFileRepresentation(for: type) { shared, _, _ in
                continuation.resume(returning: shared.flatMap { ShareInbox.copyFile(at: $0, into: folder, number: number) })
            }
        }
    }

    private static func writtenPage(of provider: NSItemProvider, to file: URL) async -> Bool {
        await withCheckedContinuation { continuation in
            _ = provider.loadFileRepresentation(for: .image) { shared, _, _ in
                continuation.resume(returning: shared.map { ShareInbox.writePage(fromFile: $0, to: file) } ?? false)
            }
        }
    }
}
