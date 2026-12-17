import Foundation

#if LUMEN_TESTMODE
/// D340 (2): a share that waits without a share sheet, for the Simulator's tests and the pictures
/// (`-SharedText "…"`, `-SharedLink <address>`). Its inbox is a folder of its own, never the app group's.
enum PretendShare {
    static func inbox(_ arguments: [String] = ProcessInfo.processInfo.arguments,
                      root: URL = FileManager.default.temporaryDirectory.appendingPathComponent("PretendShareInbox", isDirectory: true)) -> ShareInbox? {
        func value(_ name: String) -> String? {
            guard let at = arguments.firstIndex(of: name), arguments.indices.contains(at + 1) else { return nil }
            return arguments[at + 1]
        }
        var material = SharedMaterial()
        material.text = value("-SharedText")
        material.link = value("-SharedLink")
        guard !material.isEmpty else { return nil }
        let inbox = ShareInbox(root: root)
        guard let folder = try? inbox.begin(material.id), inbox.commit(material, in: folder) else { return nil }
        return inbox
    }
}
#endif
