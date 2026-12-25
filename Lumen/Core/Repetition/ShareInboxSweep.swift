import Foundation

/// The app's own side of the share inbox (D353). Kept out of `Shared/` on purpose: it reads the folders' dates
/// (a required-reason API, C617.1 in the app's manifest), which the share and control extensions do not.
extension ShareInbox {
    /// D353 (Oscar's finding 1): what nobody took is removed when the app looks: a share older than `keptFor` and a
    /// folder the extension never finished, older than `unfinishedKeptFor`. Returns how many folders went.
    @discardableResult
    func sweep(now: Date = Date()) -> Int {
        let files = FileManager.default
        let finished = Dictionary(committed().map { ($0.folder.standardizedFileURL.path, $0.material.date) }, uniquingKeysWith: max)
        let folders = (try? files.contentsOfDirectory(at: root, includingPropertiesForKeys: [.creationDateKey, .contentModificationDateKey])) ?? []
        var removed = 0
        for folder in folders {
            let old: Bool
            if let date = finished[folder.standardizedFileURL.path] {
                old = now.timeIntervalSince(date) >= Self.keptFor
            } else {
                let values = try? folder.resourceValues(forKeys: [.creationDateKey, .contentModificationDateKey])
                let made = values?.contentModificationDate ?? values?.creationDate ?? now
                old = now.timeIntervalSince(made) >= Self.unfinishedKeptFor
            }
            if old, (try? files.removeItem(at: folder)) != nil { removed += 1 }
        }
        return removed
    }

    /// What the app sees in the inbox, for the log (Toby's T80, 2026-12-19: the share was in the folder and the field
    /// did not take it): the folders, the finished shares, the ones whose `item.json` could not be read, and how
    /// many were too old.
    struct Look: Sendable {
        var folders = 0
        var finished = 0
        var unreadable: [String] = []
        /// D366: the folders behind `unreadable` whose `item.json` is broken for good (not JSON, or another id), so
        /// the app can remove them once it has said so. Oscar (D366): a read that failed for now (the phone locked,
        /// data protection, I/O) is in `unreadable` only; the folder stays and is read again next time.
        var unreadableFolders: [URL] = []
        var tooOld = 0
        /// Seconds from the newest finished share's date (`item.json`) to the app's clock; negative if it is ahead.
        var newestAge: TimeInterval?
    }

    func look(now: Date = Date()) -> Look {
        let files = FileManager.default
        var look = Look()
        let folders = (try? files.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        look.folders = folders.count
        for folder in folders {
            let item = folder.appendingPathComponent(Self.itemName)
            guard files.fileExists(atPath: item.path) else { continue } // the extension has not finished it
            let data: Data
            do {
                data = try Data(contentsOf: item)
            } catch {
                look.unreadable.append("not read now: " + String(describing: error).prefix(140).description) // kept
                continue
            }
            do {
                let material = try JSONDecoder().decode(SharedMaterial.self, from: data)
                guard material.id.uuidString == folder.lastPathComponent else {
                    look.unreadable.append("id \(material.id.uuidString.prefix(8)) in folder \(folder.lastPathComponent.prefix(8))")
                    look.unreadableFolders.append(folder)
                    continue
                }
                look.finished += 1
                let age = now.timeIntervalSince(material.date)
                if look.newestAge.map({ age < $0 }) ?? true { look.newestAge = age }
                if now.timeIntervalSince(material.date) >= Self.keptFor { look.tooOld += 1 }
            } catch {
                look.unreadable.append(String(describing: error).prefix(160).description)
                look.unreadableFolders.append(folder)
            }
        }
        return look
    }

    /// D366: the folders `look` could not read, removed (only those inside this inbox).
    func remove(_ folders: [URL]) {
        let inside = root.resolvingSymlinksInPath().standardizedFileURL.path + "/"
        for folder in folders where folder.resolvingSymlinksInPath().standardizedFileURL.path.hasPrefix(inside) {
            try? FileManager.default.removeItem(at: folder)
        }
    }
}
