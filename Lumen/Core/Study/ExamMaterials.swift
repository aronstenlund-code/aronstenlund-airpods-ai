import Foundation
import Observation
import PDFKit
import UIKit

/// D84: the uploaded exam and its marking instructions. The pages are turned into JPEG images on the phone (about
/// 1 600 px, Kevin's advice), sent to `POST /exam` "parse" in batches of at most 10, and only the parsed tasks are
/// kept, on this phone. The images are not kept.
@MainActor
@Observable
final class ExamMaterials {
    private(set) var paper = ExamPaper()
    private(set) var status: String?
    private(set) var isReading = false
    private let file: LocalJSONFile

    init(directory: URL = NotesStore.defaultDirectory) {
        file = LocalJSONFile(url: directory.appendingPathComponent("exam-paper.json"))
        paper = (try? file.load(ExamPaper.self)) ?? ExamPaper()
    }

    var isReady: Bool { !paper.tasks.isEmpty }

    func clear() {
        paper = ExamPaper()
        status = nil
        save()
    }

    /// A16: a practice exam pasted as text (K15 `parse` with `text`).
    func read(text: String, name: String, with client: ExamClient, subject: String?, grade: String?) async {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        isReading = true
        defer { isReading = false }
        status = String(localized: "Läser frågorna …")
        guard let parsed = await client.parse(text: text, subject: subject, grade: grade) else {
            status = String(localized: "Kunde inte läsa texten. Försök igen med internet.")
            return
        }
        paper = ExamPaper()
        paper.name = name
        paper.merge(tasks: parsed.tasks, boundaries: parsed.boundaries)
        save()
        status = String(localized: "\(paper.tasks.count) frågor.")
    }

    /// A PDF with a text layer is read as text (K15), which is cheaper and exact; one without goes as page images.
    nonisolated static let textLayerMinimum = 200

    /// Reads the files (the exam, the instructions, or both at once) and merges what comes back.
    func read(_ urls: [URL], with client: ExamClient, subject: String?, grade: String?) async {
        isReading = true
        defer { isReading = false }
        if urls.count == 1, let url = urls.first, url.pathExtension.lowercased() == "pdf",
           let text = try? DocumentText.read(url), text.count >= Self.textLayerMinimum {
            status = String(localized: "Läser \(url.lastPathComponent) …")
            if let parsed = await client.parse(text: text, subject: subject, grade: grade) {
                if paper.name.isEmpty { paper.name = url.deletingPathExtension().lastPathComponent }
                paper.merge(tasks: parsed.tasks, boundaries: parsed.boundaries)
                save()
                status = String(localized: "\(paper.tasks.count) uppgifter") + (paper.boundaries.isEmpty ? "." : String(localized: ", betygsgränser hittade."))
                return
            }
            // the text call failed: the pages as images below
        }
        var pages: [Data] = []
        for url in urls {
            status = String(localized: "Förbereder \(url.lastPathComponent) …")
            pages += await Self.pages(from: url)
        }
        guard !pages.isEmpty else {
            status = String(localized: "Inga sidor kunde läsas ur filerna.")
            return
        }
        if paper.name.isEmpty { paper.name = urls.first?.deletingPathExtension().lastPathComponent ?? "" }
        var batch = 0
        for start in stride(from: 0, to: pages.count, by: ExamClient.pagesPerCall) {
            batch += 1
            let slice = Array(pages[start..<min(start + ExamClient.pagesPerCall, pages.count)])
            status = String(localized: "Läser sida \(start + 1)–\(start + slice.count) av \(pages.count) …")
            guard let parsed = await client.parse(pages: slice, subject: subject, grade: grade) else {
                status = String(localized: "Kunde inte läsa sidorna (\(batch). omgången). Försök igen med internet.")
                save()
                return
            }
            paper.merge(tasks: parsed.tasks, boundaries: parsed.boundaries)
        }
        save()
        status = String(localized: "\(paper.tasks.count) uppgifter") + (paper.boundaries.isEmpty ? "." : String(localized: ", betygsgränser hittade."))
    }

    private func save() {
        try? file.save(paper)
    }

    // MARK: Pages

    nonisolated static let longestSide: CGFloat = 1_600
    nonisolated static let maxPages = 40

    /// D377: the pdf has more pages than `pages(from:)` takes.
    nonisolated static func isTooLong(_ url: URL) -> Bool { (PDFDocument(url: url)?.pageCount ?? 0) > maxPages }

    /// JPEG pages from a PDF or one photo.
    nonisolated static func pages(from url: URL) async -> [Data] {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        if url.pathExtension.lowercased() == "pdf" {
            guard let document = PDFDocument(url: url) else { return [] }
            var out: [Data] = []
            for index in 0..<min(document.pageCount, maxPages) {
                // Each page's picture is let go before the next is drawn: forty at once took 280 MB (point 84, Toby).
                autoreleasepool {
                    guard let page = document.page(at: index) else { return }
                    let bounds = page.bounds(for: .mediaBox)
                    let scale = longestSide / max(bounds.width, bounds.height, 1)
                    let image = page.thumbnail(of: CGSize(width: bounds.width * scale, height: bounds.height * scale), for: .mediaBox)
                    if let data = image.jpegData(compressionQuality: 0.7) { out.append(data) }
                }
            }
            return out
        }
        guard let data = try? Data(contentsOf: url), let image = UIImage(data: data) else { return [] }
        return jpeg(image).map { [$0] } ?? []
    }

    /// At most 1 600 px on the longest side and JPEG 0.7, about 150–500 KB per page.
    /// A85 (Aron 22:13): the renderer's default scale is the screen's (3× on an iPhone), so "1 600" became 4 800 px and
    /// several MB per photo; two photos of a computer screen made a request so big that 5G dropped it. Scale 1 = pixels.
    nonisolated static let maxPageBytes = 1_200_000

    nonisolated static func jpeg(_ image: UIImage) -> Data? {
        let pixelWidth = image.size.width * image.scale
        let pixelHeight = image.size.height * image.scale
        let scale = min(1, longestSide / max(pixelWidth, pixelHeight, 1))
        let size = CGSize(width: (pixelWidth * scale).rounded(), height: (pixelHeight * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        // A screen's moiré compresses badly: step the quality down until the page is small enough.
        for quality in [0.7, 0.55, 0.4] as [CGFloat] {
            if let data = resized.jpegData(compressionQuality: quality), data.count <= maxPageBytes || quality == 0.4 {
                return data
            }
        }
        return nil
    }
}

/// D84: Kevin's `POST /functions/v1/exam`: parse (page images), hint (level 1–3), grade (points checked in code),
/// summary (code only).
@MainActor
final class ExamClient {
    static let pagesPerCall = 10

    struct Parsed: Decodable, Sendable {
        var tasks: [ExamTask]
        var boundaries: [ExamBoundary]
    }

    struct Graded: Decodable, Sendable {
        var points: ExamTask.Points
        var max: ExamTask.Points?
        var feedback: String
        /// A160 (D258): who stands behind this when the server's model could not grade. nil = the server graded.
        var by: Source? = nil

        enum Source: String, Decodable, Sendable {
            /// The phone's own model graded (Foundation Models). Nothing was sent and nothing is counted.
            case phone
            /// Nothing could grade: `feedback` is one line about why and the answer key. No points.
            case keyOnly
        }

        var isKeyOnly: Bool { by == .keyOnly }
    }

    struct Summary: Decodable, Sendable {
        var spoken: String
        var grade: String?
    }

    private let config: BackendConfig
    private let auth: SupabaseAuth
    private let http: any HTTPStreaming
    /// A160 (D258): grades on the phone when the server says its model is down. nil = the answer key is shown.
    private let grader: (any AnswerGrading)?

    init(config: BackendConfig, auth: SupabaseAuth, http: any HTTPStreaming, grader: (any AnswerGrading)? = nil) {
        self.config = config
        self.auth = auth
        self.http = http
        self.grader = grader
    }

    func parse(pages: [Data], subject: String?, grade: String?) async -> Parsed? {
        var body: [String: Any] = ["action": "parse",
                                   "pages": pages.map { ["media_type": "image/jpeg", "data": $0.base64EncodedString()] }]
        if let subject { body["subject"] = subject }
        if let grade { body["grade"] = grade }
        return await call(body, timeout: 120)
    }

    func hint(task: ExamTask, level: Int) async -> String? {
        struct Reply: Decodable { var hint: String }
        let reply: Reply? = await call(["action": "hint", "task": Self.json(task), "level": level], timeout: 20)
        return reply?.hint
    }

    /// A160 (D258): when the server answers that its model is down (503 `provider_*`), the answer is graded by the
    /// phone's own model, in the language that is spoken, and if the phone has none the answer key comes back with
    /// one line about why. Any other fault is no grade, as before.
    func grade(task: ExamTask, answer: String, practice: Bool = false,
               language: TranscriptionLanguage = .swedish) async -> Graded? {
        var body: [String: Any] = ["action": "grade", "task": Self.json(task), "answer": String(answer.prefix(2_000))]
        if practice { body["practice"] = true } // K15: the feedback also says the right answer and why
        switch await send(body, timeout: 30) {
        case .ok(let data): return try? JSONDecoder().decode(Graded.self, from: data)
        case .modelDown: return await Self.gradedOnPhone(task: task, answer: answer, language: language, grader: grader)
        case .failed: return nil
        }
    }

    /// The grade when the server's model is down. Right gives the task's points, partly half of them, wrong none; a
    /// task without points counts as one point, so the run still knows right from partly.
    static func gradedOnPhone(task: ExamTask, answer: String, language: TranscriptionLanguage,
                              grader: (any AnswerGrading)?) async -> Graded {
        if let grader, grader.isAvailable(for: language),
           let local = await grader.grade(question: task.text, key: task.answer, answer: answer, language: language) {
            let max = task.points.total > 0 ? task.points : ExamTask.Points(E: 1, C: 0, A: 0)
            let points: ExamTask.Points = switch local.verdict {
            case .right: max
            case .partly: ExamTask.Points(E: max.E / 2, C: max.C / 2, A: max.A / 2)
            case .wrong: .zero
            }
            var words = [PhoneGradeText.lead(language), PhoneGradeText.verdict(local.verdict, language), local.sentence]
            if local.verdict != .right { words.append(PhoneGradeText.key(task.answer, language)) }
            Log.answer.info("exam: task \(task.no, privacy: .public) graded on the phone (\(local.verdict.rawValue, privacy: .public)); the server's model is down")
            return Graded(points: points, max: max, feedback: words.joined(separator: " "), by: .phone)
        }
        Log.answer.info("exam: task \(task.no, privacy: .public): the server's model is down and the phone cannot grade; the answer key is shown")
        return Graded(points: .zero, max: nil,
                      feedback: PhoneGradeText.keyOnly(language) + " " + PhoneGradeText.key(task.answer, language), by: .keyOnly)
    }

    /// K15: an exam given as text (pasted, or a PDF's text layer); at most 40 000 characters.
    func parse(text: String, subject: String?, grade: String?) async -> Parsed? {
        var body: [String: Any] = ["action": "parse", "text": String(text.prefix(40_000))]
        if let subject { body["subject"] = subject }
        if let grade { body["grade"] = grade }
        return await call(body, timeout: 120)
    }

    func summary(results: [(no: String, points: ExamTask.Points)], boundaries: [ExamBoundary]) async -> Summary? {
        let list = results.map { ["no": $0.no, "points": ["E": $0.points.E, "C": $0.points.C, "A": $0.points.A]] as [String: Any] }
        let limits = boundaries.map { b -> [String: Any] in
            var item: [String: Any] = ["grade": b.grade, "total": b.total]
            if let minCa = b.minCa { item["min_ca"] = minCa }
            if let minA = b.minA { item["min_a"] = minA }
            return item
        }
        return await call(["action": "summary", "results": list, "boundaries": limits], timeout: 15)
    }

    private static func json(_ task: ExamTask) -> [String: Any] {
        ["no": task.no, "text": task.text, "answer": task.answer, "assessment": task.assessment,
         "points": ["E": task.points.E, "C": task.points.C, "A": task.points.A]]
    }

    private func call<Reply: Decodable>(_ body: [String: Any], timeout: TimeInterval) async -> Reply? {
        guard case .ok(let data) = await send(body, timeout: timeout) else { return nil }
        return try? JSONDecoder().decode(Reply.self, from: data)
    }

    private enum Sent {
        case ok(Data)
        /// O97: 503/502 with a `provider_*` code: the model behind EarMind is out of credits, busy or down.
        case modelDown
        case failed
    }

    private func send(_ body: [String: Any], timeout: TimeInterval) async -> Sent {
        do {
            let token = try await auth.accessToken()
            var request = URLRequest(url: config.examURL)
            request.httpMethod = "POST"
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue(config.publishableKey, forHTTPHeaderField: "apikey")
            request.markTestTraffic() // T24: x-earmind-test in Debug UI tests
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = timeout
            request.httpBody = try JSONSerialization.data(withJSONObject: AppLanguage.stamped(body)) // A157 (K114): lang
            let (response, data) = try await http.data(for: request)
            guard response.statusCode == 200 else {
                struct Fault: Decodable {
                    struct Inner: Decodable { var code: String? }
                    var error: Inner?
                }
                let code = (try? JSONDecoder().decode(Fault.self, from: data))?.error?.code
                Log.answer.error("exam: HTTP \(response.statusCode, privacy: .public) \(code ?? "-", privacy: .public)")
                return ServerTrouble.isProvider(code) ? .modelDown : .failed
            }
            return .ok(data)
        } catch {
            return .failed
        }
    }
}
