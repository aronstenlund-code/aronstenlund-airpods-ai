import Foundation
import Observation

/// N6 (D334): the flip-card round of each exam, kept on the phone so that a round closed half way goes on where it
/// stopped, in the same order (on the bus, then in the library). Ids and counts only, in the same folder as the
/// study cards; nothing is sent anywhere. A finished round is forgotten, and so is one left for a week.
@MainActor
@Observable
final class FlipRoundStore {
    /// A round left this long starts over: what was missed since has changed which cards come first.
    static let maxAge: TimeInterval = 7 * 86_400
    /// Rounds of exams that are gone do not pile up.
    static let maxRounds = 40

    private(set) var rounds: [String: FlipDeck.Saved] = [:]
    private let file: LocalJSONFile

    init(directory: URL = NotesStore.defaultDirectory) {
        file = LocalJSONFile(url: directory.appendingPathComponent("flip-rounds.json"))
        rounds = (try? file.load([String: FlipDeck.Saved].self)) ?? [:]
    }

    /// The exam's round to go on with, nil when there is none or it is too old.
    func round(for exam: UUID, now: Date = Date()) -> FlipDeck.Saved? {
        guard let round = rounds[exam.uuidString], now.timeIntervalSince(round.savedAt) < Self.maxAge else { return nil }
        return round
    }

    /// Kept after each card. A finished round is forgotten.
    func keep(_ deck: FlipDeck, for exam: UUID, now: Date = Date()) {
        if deck.isFinished {
            rounds[exam.uuidString] = nil
        } else {
            rounds[exam.uuidString] = deck.saved(at: now)
        }
        rounds = rounds.filter { now.timeIntervalSince($0.value.savedAt) < Self.maxAge }
        if rounds.count > Self.maxRounds {
            let newest = rounds.sorted { $0.value.savedAt > $1.value.savedAt }.prefix(Self.maxRounds)
            rounds = Dictionary(uniqueKeysWithValues: newest.map { ($0.key, $0.value) })
        }
        save()
    }

    func forget(_ exam: UUID) {
        guard rounds.removeValue(forKey: exam.uuidString) != nil else { return }
        save()
    }

    func deleteAll() {
        rounds = [:]
        save()
    }

    private func save() {
        do { try file.save(rounds) } catch {
            Log.session.error("Flip rounds not saved: \(error.localizedDescription, privacy: .public)")
        }
    }
}
