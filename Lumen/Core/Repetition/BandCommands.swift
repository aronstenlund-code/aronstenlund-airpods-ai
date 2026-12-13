import Foundation

/// A179 (D289, D285 point 5): what an own command (D37) can do to the band in "Säg i AirPods".
enum BandAction: String, CaseIterable, Sendable {
    /// As 2 presses: the next sentence, or the next clip after a recording or a video (D335). Siri: the next clip.
    case next
    /// The sentence that was just read; a recording or a video from its beginning (D335). Siri: the clip from its
    /// beginning.
    case again
    /// Stoppa.
    case stop
}

/// A179 (D289): own keyword commands (D37) that steer the band. Nothing new is stored: an own command steers the
/// band when its instruction is one of the three things the band can do ("nästa", "igen", "stopp"), and the keyword is
/// the user's own word for it ("vidare" → "nästa"). The keyword is found in what was said by D37's own matcher, so
/// the same small slips of the speech recognition are forgiven.
enum BandCommands {
    /// What an instruction asks of the band; nil for an instruction that is for answers (D37 as before).
    static func action(ofInstruction instruction: String) -> BandAction? {
        let words = instruction.lowercased()
            .components(separatedBy: CharacterSet.letters.union(.whitespaces).inverted).joined()
            .split(separator: " ").joined(separator: " ")
        if next.contains(words) { return .next }
        if again.contains(words) { return .again }
        if stop.contains(words) { return .stop }
        return nil
    }

    private static let next: Set<String> = ["nästa", "nästa klipp", "nästa stycke", "hoppa", "hoppa över", "next", "next clip", "skip"]
    private static let again: Set<String> = ["igen", "en gång till", "om igen", "spela igen", "upprepa", "again", "repeat", "once more"]
    private static let stop: Set<String> = ["stopp", "stoppa", "sluta", "avsluta", "stop"]

    /// The own commands that steer the band, with what each does.
    static func steering(_ commands: [UserCommand]) -> [(command: UserCommand, action: BandAction)] {
        commands.compactMap { command in action(ofInstruction: command.instruction).map { (command, $0) } }
    }

    /// What was said, as a band action: the first own steering command whose keyword is heard. Nil when none is.
    static func action(heard text: String, commands: [UserCommand]) -> BandAction? {
        let steering = steering(commands)
        guard !steering.isEmpty else { return nil }
        let heard = CommandMatcher().matches(in: text, commands: steering.map(\.command))
        return heard.first.flatMap { first in steering.first { $0.command.id == first.id }?.action }
    }
}
