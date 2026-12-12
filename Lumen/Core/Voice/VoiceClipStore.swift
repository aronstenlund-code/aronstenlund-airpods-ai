import CryptoKit
import Foundation

/// D330 (Aron's ElevenLabs credits): the sound of the app's own fixed lines ("Pausar.", a tip, a quiz's start line) and
/// of the voice sample in Inställningar, kept per text and voice. The first time a line is said its sound comes from
/// the voice service as before and is kept here as it was played; after that the same samples are played again and
/// nothing is asked of the voice service. Answers are never kept (D48).
///
/// In memory while the app runs, and as files in Caches: they can be made again at any time, iOS may remove them
/// when the phone is short of space, and they go with everything else when the account is deleted (`LocalWipe`).
@MainActor
final class VoiceClipStore {
    struct Clip: Equatable, Sendable {
        var samples: [Int16]
        var sampleRate: Double
    }

    /// The one format the voice service's sound arrives in; anything else is not kept.
    static let sampleRate = ElevenLabsTTSProvider.sampleRate
    /// Shorter than this is not a spoken line (a stream that broke off at once).
    static let shortest = Int(sampleRate * 0.1)
    /// A fixed line is a sentence or two; a text this long is not one.
    static let longest = Int(sampleRate * 20)
    /// Raised when kept sound must not be used any more (the server's voice model changed): old files are never read.
    static let version = 1

    /// Nil: only in memory.
    let folder: URL?
    /// How many clips are kept, and how many bytes of them; the ones not used for longest go first.
    let limit: Int
    let byteLimit: Int
    /// How many samples are held in memory at once (about three minutes of sound); the files are still there.
    static let memorySamples = 4_000_000
    private var memory: [String: [Int16]] = [:]
    private var memoryCount = 0

    init(folder: URL?, limit: Int = 300, byteLimit: Int = 60 * 1024 * 1024) {
        self.folder = folder
        self.limit = max(1, limit)
        self.byteLimit = max(1, byteLimit)
        if let folder { try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
    }

    static func live() -> VoiceClipStore {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
        return VoiceClipStore(folder: caches?.appending(path: "VoiceClips", directoryHint: .isDirectory))
    }

    /// The same words with the same voice in the same language have the same name; nothing of the text is in it.
    static func name(text: String, voice: VoiceChoice, language: TranscriptionLanguage) -> String {
        let key = "\(version)|\(voice.voiceID)|\(String(describing: language))|\(text.trimmingCharacters(in: .whitespacesAndNewlines))"
        return SHA256.hash(data: Data(key.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    func has(text: String, voice: VoiceChoice, language: TranscriptionLanguage) -> Bool {
        clip(text: text, voice: voice, language: language) != nil
    }

    func clip(text: String, voice: VoiceChoice, language: TranscriptionLanguage) -> Clip? {
        guard voice.kind == .elevenLabs else { return nil }
        let name = Self.name(text: text, voice: voice, language: language)
        if let samples = memory[name] { return Clip(samples: samples, sampleRate: Self.sampleRate) }
        guard let folder else { return nil }
        let file = Self.file(name, in: folder)
        guard let data = try? Data(contentsOf: file) else { return nil }
        let samples = Self.samples(data)
        guard samples.count >= Self.shortest else { return nil }
        // Used now: it is not among the first to go when the folder is full.
        try? FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: file.path)
        remember(samples, as: name)
        return Clip(samples: samples, sampleRate: Self.sampleRate)
    }

    /// Keeps a line's sound as it was played. Only whole clips in the voice service's own format.
    func keep(_ samples: [Int16], sampleRate: Double, text: String, voice: VoiceChoice, language: TranscriptionLanguage) {
        guard voice.kind == .elevenLabs, sampleRate == Self.sampleRate,
              samples.count >= Self.shortest, samples.count <= Self.longest else { return }
        let name = Self.name(text: text, voice: voice, language: language)
        remember(samples, as: name)
        guard let folder else { return }
        do {
            try Self.data(samples).write(to: Self.file(name, in: folder), options: .atomic)
            trim(folder)
        } catch {
            Log.playback.error("Voice clip not written: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// How many clips are on the disk (in memory when there is no folder).
    var count: Int {
        guard let folder else { return memory.count }
        return Self.files(in: folder).count
    }

    private func remember(_ samples: [Int16], as name: String) {
        forget(name)
        if folder != nil, memoryCount + samples.count > Self.memorySamples { // the files are still there
            memory.removeAll()
            memoryCount = 0
        }
        memory[name] = samples
        memoryCount += samples.count
    }

    private func forget(_ name: String) {
        if let old = memory.removeValue(forKey: name) { memoryCount -= old.count }
    }

    private func trim(_ folder: URL) {
        let files = Self.files(in: folder).map { url -> (url: URL, date: Date, bytes: Int) in
            let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
            return (url, values?.contentModificationDate ?? .distantPast, values?.fileSize ?? 0)
        }
        var count = files.count
        var bytes = files.reduce(0) { $0 + $1.bytes }
        guard count > limit || bytes > byteLimit else { return }
        for old in files.sorted(by: { $0.date < $1.date }) {
            guard count > limit || bytes > byteLimit, count > 1 else { break }
            try? FileManager.default.removeItem(at: old.url)
            forget(old.url.deletingPathExtension().lastPathComponent)
            count -= 1
            bytes -= old.bytes
        }
    }

    private static func file(_ name: String, in folder: URL) -> URL {
        folder.appending(path: "\(name).pcm", directoryHint: .notDirectory)
    }

    private static func files(in folder: URL) -> [URL] {
        let all = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey])) ?? []
        return all.filter { $0.pathExtension == "pcm" }
    }

    /// 16-bit samples as little-endian bytes, the order they arrive in from the voice service.
    static func data(_ samples: [Int16]) -> Data {
        var data = Data(capacity: samples.count * 2)
        for sample in samples {
            let bits = UInt16(bitPattern: sample)
            data.append(UInt8(bits & 0xff))
            data.append(UInt8(bits >> 8))
        }
        return data
    }

    static func samples(_ data: Data) -> [Int16] {
        var assembler = PCM16Assembler()
        var out: [Int16] = []
        for part in assembler.feed(data, minimumBytes: 2) { out += part }
        if let rest = assembler.flush() { out += rest }
        return out
    }
}
