import SwiftUI
import UIKit

// A153 (D238, Toby T53 2026-11-19): at the largest text the card is taller than the room above the keyboard, and
// Spela ended up behind the keys with no way to put the keyboard down. Two things follow, both the system's own
// pattern (the row above the keyboard):
// - "Klar" in that row puts the keyboard down from the big field.
// - When the card's own Spela cannot be pressed, the same Spela stands in that row. When the card's Spela can be
//   seen, the row has only "Klar": one filled Spela at a time (Kelly Ke72).

enum SayKeyboard {
    /// A button that only just clears the keyboard's row is not one to aim at.
    static let margin: CGFloat = 4

    /// The card must be this wide for the style's four suggestions and Spela to stand side by side above the
    /// keyboard (the widest phones); on the others the last suggestion gives way to Spela.
    static let widthForAllSuggestions: CGFloat = 398

    /// A card narrower than this has no room in the row above the keyboard for "Spela i 10 min" and the cost
    /// beside "Klar", at the ordinary text sizes. (No phone that runs the app is this narrow today.)
    static let narrowCard: CGFloat = 320

    /// The row above the keyboard has room for "Spela" and the cost, not for "Spela i 10 min" and the cost. At the
    /// accessibility sizes the row's own words grow by about a third (measured in the pictures of 2026-11-19: the
    /// whole button was 274 points on an iPhone 17 Pro and went out over both edges on an iPhone SE), so there it
    /// is every phone but the widest.
    static func isNarrow(cardWidth: CGFloat, largeText: Bool) -> Bool {
        cardWidth < (largeText ? widthForAllSuggestions : narrowCard)
    }

    /// Toby T76: what the UI tests call the button in the row above the keyboard. The card's own Spela is
    /// "say.play"; it is hidden while this one stands in the row, so the two need names of their own.
    static func rowButtonID(leadsToCredits: Bool) -> String {
        leadsToCredits ? "say.keyboardRefill" : "say.keyboardPlay"
    }

    /// Kelly (2026-11-19): the cost stands in the row above the keyboard, since the card's own is behind the keys
    /// at the largest text. The card's words; on a narrow screen their first part ("120 krediter" of
    /// "120 krediter · du har 88").
    static func costWords(_ line: String, narrow: Bool) -> String {
        narrow ? (line.components(separatedBy: " · ").first ?? line) : line
    }

    /// The button's words in that row: the card's ("Spela i 10 min"); on a narrow screen beside a cost, "Spela".
    static func playWords(_ title: String, narrow: Bool, withCost: Bool) -> String {
        narrow && withCost ? (title.components(separatedBy: " ").first ?? title) : title
    }

    /// The strip of plain ground under the keyboard's row: from where the keyboard with its row begins
    /// (`keyboardTop`) down to where the screen's own content ends above the keys (`bottom`, the strip's own lower
    /// edge). Measured on an iPhone 17 Pro with iOS 26: the row begins at 491 and the content ends at 525, so 34
    /// points; that is also the guess before both are known. Never more than a row and a half.
    static func stripHeight(bottom: CGFloat?, keyboardTop: CGFloat?) -> CGFloat {
        guard let bottom, let keyboardTop, bottom > 0 else { return 34 }
        return min(max(bottom - keyboardTop, 0), 72)
    }

    /// What stands at the foot of Start while the keyboard comes and goes.
    /// - `row`: no keyboard, the screen's own row (Nytt prov, Öppna länk).
    /// - `clear`: the keyboard is on its way up. The strip holds its room, but nothing is laid over the list: the
    ///   keys slide up over what was there, as everywhere else in the system.
    /// - `filled`: the keyboard is up, and the strip's plain ground lies under its row.
    /// D313 (the recordings of 2026-12-12): the ground was laid out the moment the keyboard began to come, and it
    /// reaches down to the screen's edge, so the lower half of the screen was empty and dark for the tenths of a
    /// second it took the keys to arrive.
    enum Foot: Equatable { case row, clear, filled }

    static func foot(isUp: Bool, hasArrived: Bool) -> Foot {
        guard isUp else { return .row }
        return hasArrived ? .filled : .clear
    }

    /// How long after the system's notice the keys are in their place, in seconds: the system's own time for the
    /// keyboard's way up (a quarter of a second when it does not say), within 0.1 and 0.35. The system's "did show"
    /// came about half a second after the keys stood still in the recording of 2026-12-12 (48982021549), and the
    /// ground under the row is not kept waiting for that.
    static func arrival(from note: Notification) -> Double {
        let said = note.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double
        return min(max(said ?? 0.25, 0.1), 0.35)
    }

    /// The card's own Spela cannot be pressed while the keyboard is up: the keyboard (with its row) covers it, wholly
    /// or in part, or it has been scrolled away above the screen.
    /// - `button`: the button's top and bottom on the screen; nil = not measured, and then the answer is the safe
    ///   one (Spela is offered above the keyboard rather than nowhere).
    /// - `keyboardTop`: where the keyboard begins on the screen; nil = no keyboard, and nothing is hidden.
    static func hidesPlay(button: ClosedRange<CGFloat>?, keyboardTop: CGFloat?, top: CGFloat = 0) -> Bool {
        guard let keyboardTop else { return false }
        guard let button else { return true }
        return button.upperBound > keyboardTop - margin || button.lowerBound < top
    }

    /// Where the keyboard will begin on the screen, from the system's own notice. Nil when it is going down. A
    /// keyboard that has left the screen begins at the screen's bottom edge, which is below every button.
    static func top(from note: Notification) -> CGFloat? {
        if note.name == UIResponder.keyboardWillHideNotification { return nil }
        guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect, frame.height > 0 else { return nil }
        return frame.minY
    }

    /// What the view knows about the two, kept outside its state: the button moves with every scrolled point, and
    /// only the answer (hidden or not) is worth drawing the card again for.
    @MainActor final class Geometry {
        var button: ClosedRange<CGFloat>?
        var keyboardTop: CGFloat?
        var hidesPlay: Bool { SayKeyboard.hidesPlay(button: button, keyboardTop: keyboardTop) }
    }
}
