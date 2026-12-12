import Foundation
import Testing
@testable import Lumen

/// D326 (Oscar's M1 in the D323 review): making an exam and writing its answers are chains of model calls on the
/// server that can take longer than the app waits. A second try after the app's own time limit would pay for the
/// whole chain again, so the app says so at once. A connection that broke on the way is still tried once more.
/// Pretend servers only: no network, no model, 0 ElevenLabs characters (D180, D323).
@MainActor
@Suite struct D326ExamTimeoutTests {
    private let config = BackendConfig(projectURL: URL(string: "https://example.supabase.co")!, publishableKey: "pk")

    private func client(_ http: FakeHTTP) -> DrillClient {
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let valid = SupabaseSession(accessToken: "jwt", refreshToken: "r1", expiresAt: t0.addingTimeInterval(3600))
        let auth = SupabaseAuth(config: config, store: InMemorySessionStore(valid), http: http, now: { t0 })
        return DrillClient(config: config, auth: auth, http: http)
    }

    private func failing(_ code: URLError.Code) -> FakeHTTP.Response { .init(status: 0, body: "", error: URLError(code)) }
    private var made: FakeHTTP.Response { .init(status: 200, body: "{}") }

    private func make(_ http: FakeHTTP) async -> DrillMakingError? {
        do throws(DrillMakingError) {
            _ = try await client(http).make(DrillMaterial(text: "Fotosyntesen gör socker av ljus, vatten och koldioxid."),
                                            subject: nil, grade: nil, correction: nil, questions: 5, longWords: 90)
            return nil
        } catch {
            return error
        }
    }

    private func answers(_ http: FakeHTTP) async -> DrillMakingError? {
        do throws(DrillMakingError) {
            _ = try await client(http).answers(for: [DrillItem(question: "Vad är fotosyntes?", short: "", long: "")],
                                               summary: DrillSummary(subject: "Biologi", grade: "", covers: ""),
                                               notes: "", longWords: 90)
            return nil
        } catch {
            return error
        }
    }

    private func answerOne(_ http: FakeHTTP) async -> DrillMakingError? {
        do throws(DrillMakingError) {
            _ = try await client(http).answer("Vad är fotosyntes?", summary: DrillSummary(subject: "Biologi", grade: "", covers: ""),
                                              notes: "", longWords: 90)
            return nil
        } catch {
            return error
        }
    }

    private func read(_ http: FakeHTTP) async -> DrillMakingError? {
        do throws(DrillMakingError) {
            _ = try await client(http).readText(DrillMaterial(text: "Fotosyntesen gör socker av ljus, vatten och koldioxid."),
                                                subject: nil, grade: nil, title: nil)
            return nil
        } catch {
            return error
        }
    }

    private func body(_ request: URLRequest?) -> [String: Any] {
        guard let data = request?.httpBody else { return [:] }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
    }

    // MARK: The rule

    @Test func aTimeOutIsNotWorthOneMoreTryForMakeAndAnswers() {
        #expect(!DrillClient.isWorthOneMoreTry(.timedOut, action: "drill"))
        #expect(!DrillClient.isWorthOneMoreTry(.timedOut, action: "drill_answers"))
    }

    /// Oscar after D326: the app and the server's model call both wait 60 s for one question's answer.
    @Test func aTimeOutIsNotWorthOneMoreTryForOneQuestionEither() {
        #expect(!DrillClient.isWorthOneMoreTry(.timedOut, action: "drill_one"))
    }

    /// D328: the same rule for every call that asks the model, so the text to read aloud too.
    @Test func aTimeOutIsNotWorthOneMoreTryForATextToReadEither() {
        #expect(!DrillClient.isWorthOneMoreTry(.timedOut, action: "read"))
        #expect(DrillClient.notAskedAgainAfterTimeOut == ["drill", "drill_answers", "drill_one", "read"])
    }

    @Test func aBrokenConnectionIsWorthOneMoreTryForMakeAndAnswers() {
        for action in ["drill", "drill_answers", "drill_one", "read"] {
            #expect(DrillClient.isWorthOneMoreTry(.networkConnectionLost, action: action))
            #expect(DrillClient.isWorthOneMoreTry(.cannotConnectToHost, action: action))
            #expect(DrillClient.isWorthOneMoreTry(.secureConnectionFailed, action: action))
            #expect(!DrillClient.isWorthOneMoreTry(.cancelled, action: action))
            #expect(!DrillClient.isWorthOneMoreTry(.notConnectedToInternet, action: action))
        }
    }

    /// The two that ask no model keep A85's one more try.
    @Test func theCallsThatAskNoModelAreAsBefore() {
        for action in ["doc_text", "upload_urls"] {
            #expect(DrillClient.isWorthOneMoreTry(.timedOut, action: action))
            #expect(DrillClient.isWorthOneMoreTry(.networkConnectionLost, action: action))
        }
    }

    // MARK: With a pretend server

    @Test func anExamThatTimesOutWhileItIsMadeIsNotAskedForAgain() async {
        let http = FakeHTTP([failing(.timedOut), made])
        let error = await make(http)
        #expect(body(http.requests.first)["action"] as? String == "drill")
        #expect(http.requests.count == 1, "one call, no second try")
        #expect(http.responses.count == 1, "the exam that would have been made the second time was never asked for")
        #expect(error == .server("URLError -1001") || error == .offline)
        #expect(error?.userMessage.isEmpty == false, "a line for a person")
    }

    @Test func answersThatTimeOutAreNotAskedForAgain() async {
        let http = FakeHTTP([failing(.timedOut), made])
        let error = await answers(http)
        #expect(body(http.requests.first)["action"] as? String == "drill_answers")
        #expect(http.requests.count == 1, "one call, no second try")
        #expect(http.responses.count == 1)
        #expect(error == .server("URLError -1001") || error == .offline)
    }

    @Test func theAnswerToOneQuestionThatTimesOutIsNotAskedForAgain() async {
        let http = FakeHTTP([failing(.timedOut), made])
        let error = await answerOne(http)
        #expect(body(http.requests.first)["action"] as? String == "drill_one")
        #expect(http.requests.count == 1, "one call, no second try")
        #expect(http.responses.count == 1)
        #expect(error == .server("URLError -1001") || error == .offline)
    }

    @Test func aTextToReadThatTimesOutIsNotAskedForAgain() async {
        let http = FakeHTTP([failing(.timedOut), made])
        let error = await read(http)
        #expect(body(http.requests.first)["action"] as? String == "read")
        #expect(http.requests.count == 1, "one call, no second try")
        #expect(http.responses.count == 1)
        #expect(error == .server("URLError -1001") || error == .offline)
    }

    @Test func aConnectionThatBreaksIsStillTriedOnceMoreAndNeverAThirdTime() async {
        for call in 0..<4 {
            let http = FakeHTTP([failing(.networkConnectionLost), failing(.networkConnectionLost), made])
            let error: DrillMakingError?
            if call == 0 {
                error = await make(http)
            } else if call == 1 {
                error = await answers(http)
            } else if call == 2 {
                error = await answerOne(http)
            } else {
                error = await read(http)
            }
            guard NetworkStatus.shared.isOnline else {
                // A machine without a network says "offline" at once, which is its own line; nothing to count here.
                #expect(error == .offline && http.requests.count == 1)
                continue
            }
            #expect(error == .server("URLError -1005"))
            #expect(http.requests.count == 2, "the first call and one more try")
            #expect(http.responses.count == 1, "no third call")
        }
    }
}
