import Foundation
@testable import Lumen

/// A172's notes for the tests: three stycken. "Fotosyntes" (a heading and its paragraph of two sentences), a paragraph
/// without a heading, and "Kolets kretslopp" (a heading and one sentence). Every file is 4 s (the mock player).
@MainActor
enum A172Notes {
    static var drill: Drill {
        var first = DrillItem.textPart("Växter gör socker. De behöver ljus.", part: .para)
        first.sentences = ["Växter gör socker.", "De behöver ljus."]
        return Drill.text(title: "Biologi kap. 3", summary: DrillSummary(subject: "", grade: "", covers: ""), parts: [
            DrillItem.textPart("Fotosyntes", part: .heading),
            first,
            DrillItem.textPart("Cellandningen bryter ner sockret och frigör energin som cellen behöver.", part: .para),
            DrillItem.textPart("Kolets kretslopp", part: .heading),
            DrillItem.textPart("Kolet går runt.", part: .para),
        ])
    }

    static func audio(_ part: Int) -> ReadingAudio {
        ReadingAudio(url: URL(fileURLWithPath: "/tmp/n\(part).mp3"), times: part == 1 ? [0...2, 2...4] : [0...4])
    }

    static func session(_ source: A78RepetitionTests.MockSource, inputs: [any RepetitionInput] = [],
                        defaults: UserDefaults? = nil) -> RepetitionSession {
        RepetitionSession(inputs: inputs, makeSource: { source }, makeTimer: { A78RepetitionTests.MockTimer() },
                          defaults: defaults ?? UserDefaults(suiteName: "a172-\(UUID().uuidString)")!,
                          activatesAudioSession: false)
    }
}
