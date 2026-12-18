import Foundation
import Testing
@testable import Lumen

/// D341 (Kevin's K142): the app asks the server to make the first sentences of a long first paragraph a short file
/// of their own (`split_first`). The rest comes back as a part of its own with `continues: true`: it is the same
/// paragraph (one line of the text, one stycke) and is read right after the part before it. No server here.
@MainActor
struct D341SplitFirstTests {
    static let first = "Fotosyntesen är växternas sätt att göra socker. Den sker i bladen."
    static let rest = "Växterna tar upp koldioxid genom små hål. Vatten kommer från rötterna. Ljuset ger energin."
    static let second = "Cellandningen bryter ner sockret."

    /// The answer Kevin described: the paragraph is two items in a row, the positions counted again.
    static let splitView = #"""
    {"drill":{"id":"text-9","title":"Fotosyntes","kind":"text","said":true},
     "items":[
      {"id":"p0","position":0,"part":"para","text":"Fotosyntesen är växternas sätt att göra socker. Den sker i bladen.",
       "sentences":["Fotosyntesen är växternas sätt att göra socker.","Den sker i bladen."],
       "audio":{"text":{"status":"done","url":"https://x.supabase.co/storage/v1/object/sign/drill_audio/ab/a.mp3?token=t",
                        "duration_ms":3000,"sentences":[[0,1800],[1900,3000]]}}},
      {"id":"p0b","position":1,"part":"para","continues":true,
       "text":"Växterna tar upp koldioxid genom små hål. Vatten kommer från rötterna. Ljuset ger energin.",
       "sentences":["Växterna tar upp koldioxid genom små hål.","Vatten kommer från rötterna.","Ljuset ger energin."],
       "audio":{"text":{"status":"pending"}}},
      {"id":"p1","position":2,"part":"para","text":"Cellandningen bryter ner sockret.",
       "sentences":["Cellandningen bryter ner sockret."],"audio":{"text":{"status":"pending"}}}],
     "audio":{"done":1,"total":3,"failed":0}}
    """#

    static func view() throws -> DrillCloudView {
        try JSONDecoder().decode(DrillCloudView.self, from: Data(splitView.utf8))
    }

    static func local() -> Drill {
        var drill = Drill.text(title: "Fotosyntes", summary: DrillSummary(subject: "", grade: "", covers: ""),
                               parts: [DrillItem.textPart(first + " " + rest, part: .para), DrillItem.textPart(second, part: .para)])
        drill.said = true
        return drill
    }

    // MARK: Asking and sending back

    @Test func aTextAsksForTheSplitAndAQuizDoesNot() {
        let body = DrillCloudClient.saveBody(Self.local())
        #expect(DrillSplit.asks)
        #expect(body["split_first"] as? Bool == true)
        let starting = DrillCloudClient.saveStartingBody(Self.local())
        #expect(starting["split_first"] as? Bool == true)
        let quiz = DrillCloudClient.saveBody(A79A81RepetitionTests.bio(2))
        #expect(quiz["split_first"] == nil)
    }

    @Test func theTwoPartsAreSentBackAsTheyCame() throws {
        let drill = Drill.from(try Self.view(), merging: Self.local())
        let body = DrillCloudClient.saveBody(drill)
        let rows = try #require(body["items"] as? [[String: Any]])
        #expect(rows.count == 3)
        #expect(rows.map { $0["id"] as? String } == ["p0", "p0b", "p1"])
        #expect(rows.map { $0["continues"] as? Bool } == [nil, true, nil])
    }

    // MARK: Reading the answer

    @Test func theRestIsTheSameLine() throws {
        let local = Self.local()
        let drill = Drill.from(try Self.view(), merging: local)
        #expect(drill.items.map(\.continues) == [nil, true, nil])
        #expect(drill.audioFileCount == 3) // one file per part
        #expect(drill.textLines == [Self.first + " " + Self.rest, Self.second])
        #expect(drill.saidText == local.saidText) // the text in the field is the text as written
        #expect(drill.readingTexts.count == 6)
        #expect(drill.readingParts.map(\.continues) == [false, true, false])
    }

    @Test func linesAndPartsAreCountedBothWays() throws {
        let drill = Drill.from(try Self.view(), merging: Self.local())
        #expect(drill.line(ofPart: 0) == 0)
        #expect(drill.line(ofPart: 1) == 0)
        #expect(drill.line(ofPart: 2) == 1)
        #expect(drill.firstPart(ofLine: 0) == 0)
        #expect(drill.firstPart(ofLine: 1) == 2)
        #expect(RepetitionModel.firstSentence(ofLine: 1, in: drill) == 5)
        let plain = Self.local()
        #expect(plain.line(ofPart: 1) == 1 && plain.firstPart(ofLine: 1) == 1) // without a split, a part is a line
    }

    /// The local part keeps its id; the paragraph after the split keeps its sound, found by its server id.
    @Test func thePartsAfterTheSplitKeepTheirSound() throws {
        var known = Drill.from(try Self.view(), merging: Self.local())
        known.items[2].longAudio = "h2.mp3"
        let thirdID = known.items[2].id
        let again = Drill.from(try Self.view(), merging: known)
        #expect(again.items[2].id == thirdID)
        #expect(again.items[2].longAudio == "h2.mp3")
        // The first save: the phone's lines, by line, not by place (the rest has no part of its own on the phone).
        let local = Self.local()
        let first = Drill.from(try Self.view(), merging: local)
        #expect(first.items[0].id == local.items[0].id)
        #expect(first.items[2].id == local.items[1].id)
        #expect(first.items[1].id != local.items[0].id && first.items[1].id != local.items[1].id)
    }

    @Test func withoutASplitNothingChanges() throws {
        let drill = Drill.from(try A105TextDrillTests.view())
        #expect(drill.items.allSatisfy { $0.continues == nil })
        #expect(drill.textLines == drill.items.map(\.long))
        #expect(ReadingSections.of(drill).count == 1)
    }

    // MARK: Stycken

    @Test func theRestIsTheSameStycke() throws {
        let drill = Drill.from(try Self.view(), merging: Self.local())
        let sections = ReadingSections.make(drill.readingParts)
        #expect(sections.count == 2)
        #expect(sections[0].parts == 0...1)
        #expect(sections[0].sentenceCount == 5)
        #expect(sections[1].parts == 2...2 && sections[1].firstSentence == 5)
    }

    /// A said text's stycken are its notes' lines; a line split by the server is still one stycke.
    @Test func aSaidTextsNotesCountLines() throws {
        var drill = Drill.from(try Self.view(), merging: Self.local())
        drill.noteStarts = [0, 1]
        #expect(drill.noteParts.count == 2)
        let sections = ReadingSections.of(drill)
        #expect(sections.map(\.parts) == [0...1, 2...2])
        #expect(sections.map(\.firstSentence) == [0, 5])
    }

    // MARK: Säg: the same text is the same exam

    @Test func theSameTextFindsTheSplitExam() throws {
        let folder = try A79A81RepetitionTests.folder("d341")
        let defaults = try #require(UserDefaults(suiteName: "d341-\(UUID())"))
        let source = A78RepetitionTests.MockSource()
        let timer = A78RepetitionTests.MockTimer()
        let session = RepetitionSession(inputs: [], makeSource: { source }, makeTimer: { timer }, defaults: defaults,
                                        activatesAudioSession: false)
        let store = DrillStore(url: folder.appendingPathComponent("drills.json"))
        let model = RepetitionModel(store: store, session: session, maker: MockDrillMaker(),
                                    audio: DeviceVoiceDrillAudio(folder: folder, makesSound: false),
                                    sharing: A79A81RepetitionTests.MockSharing(), remote: RemoteCommandHub(), defaults: defaults)
        let drill = Drill.from(try Self.view(), merging: Self.local())
        store.save(drill)
        let text = Self.first + " " + Self.rest + "\n" + Self.second
        #expect(model.saidDrill(for: text)?.id == drill.id)
        #expect(model.saidDrill(for: Self.first + "\n" + Self.rest + "\n" + Self.second) == nil)
    }
}
