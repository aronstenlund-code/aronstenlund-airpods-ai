import Foundation
import UniformTypeIdentifiers

/// D340 (2): reads what the share sheet handed over into one share's folder. Texts and addresses as they are, PDF
/// and Word files copied, pictures shrunk to pages. Everything else is left where it was.
@MainActor
enum ShareReader {
    /// D367 (point 7): the rules are `ShareReading` in Shared/, tested in the app's tests; here only the loading.
    static func read(_ providers: [NSItemProvider], into folder: URL) async -> SharedMaterial {
        var gathered = ShareReading.Gathered()
        for provider in providers {
            switch ShareReading.step(conformsTo: { has(provider, $0) }) {
            case .page?:
                guard gathered.takesPage else { continue }
                let name = gathered.nextPageName
                if await writtenPage(of: provider, to: folder.appendingPathComponent(name)) { gathered.addPage(name) }
            case .file(let type)?:
                guard gathered.takesFile else { continue }
                if let name = await copiedFile(of: provider, as: type, into: folder, number: gathered.nextFileNumber) { gathered.addFile(name) }
            case .text?:
                if let text = await loadedString(of: provider) { gathered.addText(text) }
            case .address?:
                guard let shared = await loadedURL(of: provider) else { continue }
                switch ShareReading.step(for: shared) {
                case .link(let link):
                    gathered.addLink(link)
                case .file:
                    guard gathered.takesFile else { continue }
                    if let name = ShareInbox.copyFile(at: shared, into: folder, number: gathered.nextFileNumber) { gathered.addFile(name) }
                case .textFile:
                    if let text = try? String(contentsOf: shared, encoding: .utf8) { gathered.addText(text) }
                }
            case nil:
                continue
            }
        }
        return gathered.material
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
