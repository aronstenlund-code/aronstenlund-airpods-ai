import Foundation
import Testing
@testable import Lumen

/// T64 part B (Toby (moln), Deangelo 2026-11-28 18:07, D276): listening to one's notes, from the app's own wiring
/// (`AppContainer`), on A171 (notes, parts) and A172 (presses by part, the place kept after a restart). The page is the
/// pretend one (`PretendNoteReader`, as `-NoteScanMock 1`): read → corrected (a third part added) → three parts →
/// `say` (Spela). Every `/drill` request is answered here with 503 `tts_quota` (`fallback: true`), as the server does
/// when the voice service's quota is out (K124, D267), so the phone's own voice reads (AVSpeechSynthesizer, never
/// ElevenLabs). Then fake remote commands through the app's `RemoteCommandHub` (what the AirPods and the Lock Screen
/// send): next, next, previous, pause, pause, play. Then the app "restarts": the container is dropped, a new one is
/// made on the same store and UserDefaults, and Fortsätt (`sayOn`) must begin in the part that was left.
/// `/tts`, `/answer` and `/stt-token` are closed too (D180: 0 ElevenLabs). Output: `<LUMEN_E2E_OUT>/notes.jsonl`.
/// Simulator only: never a verification on a device, and nothing here says the screen can be locked (D209).
enum NotesEnvironment {
    static var enabled: Bool { ProcessInfo.processInfo.environment["LUMEN_E2E_NOTES"] == "1" }
    static var out: URL { URL(fileURLWithPath: ProcessInfo.processInfo.environment["LUMEN_E2E_OUT"] ?? NSTemporaryDirectory()) }
}

/// `/drill` → 503 `tts_quota`; `/tts`, `/answer`, `/stt-token` → 503 closed. Everything is written down.
final class NotesStub: URLProtocol, @unchecked Sendable {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var hits: [String] = []
    static let answered = ["/functions/v1/drill", "/functions/v1/tts", "/functions/v1/answer", "/functions/v1/stt-token"]

    static func snapshot() -> [String] { lock.lock(); defer { lock.unlock() }; return hits }
    static func reset() { lock.lock(); hits = []; lock.unlock() }

    override class func canInit(with request: URLRequest) -> Bool {
        guard let url = request.url, url.scheme == "https" || url.scheme == "http" else { return false }
        return answered.contains(url.path)
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    private static func action(of request: URLRequest) -> String {
        var data = request.httpBody
        if data == nil, let stream = request.httpBodyStream {
            stream.open(); defer { stream.close() }
            var bytes = Data()
            var buffer = [UInt8](repeating: 0, count: 4096)
            while stream.hasBytesAvailable { let n = stream.read(&buffer, maxLength: buffer.count); if n <= 0 { break }; bytes.append(buffer, count: n) }
            data = bytes
        }
        guard let data, let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return "" }
        return (object["action"] as? String) ?? ""
    }

    override func startLoading() {
        guard let url = request.url else { return }
        let action = Self.action(of: request)
        Self.lock.lock()
        Self.hits.append("\(request.httpMethod ?? "GET") \(url.path)\(action.isEmpty ? "" : " \(action)")")
        Self.lock.unlock()
        let body = url.path == "/functions/v1/drill"
            ? #"{"error":{"code":"tts_quota","message":"T64: the voice service's quota is out (test)","fallback":true}}"#
            : #"{"error":{"code":"upstream_unavailable","message":"T64: closed in the test","fallback":true}}"#
        guard let response = HTTPURLResponse(url: url, statusCode: 503, httpVersion: "HTTP/1.1",
                                             headerFields: ["Content-Type": "application/json"]) else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

@MainActor
@Suite(.serialized, .enabled(if: NotesEnvironment.enabled, "set LUMEN_E2E_NOTES=1 (scripts/apptest/t64.sh)"))
struct NotesE2ETests {
    struct Outcome: Codable {
        var id: String
        var verdict = ""
        var steps: [String] = []
        var requests: [String] = []
        var notes: [String] = []
    }

    static let added = "Repetition\nAllt vatten går runt i ett kretslopp. Körning \(Int(Date().timeIntervalSince1970) % 1_000_000)."

    @Test func photoPartsPhoneVoicePressesAndResumeAfterRestart() async throws {
        var out = Outcome(id: "notes-photo-parts-phone-presses-resume")
        var wrong: [String] = []
        func check(_ ok: Bool, _ what: String) { out.steps.append("\(ok ? "OK " : "FEL") \(what)"); if !ok { wrong.append(what) } }

        // 1. The photo: the pretend page, read on the phone.
        let lines = await PretendNoteReader().lines(of: Data())
        let scanned = NoteScan.text(from: lines)
        check(NoteScan.found(scanned), "the pretend page has text")
        check(scanned.uncertain.count == 1, "one unsure line is marked (\(scanned.uncertain.count))")
        // 2. Corrected: the unsure line written over, and a part added.
        let unsure = scanned.uncertain.first.map { (scanned.text as NSString).substring(with: $0) } ?? ""
        let corrected = scanned.text.replacingOccurrences(of: unsure, with: unsure.replacingOccurrences(of: "ljus.", with: "solljus.")) + "\n\n" + Self.added
        out.notes.append("text:\n\(corrected)")
        // 3. Parts.
        let parts = NoteParts.split(corrected)
        out.notes.append("parts: \(parts.map(\.title))")
        check(parts.count == 3, "three parts (\(parts.count))")

        // 4. Spela, with the voice service out: the phone's voice reads.
        let (container, repetition) = try await start()
        let drill = try #require(await repetition.say(corrected, repeatMinutes: 10))
        let reading = await waitFor(90) { repetition.session.reader != nil && repetition.sayingPart != nil }
        let problem = repetition.audio.problem(for: drill)
        out.notes.append("after Spela: reader \(repetition.session.reader != nil), part \(describe(repetition.sayingPart)), problem '\(problem ?? "-")'")
        check(reading, "it plays (a reader and 'Stycke 1 av 3') within 90 s")
        check(problem == CloudDrillAudio.phoneLine, "the card says '\(CloudDrillAudio.phoneLine)'")
        check(repetition.sayingPart.map { $0 == (1, 3) } ?? false, "Stycke 1 av 3 at the start")
        // A172 stepped by part; Angela Schrute's change after D338 (2026-12-13, angela/spelare-karna) steps by
        // sentence in every Säg text (`stepsBySection` false). Both are checked, each by what the reader says it does.
        let byPart = repetition.session.reader?.stepsBySection == true
        out.notes.append("presses step by \(byPart ? "part (A172)" : "sentence (after D338)")")

        // 5. Fake remote commands (the AirPods' 2 and 3 presses, the Lock Screen's buttons).
        let hub = container.remote
        if byPart {
            await hub.route(.next)
            check(await waitFor(10) { repetition.sayingPart.map { $0 == (2, 3) } ?? false }, "next → Stycke 2 av 3 (\(describe(repetition.sayingPart)))")
            await hub.route(.next)
            check(await waitFor(10) { repetition.sayingPart.map { $0 == (3, 3) } ?? false }, "next → Stycke 3 av 3 (\(describe(repetition.sayingPart)))")
            await hub.route(.previous) // within the part's first 3 s: the part before
            check(await waitFor(10) { repetition.sayingPart.map { $0 == (2, 3) } ?? false }, "previous at once → Stycke 2 av 3 (\(describe(repetition.sayingPart)))")
        } else {
            let first = repetition.session.reader?.sentenceIndex ?? -1
            await hub.route(.next)
            check(await waitFor(10) { (repetition.session.reader?.sentenceIndex ?? -1) >= first + 1 }, "next → the next sentence (\(first + 1) → \(repetition.session.reader?.sentenceIndex ?? -1) + 1)")
            let after = repetition.session.reader?.sentenceIndex ?? -1
            await hub.route(.previous)
            check(await waitFor(10) { (repetition.session.reader?.sentenceIndex ?? -1) < after }, "previous → back a sentence (now \((repetition.session.reader?.sentenceIndex ?? -1) + 1))")
        }
        // Presses step by sentence (D339), so "previous" can leave the reader in part 1: go on into part 2, where the
        // rest of the test (pause, the saved place, Fortsätt after a restart) takes place.
        var steps = 0
        while (repetition.sayingPart?.0 ?? 0) < 2, steps < 12 {
            await hub.route(.next)
            try await Task.sleep(for: .seconds(1))
            steps += 1
        }
        await hub.route(.pause)
        check(await waitFor(5) { repetition.session.reader?.isPaused == true }, "pause pauses")
        await hub.route(.pause)
        try await Task.sleep(for: .milliseconds(500))
        check(repetition.session.reader?.isPaused == true, "a second pause never plays (A172)")
        await hub.route(.play)
        check(await waitFor(5) { repetition.session.reader?.isPaused == false }, "play plays")
        await hub.route(.play)
        try await Task.sleep(for: .milliseconds(500))
        check(repetition.session.reader?.isPaused == false, "a second play never pauses (A172)")
        check(repetition.sayingPart.map { $0 == (2, 3) } ?? false, "still Stycke 2 av 3 after pause/play (\(describe(repetition.sayingPart)))")

        // 6. The app is closed in part 2.
        let saved = try #require(repetition.store.drill(drill.id) ?? Optional(drill))
        repetition.end()
        let point = repetition.resumePoint(saved)
        out.notes.append("resume point before the restart: \(point.map { "section \($0.section)/\($0.sectionCount), sentence \($0.sentence)" } ?? "-")")
        check(point?.section == 1 && point?.sectionCount == 3, "the place is part 2 of 3")

        // 7. A new start: a new container on the same store and UserDefaults.
        let (_, again) = try await start()
        let fresh = again.store.drill(drill.id)
        check(fresh != nil, "the text is still saved after the restart")
        let kept = fresh.flatMap { again.resumePoint($0) }
        out.notes.append("after the restart: resume \(kept.map { "section \($0.section)/\($0.sectionCount)" } ?? "-"), last resumable \(again.lastResumable?.drill.id == drill.id)")
        check(kept?.section == 1, "Fortsätt vid stycke 2 after the restart")
        check(again.lastResumable?.drill.id == drill.id, "it is the last text to go on with")
        if let fresh {
            await again.sayOn(fresh, repeatMinutes: 10)
            let on = await waitFor(90) { again.sayingPart != nil }
            out.notes.append("Fortsätt: part \(describe(again.sayingPart)), problem '\(again.audio.problem(for: fresh) ?? "-")'")
            check(on && again.sayingPart.map { $0 == (2, 3) } ?? false, "Fortsätt plays from Stycke 2 av 3")
            again.end()
        }

        out.requests = NotesStub.snapshot()
        check(!out.requests.contains { $0.contains("/tts") || $0.contains("/answer") || $0.contains("/stt-token") },
              "no /tts, /answer or /stt-token (D180)")
        out.verdict = wrong.isEmpty ? "green" : "red: " + wrong.joined(separator: "; ")
        try write(out)
        #expect(wrong.isEmpty, "\(wrong)")
    }

    // MARK: Helpers

    private func start() async throws -> (AppContainer, RepetitionModel) {
        URLProtocol.registerClass(NotesStub.self)
        let defaults = UserDefaults.standard
        defaults.set(false, forKey: STTSettings.cloudKey) // D180: never Scribe
        defaults.set(try JSONEncoder().encode(VoiceChoice.appleDefault), forKey: VoiceSettings.voiceKey) // never /tts
        // A184 (D299/D303): the consent is required now; a saved yes keeps these runs as before (T70 tests the sheet).
        UserDefaults.standard.set("yes", forKey: "consent.ai.answer")
        let container = AppContainer()
        let repetition = try #require(container.listening.repetition)
        try await Task.sleep(for: .seconds(8)) // the anonymous sign-in, as T57/T58
        return (container, repetition)
    }

    private func describe(_ part: (part: Int, of: Int)?) -> String { part.map { "\($0.part)/\($0.of)" } ?? "-" }

    private func waitFor(_ seconds: Double, _ condition: () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while Date() < deadline {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(200))
        }
        return condition()
    }

    private func write(_ outcome: Outcome) throws {
        let url = NotesEnvironment.out.appending(path: "notes.jsonl")
        try? FileManager.default.createDirectory(at: NotesEnvironment.out, withIntermediateDirectories: true)
        var data = try JSONEncoder().encode(outcome)
        data.append(0x0A)
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile(); handle.write(data); try? handle.close()
        } else {
            try data.write(to: url)
        }
    }
}
