import Foundation

/// The name the wearer says to talk to the app (D74). One constant, so a new app name changes one line.
enum WakeWord {
    static let name = "Lumen"
    /// A97 (D172): "Earmind" wakes too, next to "Lumen". `name` is the one the app listens for first. A188 (D319):
    /// the app's voice says `shown`, EarMind.
    static let names = ["Lumen", "Earmind"]
    /// D308 point 2 (Oscar's L1): the name the app shows in its texts ("EarMind, förhör mig"). The app is called
    /// EarMind and no text says "Lumen". What is heard is not changed by this: both names wake, as before.
    static let shown = "EarMind"

    /// A75 (Aron 20:41): how Scribe and the phone mishear the name, per name, so a new name (Earmind?) is one row.
    /// Grows from the A76 recordings and the "Name-like word not taken" log lines.
    static let variantsByName: [String: [String]] = [
        "lumen": ["lumen", "lumin", "lummen", "lomen", "lymen", "limen", "loomen", "lumens", "lumén", "luman", "lumon",
                  "lumne", "lumem", "lumel", "lumet", "lune", "lumi", "loumen", "luumen", "lu men", "lu-men"],
        "earmind": ["earmind", "earmand", "irmind", "ir mind", "ear mind", "iirmind", "ermind", "earminde", "ear-mind",
                    "mind ear", "i mind", "a r mind", "ear mund", "earmund", "eer mind", "eermind", "irmund", "earmin"],
    ]
    /// Real Swedish words one letter from the name that must never wake it.
    static let notTheName: Set<String> = ["lumpen", "tumen", "rummen", "lumpa", "limmen", "lumes", "linen", "lunen", "luren", "lumpe", "humen"]

    /// A97: every name's variants ("Lumin", "ear mind" …).
    static var variants: [String] {
        names.flatMap { variantsByName[$0.lowercased()] ?? [$0.lowercased()] }
    }

    /// Toby 1 T17 finding 1: variants that are (or sound like) real Swedish words. Like any one-edit match they wake
    /// only when the name clearly addresses Lumen (alone, before a pause, or before a question or instruction).
    /// A97: "i mind", "mind ear", "a r mind" are ordinary words heard together.
    static let wordLikeVariants: Set<String> = ["limen", "lune", "lumi", "lumet", "lumel", "i mind", "mind ear", "a r mind"]

    /// The exact name or a variant that is no Swedish word ("Lumin", "Lummen", "Lu men"): wakes like the name.
    /// One edit from the name ("Lusen", "Limen") is only a guess.
    static func isConfident(_ heard: String) -> Bool {
        let word = fold(heard)
        guard matches(word) else { return false }
        if names.map(fold).contains(word) { return true }
        return variants.map(fold).contains(word) && !wordLikeVariants.contains(word)
    }

    /// A75: a word (or two, "lu men") that is the name as heard: a known variant, or one edit from the name.
    static func matches(_ heard: String) -> Bool {
        let word = fold(heard)
        guard !word.isEmpty, !notTheName.contains(word) else { return false }
        if variants.map(fold).contains(word) { return true }
        guard !word.contains(" ") else { return false }
        return names.map(fold).contains { target in
            abs(word.count - target.count) <= 1 && word.first == target.first && editDistance(word, target) <= 1
        }
    }

    /// A97: "Earmind" with a known two- or three-word spelling ("mind ear", "a r mind").
    static func isKnownSpelling(_ heard: String) -> Bool {
        let word = fold(heard)
        return word.contains(" ") && variants.map(fold).contains(word)
    }

    /// A75: close to the name but not taken (two edits), for the log that grows the list.
    static func isNearMiss(_ heard: String) -> Bool {
        let word = fold(heard)
        guard !word.isEmpty, !matches(word), !word.contains(" ") else { return false }
        return names.map(fold).contains { target in
            word.first == target.first && abs(word.count - target.count) <= 2 && editDistance(word, target) == 2
        }
    }

    static func fold(_ text: String) -> String {
        text.lowercased().folding(options: .diacriticInsensitive, locale: Locale(identifier: "sv_SE"))
            .replacingOccurrences(of: "-", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
    }

    static func editDistance(_ a: String, _ b: String) -> Int {
        let a = Array(a), b = Array(b)
        guard !a.isEmpty else { return b.count }
        guard !b.isEmpty else { return a.count }
        var row = Array(0...b.count)
        for i in 1...a.count {
            var previous = row[0]
            row[0] = i
            for j in 1...b.count {
                let old = row[j]
                row[j] = min(row[j] + 1, row[j - 1] + 1, previous + (a[i - 1] == b[j - 1] ? 0 : 1))
                previous = old
            }
        }
        return row[b.count]
    }
}

/// What the wearer asked for after the name (D74).
enum VoiceIntent: Equatable, Sendable {
    case switchTo(ConversationMode)
    /// "pausa": let go of the microphone so music can play.
    case pause
    /// "sluta lyssna": stop completely.
    case stopListening
    /// "kom ihåg …", "glöm …", "regel: …" (D80): straight into Minne, never sent as a question.
    case remember(String)
    case forget(String)
    case rule(String)
    /// A6: the music ("nästa låt", "förra låten", "pausa musiken") and "tillbaka till Lumen".
    case music(CommandAction)
    /// A6: "det där var fel" after the name: the last turn goes to /feedback.
    case complaint
    /// A7: a level-1 action the phone does itself ("upprepa", "viska", "spara det", "vilket prov har jag härnäst").
    case command(CommandAction)
    /// Anything else. In Socialt läge and Rizzläge an instruction to the AI (D69 calibration, "ge mig tre"),
    /// in the other modes a question to Lumen. Never a line of the conversation.
    case instruction(String)
}

/// A recognised turn split at the name: the words before it stay conversation, the rest is for Lumen.
struct VoiceUtterance: Equatable, Sendable {
    var before: String?
    var intent: VoiceIntent?
}

/// The one voice path for every mode (D74; D69 uses it for calibration and "ge mig tre"). Pure; unit-tested.
enum VoiceChannel {
    /// The backend keeps an instruction at most this long (D69).
    static let instructionLimit = 300

    private static let modeNames: [ConversationMode: Set<String>] = [
        .standard: ["standardläge", "standardläget", "standard", "frågor", "frågeläge", "frågorläge", "frågläge", "auto", "questions"], // A37: the new name first, the old still heard
        .prov: ["provläge", "provläget", "prov"],
        .interview: ["intervjuläge", "intervjuläget", "intervju"],
        .social: ["socialtläge", "socialtläget", "socialläge", "socialaläget", "socialt", "social", "socialmode"],
        .rizz: ["rizzläge", "rizzläget", "rizläge", "risläge", "rissläge", "ritsläge", "rizz", "rizzmode"],
    ]
    /// After the name only, besides the user-editable phrases (A6): too short to be safe without "Lumen".
    private static let namedPauseAliases: Set<String> = ["paus", "pausa dig"]

    /// A turn without the name has no intent and is unchanged. The name alone is neither.
    /// Toby T59 (4): the quiz phrase was said in English ("quiz me", "test me", "ask me").
    static func isEnglishQuizPhrase(_ words: String) -> Bool {
        let lowered = words.lowercased()
        return ["quiz me", "test me", "ask me"].contains { lowered.hasPrefix($0) }
    }

    static func parse(_ text: String) -> VoiceUtterance {
        guard let name = wakeWord(in: text), isAddress(text, nameAt: name) else {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return VoiceUtterance(before: trimmed.isEmpty ? nil : trimmed, intent: nil)
        }
        let before = text[..<name.lowerBound]
            .trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ",;:-–")))
        var after = text[name.upperBound...]
            .trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        if !isPlacedAddress(text, nameAt: name) {
            // Toby 1 T17 finding 8: the name in the middle, after the room's chatter. The question after the name is
            // the turn; the chatter before it is not asked.
            after = withoutLeadingConjunction(after)
            return VoiceUtterance(before: nil, intent: after.isEmpty ? nil : intent(for: after))
        }
        return VoiceUtterance(before: before.isEmpty ? nil : before, intent: after.isEmpty ? nil : intent(for: after))
    }

    /// The words after the name.
    static func intent(for command: String) -> VoiceIntent {
        let words = normalized(command)
        let original = command.trimmingCharacters(in: .whitespacesAndNewlines)
        for (prefix, make) in memoryPrefixes where words.hasPrefix(prefix) {
            let rest = stripPrefix(original, words: prefix.split(separator: " ").count)
            if !rest.isEmpty { return make(String(rest.prefix(instructionLimit))) }
        }
        // A6.4: the phrases come from the command table, so the user's own phrases work here too.
        let table = CommandBook.shared.table
        if namedPauseAliases.contains(words) { return .pause }
        switch table.action(forWhole: words, named: true) {
        case .musicHandOff: return .pause
        case .stop: return .stopListening
        case .nextTrack: return .music(.nextTrack)
        case .previousTrack: return .music(.previousTrack)
        case .pauseMusic: return .music(.pauseMusic)
        case .backToLumen: return .music(.backToLumen)
        case .wrong: return .complaint
        case .switchMode, .quizMe, nil: break
        case let action?:
            // A7: level 1 on the phone; level 2 to the backend in the words K9 knows.
            return action.level == 1 ? .command(action) : .instruction(action.instruction)
        }
        let prefixed = table.prefix(in: words)
        if let prefixed, prefixed.action == .quizMe {
            // "testa mig på fotosyntes" (a user phrase) reaches the tutor as "förhör mig på fotosyntes". Toby T59 (4):
            // in English it stays English ("quiz me on photosynthesis"), so the fragment is in the language spoken.
            let rest = prefixed.rest.isEmpty ? "" : " " + prefixed.rest
            let lead = Self.isEnglishQuizPhrase(words) ? "quiz me" : "förhör mig"
            return .instruction(String((lead + rest).prefix(instructionLimit)))
        }
        let target = prefixed?.action == .switchMode ? prefixed?.rest ?? words : words
        let compact = target.replacingOccurrences(of: " ", with: "")
        if let mode = modeNames.first(where: { $0.value.contains(compact) })?.key {
            return .switchTo(mode)
        }
        return .instruction(String(command.trimmingCharacters(in: .whitespacesAndNewlines).prefix(instructionLimit)))
    }

    private static let memoryPrefixes: [(String, @Sendable (String) -> VoiceIntent)] = [
        ("kom ihåg att ", { .remember($0) }), ("kom ihåg ", { .remember($0) }), ("remember that ", { .remember($0) }),
        // A7: "glöm inte …" is remembering, so it comes before "glöm …".
        ("glöm inte att ", { .remember($0) }), ("glöm inte ", { .remember($0) }),
        ("glöm att ", { .forget($0) }), ("glöm ", { .forget($0) }), ("forget ", { .forget($0) }),
        ("regel ", { .rule($0) }), ("ny regel ", { .rule($0) }), ("rule ", { .rule($0) }),
    ]

    /// The original words after the first `count` words (keeps case and punctuation of the rest).
    private static func stripPrefix(_ text: String, words count: Int) -> String {
        var rest = Substring(text)
        for _ in 0..<count {
            rest = rest.drop(while: { !$0.isLetter && !$0.isNumber })
            rest = rest.drop(while: { $0.isLetter || $0.isNumber })
        }
        return rest.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
    }

    /// What a mode is called out loud, for the confirmation in the AirPods.
    static func spokenName(_ mode: ConversationMode) -> String {
        switch mode {
        case .standard: "Standardläge."
        case .prov: "Provläge."
        case .interview: "Intervjuläge."
        case .social: "Socialt läge."
        case .rizz: "Rizzläge."
        }
    }

    /// A14 (Toby T6: "Jag berättade om Lumen för min kompis" became an instruction, 5 of 68): the name addresses Lumen
    /// only at the start of the utterance, after a sentence end ("Ja precis. Lumen, …") or after a greeting alone.
    private static let greetings: Set<String> = ["hej", "hallå", "okej", "ok", "ja", "nej", "du", "hörru", "hey", "hi", "okay"]

    /// Toby 1 T17c finding 9 ("Hej, Lumen." and then the question as its own sentence went as an auto question): a
    /// greeting and the name, nothing after it, is the name alone like "Lumen." (A75). Not "ja"/"nej": "Nej, Lumen."
    /// is an answer, not a call.
    private static let callingGreetings: Set<String> = ["hej", "hallå", "hejsan", "tjena", "hey", "hi", "hörru", "okej", "ok", "okay", "du"]

    static func isGreetedNameAlone(_ text: String) -> Bool {
        guard let name = wakeWord(in: text), WakeWord.isConfident(String(text[name])) else { return false }
        let before = text[..<name.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        let after = text[name.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        return after.isEmpty && callingGreetings.contains(normalized(before))
    }

    static func isAddress(_ text: String, nameAt name: Range<String.Index>) -> Bool {
        guard isPlacedAddress(text, nameAt: name) else { return asksMidSentence(text, nameAt: name) }
        return WakeWord.isConfident(String(text[name])) || addressesAfterGuess(text, nameAt: name)
    }

    /// The name at the start, after a sentence end or after a greeting alone (A14).
    private static func isPlacedAddress(_ text: String, nameAt name: Range<String.Index>) -> Bool {
        let before = text[..<name.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ",;:-–")))
        return before.isEmpty || before.last.map { ".?!".contains($0) } == true || greetings.contains(normalized(before))
    }

    /// Toby 1 T17 finding 8 (in chatter Scribe writes the room first and the name in the middle: "Du pratade länge om
    /// Lumen, vem styr handlet?", "… det är Lumen och hur länge har han ju funnits?", 5 of 6 misses): the name, exact
    /// (never a guess), then a question word that starts a question. It must be marked as one: a pause after the name
    /// or a question mark at the end. Never an instruction here ("har du testat Lumen pausa" stays quiet, A14), and
    /// "var"/"när" only after a pause ("jag tyckte Lumen var bra").
    static func asksMidSentence(_ text: String, nameAt name: Range<String.Index>) -> Bool {
        guard WakeWord.isConfident(String(text[name])) else { return false }
        let rest = text[name.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
        let pause = rest.first.map { ",:;–-".contains($0) } == true
        let question = withoutLeadingConjunction(rest.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters)))
        let words = normalized(question).split(separator: " ").map(String.init)
        guard words.count >= 2, let first = words.first else { return false }
        let marked = pause || text.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("?")
        guard marked else { return false }
        return midQuestionWords.contains(first) || (pause && ["var", "när"].contains(first))
    }

    private static let midQuestionWords: Set<String> = ["vad", "vem", "vems", "vart", "varifrån", "hur", "varför", "vilken",
                                                        "vilket", "vilka"]

    /// "och hur länge …" → "hur länge …".
    private static func withoutLeadingConjunction(_ text: String) -> String {
        for word in ["och ", "så ", "men "] where text.lowercased().hasPrefix(word) {
            return String(text.dropFirst(word.count)).trimmingCharacters(in: .whitespaces)
        }
        return text
    }

    /// Toby 1 T17 finding 1 ("Lusen kom tillbaka efter en vecka." woke Lumen): a guessed name wakes only when it
    /// stands alone, is followed by a pause (",", ".", "!", "?"), or the rest is a question or an instruction.
    static func addressesAfterGuess(_ text: String, nameAt name: Range<String.Index>) -> Bool {
        let rest = text[name.upperBound...]
        let trimmed = rest.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return true }
        if let first = trimmed.first, ",.!?:;".contains(first) { return true }
        if trimmed.hasSuffix("?") { return true }
        let words = normalized(String(trimmed)).split(separator: " ").map(String.init)
        guard let first = words.first else { return false }
        if addressStarters.contains(first) { return true }
        // "kan du …", "skulle du …": a question to Lumen, not "Lusen kan sprida sig".
        return words.count > 1 && askingVerbs.contains(first) && ["du", "ni"].contains(words[1])
    }

    /// Question words and clear instructions. Never verbs that start an ordinary sentence ("kom", "är", "har").
    private static let addressStarters: Set<String> = [
        "vad", "vem", "vems", "var", "vart", "varifrån", "när", "hur", "varför", "vilken", "vilket", "vilka",
        "sätt", "starta", "stoppa", "stäng", "pausa", "spela", "ring", "skicka", "byt", "berätta", "förklara", "säg",
        "upprepa", "hjälp", "visa", "skriv", "översätt", "räkna", "påminn", "glöm", "sluta", "fortsätt", "nästa",
        "viska", "regel", "hitta", "sök", "läs",
    ]
    private static let askingVerbs: Set<String> = ["kan", "kunde", "skulle", "vill", "har", "är", "får", "vet", "minns"]

    /// The name as a word of its own (A75: or as it is misheard, "Lumin", "Lummen", "Lu men"), any case, with or
    /// without an accent. Only where it addresses Lumen counts (`isAddress`); the first such word wins.
    static func wakeWord(in text: String) -> Range<String.Index>? {
        let words = wordRanges(in: text)
        for (index, range) in words.enumerated() {
            // A97: "a r mind", "mind ear", "ear mind": a known spelling over two or three words.
            for count in [3, 2] where index + count - 1 < words.count {
                let span = range.lowerBound..<words[index + count - 1].upperBound
                if WakeWord.isKnownSpelling(String(text[span])) { return span }
            }
            if index + 1 < words.count {
                let pair = text[range.lowerBound..<words[index + 1].upperBound]
                // "Lu men": two short words with only a space or hyphen between them.
                if pair.count <= 8, WakeWord.matches(String(pair)), String(text[range]).count <= 3 {
                    return range.lowerBound..<words[index + 1].upperBound
                }
            }
            if WakeWord.matches(String(text[range])) { return range }
        }
        return nil
    }

    /// A75: the first word, when it looks like the name but was not taken (for the log).
    static func nearMissName(in text: String) -> String? {
        guard let first = wordRanges(in: text).first else { return nil }
        let word = String(text[first])
        return WakeWord.isNearMiss(word) ? word : nil
    }

    private static func wordRanges(in text: String) -> [Range<String.Index>] {
        var ranges: [Range<String.Index>] = []
        var index = text.startIndex
        while index < text.endIndex {
            guard text[index].isLetter else { index = text.index(after: index); continue }
            let start = index
            while index < text.endIndex, text[index].isLetter { index = text.index(after: index) }
            ranges.append(start..<index)
        }
        return ranges
    }

    static func normalized(_ text: String) -> String {
        text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.union(.whitespaces).inverted).joined()
            .split(separator: " ").joined(separator: " ")
    }
}

/// D74: turns that are only filler ("äh", "ja", "kom igen") are never sent as a question or a reason to answer.
enum FillerFilter {
    private static let phrases = ["kom igen", "eller hur", "du vet"]
    private static let words: Set<String> = ["äh", "ähm", "öh", "öhm", "eh", "ehm", "hm", "hmm", "mm", "mmm", "mhm", "ja",
                                             "jaa", "jo", "joo", "aa", "a", "okej", "ok", "okay", "alltså", "typ",
                                             "liksom", "precis", "så", "va", "nä", "nää", "asså", "ba", "bara", "uh", "um"]

    static func isOnlyFiller(_ text: String) -> Bool {
        var rest = " " + VoiceChannel.normalized(text) + " "
        for phrase in phrases { rest = rest.replacingOccurrences(of: " \(phrase) ", with: " ") }
        let tokens = rest.split(separator: " ").map(String.init)
        return tokens.allSatisfy { words.contains($0) }
    }
}
