import Foundation
import Testing
@testable import Lumen

/// D323 (Aron: the API credits are to be saved): the app makes no needless paid calls. When `/answer`, `/exam` or
/// `/help` answers 503 or does not answer in time, the app does not loop: at most one more try, after a pause, and
/// then a line that says so. And the same question is not sent twice while its answer is on its way.
/// Pretend servers only: no network, no model, 0 ElevenLabs characters (D180).
@MainActor
@Suite struct D323PaidCallsTests {
    private let config = BackendConfig(projectURL: URL(string: "https://example.supabase.co")!, publishableKey: "pk")
    private let busy = #"{"error":{"code":"service_unavailable","message":"Service Unavailable","fallback":false}}"#
    private let noKey = #"{"error":{"code":"provider_unconfigured","message":"LLM key missing","fallback":true}}"#

    private func auth(_ http: FakeHTTP) -> SupabaseAuth {
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let valid = SupabaseSession(accessToken: "jwt", refreshToken: "r1", expiresAt: t0.addingTimeInterval(3600))
        return SupabaseAuth(config: config, store: InMemorySessionStore(valid), http: http, now: { t0 })
    }

    private var ok: FakeHTTP.Response { .init(status: 200, body: Fixtures.answerSSE) }
    private var timedOut: FakeHTTP.Response { .init(status: 0, body: "", error: URLError(.timedOut)) }

    // MARK: /answer, the client

    private func ask(_ http: FakeHTTP) async -> AnswerError? {
        let provider = CloudAnswerProvider(config: config, auth: auth(http), http: http)
        let activation = ActivationRequest(query: "roten ur hundra", trigger: .text, language: .swedish)
        do {
            for try await _ in provider.answer(AnswerRequest(activation: activation, context: AnswerContext())) {}
            return nil
        } catch {
            return AnswerError.from(error)
        }
    }

    @Test func a503FromAnswerIsNotAskedAgainByTheClient() async {
        for body in [busy, noKey] {
            let http = FakeHTTP([.init(status: 503, body: body), ok])
            let error = await ask(http)
            guard case .backend(let status, _)? = error else { Issue.record("expected the server's no, got \(String(describing: error))"); continue }
            #expect(status == 503)
            #expect(http.requests.count == 1, "one call, no second try")
            #expect(http.responses.count == 1, "the answer that would have come the second time was never fetched")
        }
    }

    @Test func anAnswerThatTimesOutIsNotAskedAgainByTheClient() async {
        let http = FakeHTTP([timedOut, ok])
        #expect(await ask(http) == .transport(detail: "timed out"))
        #expect(http.requests.count == 1)
        #expect(http.responses.count == 1)
    }

    // MARK: /exam, the client

    private func makeOne(_ http: FakeHTTP) async -> DrillMakingError? {
        let client = DrillClient(config: config, auth: auth(http), http: http)
        do throws(DrillMakingError) {
            _ = try await client.answer("Vad är fotosyntes?", summary: DrillSummary(subject: "Biologi", grade: "", covers: ""),
                                        notes: "", longWords: 90)
            return nil
        } catch {
            return error
        }
    }

    @Test func a503FromExamIsNotAskedAgain() async {
        let http = FakeHTTP([.init(status: 503, body: busy), .init(status: 200, body: "{}")])
        #expect(await makeOne(http) == .server("HTTP 503"))
        #expect(http.requests.count == 1)
        #expect(DrillMakingError.server("HTTP 503").userMessage == "Det gick inte att skapa frågorna. Försök igen.", "a line for a person")

        let down = FakeHTTP([.init(status: 503, body: noKey), .init(status: 200, body: "{}")])
        #expect(await makeOne(down) == .modelDown, "the key is missing: the app's own line, known as such")
        #expect(down.requests.count == 1)
    }

    /// A connection that breaks is tried once more, a second later, and never a third time. After the app's own
    /// time limit the calls that ask the model are not tried again (D326, `D326ExamTimeoutTests`).
    @Test func anExamCallWhoseConnectionBreaksIsTriedOnceMoreAfterAPauseAndThenSaysSo() async {
        let lost = FakeHTTP.Response(status: 0, body: "", error: URLError(.networkConnectionLost))
        let http = FakeHTTP([lost, lost, .init(status: 200, body: "{}")])
        let started = ContinuousClock.now
        let error = await makeOne(http)
        let waited = started.duration(to: .now)
        guard NetworkStatus.shared.isOnline else {
            // A machine without a network says "offline" at once, which is its own line; nothing to count here.
            #expect(error == .offline && http.requests.count == 1)
            return
        }
        #expect(error == .server("URLError -1005"))
        #expect(http.requests.count == 2, "the first call and one more try")
        #expect(http.responses.count == 1, "no third call")
        #expect(waited >= .milliseconds(900), "a pause before the second try")
    }

    // MARK: /help, the client

    @Test func helpIsAskedOnceWhateverTheServerSays() async {
        for first in [FakeHTTP.Response(status: 503, body: busy), timedOut] {
            let http = FakeHTTP([first, .init(status: 200, body: #"{"answer":"Tryck på Dela.","in_scope":true}"#)])
            let help = HelpClient(config: config, auth: auth(http), http: http)
            var failure: HelpError?
            do throws(HelpError) { _ = try await help.answer("Hur delar jag ett prov?", history: []) } catch { failure = error }
            #expect(failure == .failed || failure == .offline, "a line for a person, never a second call")
            #expect(http.requests.count == 1)
            #expect(http.responses.count == 1)
        }
    }

    // MARK: The listening model

    private struct Rig {
        let cloud: FakeAnswerProvider
        let model: ListeningModel
    }

    private func makeRig(_ cloud: FakeAnswerProvider) -> Rig {
        let h = ControllerHarness()
        let suite = "lumen.tests.d323.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let study = StudySessionController(settings: StudySettings(defaults: defaults), session: h.controller)
        let model = ListeningModel(controller: h.controller, consent: FakeConsentStore(granted: true), transcription: makeTestCoordinator(h.controller),
                                   activation: makeTestActivation(), answers: makeTestAnswerEngine(cloud),
                                   speaker: makeTestSpeaker(h.playback, apple: FakeTTSProvider(name: "apple")),
                                   voices: makeTestVoiceCatalog(), notes: makeTestNotes(), prep: makeTestPrep(), study: study, memory: makeTestMemory(),
                                   modeSettings: ModeSettings(defaults: defaults))
        return Rig(cloud: cloud, model: model)
    }

    /// A double press, or the same words delivered once more (AirPods that reconnect, the app coming back): while
    /// the answer is on its way the server is asked once. Before, each copy was a new call, and the first one was cut.
    @Test func theSameQuestionIsSentOnceWhileItsAnswerIsOnItsWay() async {
        let cloud = FakeAnswerProvider(name: "cloud", events: [.delta("Tio.")])
        cloud.delay = .milliseconds(500)
        let rig = makeRig(cloud)
        await rig.model.startListening()

        rig.model.submitText("vad är roten ur hundra")
        #expect(await waitUntil { cloud.requests.count == 1 })
        rig.model.submitText("Vad är roten ur hundra?") // the second press
        rig.model.activated(ActivationRequest(query: "vad är roten ur hundra", trigger: .answerLast, language: .swedish))
        try? await Task.sleep(for: .milliseconds(120))
        #expect(cloud.requests.count == 1, "one call for one question")
        #expect(cloud.cancellations == 0, "and the answer that is coming is not cut")

        rig.model.submitText("vad är huvudstaden i Peru") // another question still goes at once
        #expect(await waitUntil { cloud.requests.count == 2 })
    }

    /// The guard is only about an answer on its way: once it has come, asking the same thing again is the user's call.
    @Test func theSameQuestionCanBeAskedAgainWhenItsAnswerHasCome() async {
        let cloud = FakeAnswerProvider(name: "cloud", events: [.delta("Tio.")])
        let rig = makeRig(cloud)
        await rig.model.startListening()
        rig.model.submitText("vad är roten ur hundra")
        #expect(await waitUntil { cloud.requests.count == 1 && rig.model.answers.status == .idle })
        rig.model.submitText("vad är roten ur hundra")
        #expect(await waitUntil { cloud.requests.count == 2 })
    }

    /// 503 (as now, while the key is missing) or no answer in time: one call, the card that says so, and nothing more
    /// goes out by itself.
    @Test func aQuestionTheServerCannotAnswerIsNotSentAgainByItself() async {
        let failures: [AnswerError] = [
            .backend(status: 503, failure: AnswerFailure(code: "provider_unconfigured", message: "LLM key missing", fallback: true)),
            .backend(status: 503, failure: AnswerFailure(code: "service_unavailable", message: "Service Unavailable", fallback: false)),
            .transport(detail: "timed out"),
        ]
        for failure in failures {
            let cloud = FakeAnswerProvider(name: "cloud", error: failure)
            let rig = makeRig(cloud)
            await rig.model.startListening()
            rig.model.submitText("vad är roten ur hundra")
            #expect(await waitUntil { rig.model.problem == .overloaded }, "the card says the app cannot answer (\(failure))")
            try? await Task.sleep(for: .milliseconds(400))
            #expect(cloud.requests.count == 1, "no loop (\(failure))")
        }
    }

    /// The answer begun ahead of the pause: when it does not come in time, the finished turn is asked once at the
    /// pause, and that is all. Two calls at most for one question, never a third.
    @Test func aTurnAnsweredAheadIsAskedAtMostOnceMore() async {
        let cloud = FakeAnswerProvider(name: "cloud", error: .transport(detail: "timed out"))
        let rig = makeRig(cloud)
        await rig.model.startListening()
        rig.model.receiveSentenceHeard("vad är roten ur hundra", at: Date())
        #expect(await waitUntil { cloud.requests.count == 1 })
        try? await Task.sleep(for: .milliseconds(120))
        rig.model.receiveFinalTranscript("vad är roten ur hundra", at: Date()) // the pause is over
        #expect(await waitUntil { cloud.requests.count == 2 })
        #expect(await waitUntil { rig.model.problem == .overloaded }, "then the card says so")
        try? await Task.sleep(for: .milliseconds(400))
        #expect(cloud.requests.count == 2, "nothing more goes out by itself")
    }
}
