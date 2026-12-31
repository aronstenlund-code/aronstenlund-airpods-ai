import Foundation

/// 1.1 nästa, point 78 (D377, Oscar's H1): what a file in the Säg field (shared, or through Bifoga fil) gives on the
/// phone. A pdf without a text layer is a scan: its pages are drawn as pictures and read on the phone in Kolla texten,
/// as photographed pages are. They are never sent to the server to be read, and nothing here talks to it.
/// (A Word file is not read here: iOS cannot, the server does, and the field says so.)
enum SayFile: Equatable, Sendable {
    case text(String)
    /// A scan's pages, to be read on the phone (`NoteCheck`), and whether the file had more than are read.
    case pages([Data], cut: Bool)
    /// Nothing the phone can read: the field says so and offers Fota.
    case nothing

    static func read(_ url: URL) async -> SayFile {
        if let text = try? DocumentText.read(url) { return .text(text) }
        guard url.pathExtension.lowercased() == "pdf" else { return .nothing }
        let pages = await ExamMaterials.pages(from: url)
        return pages.isEmpty ? .nothing : .pages(pages, cut: ExamMaterials.isTooLong(url))
    }

    /// 1.1 (Deangelo 2026-12-31), as point 75: said when only the first pages of a scan are read (`ExamMaterials.maxPages`).
    static var pagesCutLine: String { String(localized: "Filen har för många sidor. EarMind läser de första 40.") }

    /// The line when the phone found no text in the file.
    static func noTextLine(_ name: String) -> String { String(localized: "\(name) har ingen text som går att läsa. Fota sidorna i stället.") }
}
