import Foundation
import Testing
@testable import Lumen

/// T65 part B (Toby (moln), Deangelo 2026-11-30 22:43, D280/D281/D283): the band in "Säg i AirPods", from the app's
/// own wiring (`AppContainer`, `RepetitionModel.band`), on A174. The views (A173) are part A, through XCUITest.
/// - A band of three clips: a text, an own recording (`-FakeOwnRecorder`: two seconds of silence) and a video's
///   sound (`-FakeVideoSound`: three seconds of silence, whatever the file). It plays in order, the whole band again
///   with "I en kvart", and the AirPods' next/previous step per clip ("Klipp 2 av 3").
/// - An own recording and a video's sound never go to the server: no `/tts` and no `/drill` save or start (D281).
/// - "Om en timme" through the test mode's "om 2 minuter": the wait begins at once with silence, and the band begins
///   by itself when the time comes (the app open; the locked screen is Aron's test on the phone, D283).
/// Every request is answered here: `/drill` with 503 `tts_quota`, so a text is read by the phone's own voice (K124,
/// never ElevenLabs); `/tts`, `/answer`, `/stt-token` and `/exam` are closed (D180). Output: `<LUMEN_E2E_OUT>/band.jsonl`.
/// Simulator only, never a verification on a device.
enum BandEnvironment {
    static var enabled: Bool { ProcessInfo.processInfo.environment["LUMEN_E2E_BAND"] == "1" }
    static var out: URL { URL(fileURLWithPath: ProcessInfo.processInfo.environment["LUMEN_E2E_OUT"] ?? NSTemporaryDirectory()) }
}

/// `/drill` → 503 `tts_quota` (the phone's voice reads); `/tts`, `/answer`, `/stt-token`, `/exam` → 503. All written down.
final class BandStub: URLProtocol, @unchecked Sendable {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var hits: [String] = []
    static let answered = ["/functions/v1/drill", "/functions/v1/tts", "/functions/v1/answer", "/functions/v1/stt-token",
                           "/functions/v1/exam"]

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
        // K126 through a pretend server: "Skriv åt mig" and "Sammanfatta" get a written text, never a model's.
        if url.path == "/functions/v1/exam", action == "write" || action == "summarize" {
            let text = action == "write" ? Self.written : Self.summary
            let reply = (try? JSONSerialization.data(withJSONObject: ["text": text])) ?? Data()
            guard let ok = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                           headerFields: ["Content-Type": "application/json"]) else { return }
            client?.urlProtocol(self, didReceive: ok, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: reply)
            client?.urlProtocolDidFinishLoading(self)
            return
        }
        let body = url.path == "/functions/v1/drill"
            ? #"{"error":{"code":"tts_quota","message":"T65: the voice service's quota is out (test)","fallback":true}}"#
            : #"{"error":{"code":"upstream_unavailable","message":"T65: closed in the test","fallback":true}}"#
        guard let response = HTTPURLResponse(url: url, statusCode: 503, httpVersion: "HTTP/1.1",
                                             headerFields: ["Content-Type": "application/json"]) else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    /// What the pretend server writes ("Skriv åt mig") and summarizes ("Sammanfatta").
    static let written = "Fotosyntesen\nVäxter gör socker av koldioxid och vatten med hjälp av ljus. Syre blir kvar. (T65 låtsasserver)"
    static let summary = "Växter gör socker av ljus. (T65 låtsasserver)"
}

@MainActor
@Suite(.serialized, .enabled(if: BandEnvironment.enabled, "set LUMEN_E2E_BAND=1 (scripts/apptest/t65b.sh)"))
struct BandE2ETests {
    struct Outcome: Codable {
        var id: String
        var verdict = ""
        var steps: [String] = []
        var requests: [String] = []
        var notes: [String] = []
    }

    static let text = "Fotosyntesen gör socker av ljus. Växterna tar in koldioxid genom bladen."

    /// A text, a recording and a video's sound; played in order and again; next/previous per clip.
    @Test(.timeLimit(.minutes(5))) func aBandOfThreeClipsRepeatsAndStepsPerClip() async throws {
        var out = Outcome(id: "band-three-clips-repeat-next-previous")
        var wrong: [String] = []
        func check(_ ok: Bool, _ what: String) { out.steps.append("\(ok ? "OK " : "FEL") \(what)"); if !ok { wrong.append(what) } }

        let (container, repetition, band) = try await start()
        band.clear()
        let added = try await threeClips(band)
        check(band.clips.map(\.kind) == [.text, .recording, .video], "three clips: text, recording, video (\(band.clips.map(\.kind.rawValue)))")
        out.notes.append("clips: " + band.clips.map { "\($0.kind.rawValue) \(String(format: "%.1f", $0.seconds)) s" }.joined(separator: ", "))
        check(added, "the recording and the video were added")
        check(BandStub.snapshot().filter { $0.contains("/drill") && ($0.hasSuffix(" save") || $0.hasSuffix(" start")) }.isEmpty,
              "adding clips asks the server for nothing")

        BandStub.reset()
        let started = await band.play(repeatMinutes: 15) // "I en kvart"
        out.notes.append("Spela (I en kvart): \(started)")
        check(started == .playing, "Spela plays the band (\(started))")
        // The order, and the band again from clip 1 (I en kvart): written down as it changes.
        var order: [Int] = []
        var count = 0
        let end = Date().addingTimeInterval(90)
        while Date() < end {
            if let place = band.playing {
                count = place.of
                if order.last != place.clip { order.append(place.clip) }
                if order.count >= 4, order.prefix(3) == [1, 2, 3], order[3] == 1 { break }
            }
            try await Task.sleep(for: .milliseconds(200))
        }
        out.notes.append("clips in order: \(order), of \(count); the card: '\(problemLine(repetition) ?? "-")'")
        check(count == 3, "Klipp N av 3 (of \(count))")
        check(order.prefix(3) == [1, 2, 3], "the clips play in order 1, 2, 3 (\(order))")
        check(order.count >= 4 && order[3] == 1, "the band begins again with clip 1 (I en kvart) (\(order))")

        // The AirPods: 2 presses = next clip, 3 = previous (A172's hub, the band's clips as its stycken).
        let hub = container.remote
        let before = band.playing?.clip ?? 0
        await hub.route(.next)
        _ = await waitFor(8) { (band.playing?.clip ?? 0) == before % 3 + 1 }
        let afterNext = band.playing?.clip ?? 0
        check(afterNext == before % 3 + 1, "next → clip \(before % 3 + 1) (from \(before), now \(afterNext))")
        await hub.route(.previous) // within the clip's first seconds: the clip before
        let afterPrevious = band.playing?.clip ?? 0
        _ = await waitFor(8) { (band.playing?.clip ?? 0) == before }
        out.notes.append("next: \(before) → \(afterNext); previous: → \(band.playing?.clip ?? 0) (at once \(afterPrevious))")
        check(band.playing?.clip == before, "previous → back to clip \(before) (now \(band.playing?.clip ?? 0))")
        repetition.end()

        out.requests = BandStub.snapshot()
        check(!out.requests.contains { $0.contains("/tts") || $0.contains("/answer") || $0.contains("/stt-token") || $0.contains("/exam") },
              "no /tts, /answer, /stt-token or /exam (D180)")
        finish(&out, wrong)
        #expect(wrong.isEmpty, "\(wrong)")
    }

    /// D281: an own recording and a video's sound are played as they are; nothing goes to the server.
    @Test(.timeLimit(.minutes(5))) func aRecordingAndAVideoNeverGoToTheServer() async throws {
        var out = Outcome(id: "band-recording-video-no-server")
        var wrong: [String] = []
        func check(_ ok: Bool, _ what: String) { out.steps.append("\(ok ? "OK " : "FEL") \(what)"); if !ok { wrong.append(what) } }

        let (_, repetition, band) = try await start()
        band.clear()
        BandStub.reset()
        await band.startRecording()
        try await Task.sleep(for: .milliseconds(300))
        let recording = band.stopRecording()
        let video = await band.addVideo(from: try fakeVideo())
        check(recording != nil && video != nil, "a recording and a video's sound (problem '\(band.problem ?? "-")')")
        let started = await band.play(repeatMinutes: nil) // Nu, En gång (D281: the defaults)
        check(started == .playing, "Spela, Nu and En gång (\(started))")
        let both = await waitFor(30) { band.playing?.clip == 2 }
        check(both, "the video's sound plays after the recording (clip \(band.playing.map { "\($0.clip) of \($0.of)" } ?? "-"))")
        _ = await waitFor(15) { band.playing == nil }
        out.notes.append("after one round: playing \(band.playing.map { "\($0.clip)/\($0.of)" } ?? "none")")
        check(band.playing == nil, "En gång: the band stops after one round")
        repetition.end()

        out.requests = BandStub.snapshot()
        let sound = out.requests.filter { $0.contains("/tts") || ($0.contains("/drill") && !$0.hasSuffix(" quota") && !$0.hasSuffix(" voices")) }
        out.notes.append("requests that could make sound: \(sound)")
        check(sound.isEmpty, "no /tts and no /drill save/start for a recording or a video (D281)")
        finish(&out, wrong)
        #expect(wrong.isEmpty, "\(wrong)")
    }

    /// D281/D283 through the test mode's "om 2 minuter": the wait begins with silence and the band begins by itself.
    @Test(.timeLimit(.minutes(6))) func playLaterInTwoMinutesBeginsByItself() async throws {
        var out = Outcome(id: "band-om-2-minuter")
        var wrong: [String] = []
        func check(_ ok: Bool, _ what: String) { out.steps.append("\(ok ? "OK " : "FEL") \(what)"); if !ok { wrong.append(what) } }

        // 46759101059: with the container thrown away, the band's test mode (a weak link to listening, AppContainer) read
        // as off and testDelay was nil; the container is kept to the end now.
        let (container, repetition, band) = try await start()
        band.clear()
        await band.startRecording()
        try await Task.sleep(for: .milliseconds(300))
        band.stopRecording()
        _ = await band.addVideo(from: try fakeVideo())
        check(band.clips.count == 2, "two clips (\(band.clips.count))")
        let delay = band.testDelay
        out.notes.append("testDelay: \(delay.map { "\(Int($0)) s" } ?? "none")")
        check(delay == 120, "the test mode offers 'om 2 minuter' (\(delay.map { "\(Int($0))" } ?? "none"))")

        let asked = Date()
        // 46615524660: the test stopped at 6 min here. playLater ends by asking iOS for a reminder, and nobody answers
        // iOS's question in the test process (untested assumption), so it runs on its own and the wait is watched.
        Task { @MainActor in _ = await band.playLater(after: delay ?? 120, repeatMinutes: nil) }
        let ok = await waitFor(20) { band.later != nil }
        check(ok, "Om 2 minuter is accepted (later \(band.later == nil ? "none" : "set"), problem '\(band.problem ?? "-")')")
        let waiting = await waitFor(5) { repetition.session.isWaiting }
        out.notes.append("waiting \(repetition.session.isWaiting), seconds left \(Int(repetition.session.waitSecondsLeft)), later \(band.later.map { "\(Int($0.at.timeIntervalSince(asked))) s" } ?? "none")")
        check(waiting, "the wait begins at once (silence in the player's session)")
        check((100...121).contains(Int(repetition.session.waitSecondsLeft)), "the countdown is about 2 minutes (\(Int(repetition.session.waitSecondsLeft)) s)")
        check(band.playing == nil, "nothing plays during the wait")

        let began = await waitFor(160) { band.playing != nil }
        let after = Date().timeIntervalSince(asked)
        out.notes.append("began \(began) after \(Int(after)) s; waiting \(repetition.session.isWaiting); later \(band.later == nil ? "none" : "still")")
        check(began, "the band begins by itself when the time comes")
        check(after >= 115, "not before the time (\(Int(after)) s)")
        check(!repetition.session.isWaiting && band.later == nil, "the wait is over")
        repetition.end()
        band.clear()
        out.requests = BandStub.snapshot()
        finish(&out, wrong)
        withExtendedLifetime(container) {}
        #expect(wrong.isEmpty, "\(wrong)")
    }

    /// T69 part B (Deangelo 2026-12-02 08:55, D298; A182): the silent wait only when the start is at most an hour
    /// away. 59 minutes: the player waits (silence, the Lock Screen's countdown) and Avbryt ends it. 61 minutes and
    /// i morgon 07:00: nothing waits in the player and nothing plays; the plan is marked to start by its reminder. iOS's
    /// question about notifications is not answered in the test process (46615524660), so when the reminder could not
    /// be set the test says so and still checks that no wait began.
    @Test(.timeLimit(.minutes(4))) func aSilentWaitOnlyWithinAnHour() async throws {
        var out = Outcome(id: "band-silent-wait-at-most-an-hour")
        var wrong: [String] = []
        func check(_ ok: Bool, _ what: String) { out.steps.append("\(ok ? "OK " : "FEL") \(what)"); if !ok { wrong.append(what) } }

        let (container, repetition, band) = try await start()
        band.clear()
        await band.startRecording()
        try await Task.sleep(for: .milliseconds(300))
        band.stopRecording()
        check(band.clips.count == 1, "one clip (\(band.clips.count))")
        BandStub.reset()

        // 59 minutes: the silent wait, as before D298.
        let in59 = Date().addingTimeInterval(59 * 60)
        check(!band.startsByReminder(.at(in59)), "59 minutes away does not start by reminder (the view's rule)")
        Task { @MainActor in _ = await band.playLater(at: in59, SayHowLong(repeatMinutes: nil), clock: true) }
        let waits = await waitFor(15) { repetition.session.isWaiting }
        out.notes.append("59 min: waiting \(repetition.session.isWaiting), seconds left \(Int(repetition.session.waitSecondsLeft)), later \(band.later.map { "byReminder \($0.startsByReminder), \(Int($0.at.timeIntervalSinceNow)) s" } ?? "none"), problem '\(band.problem ?? "-")'")
        check(waits, "59 minutes: the player waits with silence")
        check(band.later?.startsByReminder == false, "59 minutes: the plan is not marked to start by reminder")
        check((3_400...3_541).contains(Int(repetition.session.waitSecondsLeft)), "59 minutes: the countdown is about 59 minutes (\(Int(repetition.session.waitSecondsLeft)) s)")
        check(band.playing == nil, "59 minutes: nothing plays during the wait")
        band.cancelLater()
        try await Task.sleep(for: .seconds(1))
        check(!repetition.session.isWaiting && band.later == nil, "59 minutes: Avbryt ends the wait and the plan")

        // 61 minutes and i morgon 07:00: no wait in the player.
        let calendar = Calendar.current
        var seven = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: Date()) ?? Date()
        if seven <= Date().addingTimeInterval(65 * 60) { seven = calendar.date(byAdding: .day, value: 1, to: seven) ?? seven }
        for (name, date) in [("61 minutes", Date().addingTimeInterval(61 * 60)), ("i morgon 07:00", seven)] {
            check(band.startsByReminder(.at(date)), "\(name): starts by reminder (the view's rule)")
            Task { @MainActor in _ = await band.playLater(at: date, SayHowLong(repeatMinutes: nil), clock: true) }
            _ = await waitFor(15) { band.later != nil || band.problem != nil }
            try await Task.sleep(for: .seconds(3))
            let set = band.later
            out.notes.append("\(name): waiting \(repetition.session.isWaiting), later \(set.map { "byReminder \($0.startsByReminder), \(Int($0.at.timeIntervalSinceNow)) s" } ?? "none"), problem '\(band.problem ?? "-")'")
            check(!repetition.session.isWaiting, "\(name): nothing waits in the player (no silence)")
            check(band.playing == nil, "\(name): nothing plays")
            if let set {
                check(set.startsByReminder, "\(name): the plan is marked to start by its reminder")
            } else if band.problem == SayBandText.needsReminders {
                out.notes.append("\(name): the reminder could not be set in the test process (notifications not allowed); nothing was set, as D301 says")
            } else {
                out.notes.append("\(name): no answer from iOS's notification question within 18 s (untested assumption: nobody answers it in the test process)")
            }
            band.cancelLater()
            try await Task.sleep(for: .seconds(1))
            check(!repetition.session.isWaiting && band.later == nil, "\(name): Avbryt leaves no plan and no wait")
        }
        repetition.end()
        band.clear()
        out.requests = BandStub.snapshot()
        check(!out.requests.contains { $0.contains("/tts") || $0.contains("/answer") || $0.contains("/stt-token") },
              "no /tts, /answer or /stt-token (D180)")
        finish(&out, wrong)
        withExtendedLifetime(container) {}
        #expect(wrong.isEmpty, "\(wrong)")
    }

    /// "Skriv åt mig" and "Sammanfatta" (A173, K126) against the pretend server; the written text then plays as the
    /// band's text clip (its sound: /drill, 503 tts_quota → the phone's own voice, K124).
    @Test(.timeLimit(.minutes(5))) func writeForMeAndSummarizeAgainstAPretendServer() async throws {
        var out = Outcome(id: "band-write-for-me-summarize")
        var wrong: [String] = []
        func check(_ ok: Bool, _ what: String) { out.steps.append("\(ok ? "OK " : "FEL") \(what)"); if !ok { wrong.append(what) } }

        let (_, repetition, band) = try await start()
        let writer = try #require(repetition.writer)
        band.clear()
        BandStub.reset()
        let written = await writer.write(about: "fotosyntesen för åk 8")
        out.notes.append("Skriv åt mig: \(written)")
        check(written == .wrote(BandStub.written), "Skriv åt mig puts the pretend server's text in the field")
        let long = String(repeating: "Växter gör socker av koldioxid och vatten med hjälp av ljus från solen. ", count: 4)
        let summary = await writer.summarize(long)
        out.notes.append("Sammanfatta: \(summary)")
        let requests = BandStub.snapshot()
        check(requests.contains("POST /functions/v1/exam write"), "write goes to /exam action write (\(requests))")
        check(requests.contains("POST /functions/v1/exam summarize"), "summarize goes to /exam action summarize")

        if case .wrote(let text) = written { band.addText(text) }
        check(band.clips.map(\.kind) == [.text], "the written text is the band's clip")
        BandStub.reset()
        let started = await band.play(repeatMinutes: nil)
        check(started == .playing, "Spela nu plays the written text (\(started), problem '\(band.problem ?? "-")')")
        let on = await waitFor(60) { band.playing != nil }
        out.notes.append("playing \(on) (\(band.playing.map { "Klipp \($0.clip) av \($0.of)" } ?? "-")), band problem '\(band.problem ?? "-")'")
        check(on, "the band plays (Klipp 1 av 1)")
        repetition.end()
        band.clear()
        out.requests = BandStub.snapshot()
        check(!out.requests.contains { $0.contains("/tts") || $0.contains("/answer") || $0.contains("/stt-token") },
              "no /tts, /answer or /stt-token (D180)")
        finish(&out, wrong)
        #expect(wrong.isEmpty, "\(wrong)")
    }

    // MARK: Helpers

    private func start() async throws -> (AppContainer, RepetitionModel, SayBandModel) {
        URLProtocol.registerClass(BandStub.self)
        let defaults = UserDefaults.standard
        defaults.set(false, forKey: STTSettings.cloudKey) // D180: never Scribe
        defaults.set(try JSONEncoder().encode(VoiceChoice.appleDefault), forKey: VoiceSettings.voiceKey) // never /tts
        defaults.set(true, forKey: PretendOwnRecorder.argument) // two seconds of silence, no microphone
        defaults.set(true, forKey: PretendVideoSound.argument) // three seconds of silence, whatever the file
        defaults.set(true, forKey: TestModeSettings.enabledKey) // the hidden "om 2 minuter"
        // A184 (D299/D303): the consent is required now; a saved yes keeps these runs as before (T70 tests the sheet).
        UserDefaults.standard.set("yes", forKey: "consent.ai.answer")
        let container = AppContainer()
        let repetition = try #require(container.listening.repetition)
        let band = try #require(repetition.band)
        try await Task.sleep(for: .seconds(8)) // the anonymous sign-in, as T57/T58/T64
        return (container, repetition, band)
    }

    /// The text, then a recording, then a video. True when the last two were added.
    private func threeClips(_ band: SayBandModel) async throws -> Bool {
        band.addText(Self.text)
        await band.startRecording()
        try await Task.sleep(for: .milliseconds(300))
        let recording = band.stopRecording()
        let video = await band.addVideo(from: try fakeVideo())
        return recording != nil && video != nil
    }

    /// Any file: the pretend extractor makes three seconds of silence of it. Kept outside the temporary folder's own
    /// copy rule by being a plain file of ours.
    private func fakeVideo() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "t65-\(UUID().uuidString).mov")
        try Data("T65 pretend video".utf8).write(to: url)
        return url
    }

    private func problemLine(_ repetition: RepetitionModel) -> String? {
        repetition.band?.problem
    }

    private func waitFor(_ seconds: Double, _ condition: () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while Date() < deadline {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(200))
        }
        return condition()
    }

    private func finish(_ out: inout Outcome, _ wrong: [String]) {
        out.verdict = wrong.isEmpty ? "green" : "red: " + wrong.joined(separator: "; ")
        let url = BandEnvironment.out.appending(path: "band.jsonl")
        try? FileManager.default.createDirectory(at: BandEnvironment.out, withIntermediateDirectories: true)
        guard var data = try? JSONEncoder().encode(out) else { return }
        data.append(0x0A)
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile(); handle.write(data); try? handle.close()
        } else {
            try? data.write(to: url)
        }
    }
}
