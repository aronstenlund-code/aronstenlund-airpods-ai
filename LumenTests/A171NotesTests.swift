import CoreGraphics
import Foundation
import Testing
@testable import Lumen

/// A171 (D276, Kelly Ke98): notes into Säg i AirPods. A photographed page becomes text on the phone (pretend lines
/// here: no camera, no Vision), the text is divided into parts one can jump between, and one part or all of it can
/// be compressed. Nothing is sent and nothing is counted by any of it. 0 ElevenLabs.
@MainActor
@Suite struct A171NotesTests {
    // MARK: A page becomes paragraphs

    private func line(_ text: String, y: Double, width: Double = 0.8, sure: Double = 0.95) -> ScannedLine {
        ScannedLine(text: text, confidence: sure, box: CGRect(x: 0.1, y: y, width: width, height: 0.03))
    }

    @Test func linesBecomeParagraphsWithHeadingsListsAndWordsPutTogether() {
        let page = [
            line("Fotosyntesen", y: 0.10, width: 0.4),
            line("Växter gör socker och syre av koldi-", y: 0.14),
            line("oxid, vatten och ljus.", y: 0.175, width: 0.5, sure: 0.41),
            line("Cellandningen", y: 0.26, width: 0.4),
            line("Sockret bryts ner i mitokondrierna.", y: 0.30),
            line("- ger energi (ATP)", y: 0.335, width: 0.5),
            line("- koldioxid och vatten blir kvar", y: 0.37, width: 0.6),
        ]
        let read = NoteScan.text(from: page.shuffled()) // the order the phone gives them in does not matter
        #expect(read.text == """
        Fotosyntesen
        Växter gör socker och syre av koldioxid, vatten och ljus.

        Cellandningen
        Sockret bryts ner i mitokondrierna.
        - ger energi (ATP)
        - koldioxid och vatten blir kvar
        """)
        // The one line the phone was unsure of is marked, where it stands in the text.
        #expect(read.uncertain.count == 1)
        let marked = read.uncertain.first.map { (read.text as NSString).substring(with: $0) }
        #expect(marked == "oxid, vatten och ljus.")
        #expect(NoteScan.found(read))
    }

    @Test func aPageWithNothingOnItIsNothingFoundAndPagesAreJoined() {
        #expect(NoteScan.text(from: []) == .none)
        #expect(!NoteScan.found(NoteScan.text(from: [line("ab", y: 0.1)])))
        let first = NoteScan.text(from: [line("Sida ett har text.", y: 0.1, sure: 0.2)])
        let second = NoteScan.text(from: [line("Sida två också.", y: 0.1, sure: 0.3)])
        let both = NoteScan.joined([first, .none, second])
        #expect(both.text == "Sida ett har text.\n\nSida två också.")
        #expect(both.uncertain.map { (both.text as NSString).substring(with: $0) } == ["Sida ett har text.", "Sida två också."])
    }

    // MARK: The text as parts

    static let notes = """
    Fotosyntesen
    Växter gör socker och syre av koldioxid, vatten och ljus.

    Cellandningen
    Sockret bryts ner i mitokondrierna.
    - ger energi (ATP)
    - koldioxid och vatten blir kvar

    Kom ihåg: provet är på torsdag.
    """

    @Test func aBlankLineOrAHeadingBeginsAPartAndAListStaysWithTheLineBefore() {
        let parts = NoteParts.split(Self.notes)
        #expect(parts.count == 3)
        #expect(parts.map(\.title) == ["Fotosyntesen", "Cellandningen", "Kom ihåg: provet är på torsdag."])
        #expect(parts.map(\.heading) == ["Fotosyntesen", "Cellandningen", nil])
        // The lines are the pieces the player reads (`SaidText.parts`): seven of them here.
        #expect(SaidText.parts(Self.notes).count == 7)
        #expect(parts.map(\.lines) == [0..<2, 2..<6, 6..<7])
        #expect(parts[1].text.hasSuffix("- koldioxid och vatten blir kvar"))
        #expect(parts[0].preview == "Växter gör socker och syre av koldioxid, vatten och ljus.")
        #expect(NoteParts.part(ofLine: 4, in: parts) == 1 && NoteParts.part(ofLine: 6, in: parts) == 2)
        #expect(NoteParts.part(ofLine: 9, in: parts) == nil)
    }

    @Test func aTextWithoutBlankLinesHasOnePartPerLine() {
        let text = "Mitokondrien gör energi\nKlorofyll fångar ljus\n- därför är bladen gröna\nRNA bär ut arvet"
        let parts = NoteParts.split(text)
        #expect(parts.map(\.lines) == [0..<1, 1..<3, 3..<4])
        #expect(parts[1].heading == "Klorofyll fångar ljus", "the line a list hangs under names it")
        #expect(NoteParts.split("En enda rad.").count == 1 && NoteParts.split("  \n\n ").isEmpty)
    }

    @Test func aHeadingOnItsOwnTakesWhatFollowsAndMarkedHeadingsAreKnown() {
        let text = "# Kemi\n\nSyror lämnar vätejoner.\n\nBASER:\nBaser tar upp vätejoner."
        let parts = NoteParts.split(text)
        #expect(parts.map(\.heading) == ["Kemi", "BASER"])
        #expect(parts.map(\.lines) == [0..<2, 2..<4])
        #expect(NoteParts.isListItem("1. först") && NoteParts.isListItem("a) eller") && NoteParts.isListItem("• punkt"))
        #expect(!NoteParts.isListItem("1900-talet") && !NoteParts.isListItem("-utan mellanslag") && !NoteParts.isListItem("A och O"))
    }

    @Test func aPartThatIsTooLongIsDividedWhereALineEnds() {
        let long = String(repeating: "Ett stycke med ganska många ord i sig. ", count: 9).trimmingCharacters(in: .whitespaces) // about 340 characters
        let parts = NoteParts.split([long, long, long].joined(separator: "\n") + "\n\nSlut.")
        // The first block is three long lines (over 600 characters together): divided, never inside a line.
        #expect(parts.count == 4)
        #expect(parts.prefix(3).allSatisfy { $0.lines.count == 1 })
        #expect(NoteParts.firstWords(long, max: 40).hasSuffix("…") && NoteParts.firstWords(long, max: 40).count <= 41)
    }

    @Test func onePartIsReplacedOrTakenAwayAndTheRestStands() throws {
        let shorter = try #require(NoteParts.replacing(part: 1, with: "Cellandningen ger energi (ATP).", in: Self.notes))
        #expect(shorter == """
        Fotosyntesen
        Växter gör socker och syre av koldioxid, vatten och ljus.

        Cellandningen ger energi (ATP).

        Kom ihåg: provet är på torsdag.
        """)
        let without = try #require(NoteParts.replacing(part: 0, with: nil, in: Self.notes))
        #expect(without.hasPrefix("Cellandningen\nSockret") && NoteParts.split(without).count == 2)
        let last = try #require(NoteParts.replacing(part: 2, with: nil, in: Self.notes))
        #expect(last.hasSuffix("- koldioxid och vatten blir kvar"))
        #expect(NoteParts.replacing(part: 7, with: "x", in: Self.notes) == nil)
    }

    // MARK: The same parts as the server's split (Kevin's K125, `testdata/notes/k125-split-cases.json`)

    /// Kevin's cases S1–S8, with how many parts each has there (a heading belongs to the part after it). The server
    /// cleans the text for reading aloud and the app groups its lines, but they must count the parts alike.
    @Test func thePartsAreCountedAsTheServerCountsThem() {
        let cases: [(id: String, text: String, parts: Int)] = [
            ("S1", "Cellens delar\nCellkärnan styr cellen och innehåller DNA.\n\nMitokondrien gör energi åt cellen.", 2),
            ("S2", "# Fotosyntes\nVäxter gör socker av ljus.\n## Var sker den?\nI kloroplasterna.", 2),
            ("S3", "Cellens delar:\n- Cellkärnan styr cellen\n- Mitokondrien gör energi\n• Cellmembranet släpper in ämnen.", 1),
            ("S4", "Så gör du:\n1. Värm vattnet\n2) Häll i pastan.\n3. Koka i tio minuter", 1),
            ("S5", "Fotosyntesen är en process där växter gör\nsocker av ljus, vatten och kol-\ndioxid. Den sker i bladen.", 1),
            ("S6", "Vatten kokar vid\nhundra grader.", 1),
            ("S7", "The Cell\n- The nucleus controls the cell\n- Mitochondria make energy\n\nPlants also have a cell wall.", 2),
            ("S8", "Rubrik\r\n\r\n\r\n  Första   stycket.\t\r\n\r\nAndra stycket.  ", 2),
        ]
        for item in cases {
            #expect(NoteParts.split(item.text).count == item.parts, "\(item.id)")
        }
        // A sentence that goes on over the line's end is no heading (S6), and a marked heading loses its marks (S2).
        #expect(NoteParts.split("Vatten kokar vid\nhundra grader.").first?.heading == nil)
        #expect(NoteParts.split("# Fotosyntes\nVäxter gör socker av ljus.").first?.heading == "Fotosyntes")
        #expect(NoteParts.split("Cellens delar:\n- Cellkärnan styr cellen").first?.heading == "Cellens delar")
    }

    @Test func aRuleLineDividesAndIsNotRead() {
        // S9: "---" is not a line to read; it parts the text like a blank line.
        let text = "Kapitel 1\nText om cellen.\n---\nKapitel 2\nText om växter."
        #expect(SaidText.parts(text) == ["Kapitel 1", "Text om cellen.", "Kapitel 2", "Text om växter."])
        #expect(SaidText.isRule("---") && SaidText.isRule("*****") && !SaidText.isRule("--") && !SaidText.isRule("- a -"))
        let parts = NoteParts.split(text)
        #expect(parts.map(\.heading) == ["Kapitel 1", "Kapitel 2"] && parts.map(\.lines) == [0..<2, 2..<4])
        // Taking the first part away takes the rule that parted them along.
        #expect(NoteParts.replacing(part: 0, with: nil, in: text) == "Kapitel 2\nText om växter.")
    }

    // MARK: A said text keeps its parts

    @Test func aSaidTextRemembersWhereItsPartsBeginAndGoesBackWithBlankLines() {
        #expect(RepetitionModel.noteStarts(Self.notes) == [0, 2, 6])
        #expect(RepetitionModel.noteStarts("En rad.") == nil)
        var drill = Drill.text(title: "Anteckningar", summary: DrillSummary(subject: "", grade: "", covers: ""),
                               parts: SaidText.parts(Self.notes).map { DrillItem.textPart($0, part: .para) })
        // From before A171 (no beginnings kept): its lines divide as a text without blank lines does.
        #expect(drill.noteParts.count == 5)
        drill.noteStarts = [0, 2, 6]
        #expect(drill.noteParts.map(\.lines) == [0..<2, 2..<6, 6..<7])
        #expect(drill.noteParts.map(\.heading) == ["Fotosyntesen", "Cellandningen", nil])
        #expect(drill.noteText == Self.notes, "back in the field as it was written")
        // Beginnings that do not fit the lines (the server changed the text) are not trusted.
        drill.noteStarts = [0, 9]
        #expect(drill.noteParts.count == 5)
        #expect(NoteParts.parts(lines: ["a", "b"], starts: [1]) == nil && NoteParts.parts(lines: [], starts: [0]) == nil)
    }

    @Test func playingFromAPartBeginsAtItsFirstSentence() {
        let drill = Drill.text(title: "T", summary: DrillSummary(subject: "", grade: "", covers: ""),
                               parts: SaidText.parts(Self.notes).map { DrillItem.textPart($0, part: .para) })
        #expect(RepetitionModel.firstSentence(ofLine: 0, in: drill) == 0)
        let third = RepetitionModel.firstSentence(ofLine: 2, in: drill)
        #expect(third == drill.items.prefix(2).reduce(0) { $0 + $1.readingSentences.count })
        #expect(RepetitionModel.part(of: third, in: drill) == 2, "the reader is on the third line there")
    }

    // MARK: Compressing one part can be undone to the whole text

    @Test func compressingOnePartKeepsTheWholeTextForUndo() throws {
        var compression = SayCompression()
        let part = NoteParts.split(Self.notes)[1]
        let after = compression.took(.shortened("Cellandningen ger energi (ATP).", by: .server), forPart: part.id, in: Self.notes)
        #expect(NoteParts.split(after).count == 3 && after.contains("Cellandningen ger energi (ATP).") && !after.contains("mitokondrierna"))
        #expect(compression.canUndo && compression.undo() == Self.notes)
        // A failure leaves the text as it was and says why.
        var failed = SayCompression()
        #expect(failed.took(.failed("Det gick inte att komprimera just nu."), forPart: 1, in: Self.notes) == Self.notes)
        #expect(!failed.canUndo && failed.note == "Det gick inte att komprimera just nu.")
    }

    // MARK: The words (Ke98 §8)

    @Test func theWordsSayHowManyPartsAndHowLong() {
        #expect(NoteText.heading(6) == "Stycken · 6")
        #expect(NoteText.about(41) == "ca 40 s" && NoteText.about(3) == "ca 5 s" && NoteText.about(130) == "ca 2 min")
        #expect(NoteText.round(parts: 6, seconds: 236) == "6 stycken · ett varv ca 4 min")
        #expect(NoteText.round(parts: 1, seconds: 20) == "1 stycke · ett varv ca 1 min")
        #expect(NoteText.place(2, of: 6) == "Stycke 2 av 6")
        #expect(NoteParts.seconds(chars: 560) == 40 && NoteParts.seconds(chars: 560, tempo: 2) == 20)
        func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }
        #expect(en("Fota anteckningar") == "Snap your notes")
        #expect(en("Kolla texten") == "Check the text")
        #expect(en("Läst på telefonen. Bilden sparas inte.") == "Read on your phone. The photo isn't saved.")
        #expect(String(format: en("Stycken · %lld"), 6) == "Parts · 6")
        #expect(String(format: en("Stycke %lld av %lld"), 2, 6) == "Part 2 of 6")
        #expect(en("Skriv, klistra in eller fota dina anteckningar") == "Type, paste or snap your notes")
        #expect(NoteText.uncertainHint == "Prickade rader var svåra att läsa.") // Kelly: the dots mark lines
        // A172 (Ke98 §8): the words of what the player does with the parts
        #expect(NoteText.repeatPart == "Upprepa stycket" && en("Upprepa stycket") == "Repeat this part")
        // D335 (Kelly Ke111 §11): the presses step by sentence, and the place is not said by its stycke
        #expect(NoteText.taps == "Tryck 2 gånger för nästa mening, 3 för förra.")
        #expect(en("Tryck 2 gånger för nästa mening, 3 för förra.") == "Press twice for the next sentence, three times for the previous one.")
        #expect(NoteText.continueAt(3) == "Fortsätt där du slutade")
        #expect(en("Fortsätt där du slutade") == "Pick up where you left off")
        #expect(en("Prickade rader var svåra att läsa.") == "Dotted lines were hard to read.")
    }

    /// Ke98 §4 (D270): while the voice service is out and the phone's own voice reads the text, the card says so
    /// where the cost stands. Nothing is counted then.
    @Test func theCardSaysWhenThePhonesVoiceReads() {
        #expect(RepetitionModel.isReadByPhone(problem: CloudDrillAudio.phoneLine))
        #expect(!RepetitionModel.isReadByPhone(problem: CloudDrillAudio.unavailableLine), "then the text is not read at all")
        #expect(!RepetitionModel.isReadByPhone(problem: nil))
        #expect(NoteText.phoneVoice == "Läses med telefonens röst – gratis") // Ke99 §5: with a dash
        let en = AppLanguage.en.bundle.localizedString(forKey: "Läses med telefonens röst – gratis", value: "(missing)", table: nil)
        #expect(en == "Read with the phone's voice – free")
    }

    /// D313 (Kelly 10 Dec): at the accessibility text sizes the two lines about the page took half an iPhone SE, and
    /// the text to check got one row. There they stand last in what scrolls, under the text, and VoiceOver still
    /// says them.
    @Test func theLinesAboutThePageScrollWithTheTextAtTheLargestSizes() {
        #expect(CheckTextSheet.scrollingLines(largeText: false, uncertain: true) == nil)
        #expect(CheckTextSheet.scrollingLines(largeText: true, uncertain: false) == "Läst på telefonen. Bilden sparas inte.")
        #expect(CheckTextSheet.scrollingLines(largeText: true, uncertain: true)
            == "Läst på telefonen. Bilden sparas inte.\nPrickade rader var svåra att läsa.")
        #expect(CheckTextSheet.spokenTitle(lines: nil) == "Kolla texten")
        #expect(CheckTextSheet.spokenTitle(lines: "Läst på telefonen. Bilden sparas inte.\nPrickade rader var svåra att läsa.")
            == "Kolla texten. Läst på telefonen. Bilden sparas inte. Prickade rader var svåra att läsa.")
    }
}
