import Foundation
import Testing
import UIKit
@testable import Lumen

/// A153 (D238, Toby T53): at the largest text Spela ended up behind the keyboard. When the card's own Spela cannot
/// be pressed, Spela stands in the row above the keyboard; when it can, that row has only "Klar". Numbers only: no
/// keyboard, no sound, 0 ElevenLabs characters (D180).
@MainActor
@Suite struct A153KeyboardTests {
    // Toby's run 44449376221 (iPhone 17 Pro, the largest text): the button at y 670–714 of 874.
    private let tobysButton: ClosedRange<CGFloat> = 670...714

    @Test func withoutAKeyboardNothingIsHidden() {
        #expect(!SayKeyboard.hidesPlay(button: tobysButton, keyboardTop: nil))
        #expect(!SayKeyboard.hidesPlay(button: nil, keyboardTop: nil))
    }

    @Test func aButtonBehindTheKeyboardIsHidden() {
        #expect(SayKeyboard.hidesPlay(button: tobysButton, keyboardTop: 490), "wholly behind the keys")
        #expect(SayKeyboard.hidesPlay(button: tobysButton, keyboardTop: 700), "half a button is not one to press")
        #expect(SayKeyboard.hidesPlay(button: tobysButton, keyboardTop: 716), "it must clear the row by a few points")
    }

    @Test func aButtonAboveTheKeyboardIsNotHidden() {
        #expect(!SayKeyboard.hidesPlay(button: 300...344, keyboardTop: 490))
        #expect(!SayKeyboard.hidesPlay(button: tobysButton, keyboardTop: 714 + SayKeyboard.margin))
    }

    @Test func aButtonScrolledAwayAboveIsHidden() {
        #expect(SayKeyboard.hidesPlay(button: -60 ... -16, keyboardTop: 490))
    }

    @Test func aButtonThatIsNotMeasuredCountsAsHidden() {
        #expect(SayKeyboard.hidesPlay(button: nil, keyboardTop: 490), "Spela above the keyboard rather than nowhere")
    }

    @Test func theKeyboardsTopIsReadFromTheSystemsNotice() {
        let up = Notification(name: UIResponder.keyboardWillChangeFrameNotification, object: nil,
                              userInfo: [UIResponder.keyboardFrameEndUserInfoKey: CGRect(x: 0, y: 490, width: 402, height: 384)])
        #expect(SayKeyboard.top(from: up) == 490)
        // Gone: the keyboard begins at the bottom edge of the screen, below every button.
        let away = Notification(name: UIResponder.keyboardWillChangeFrameNotification, object: nil,
                                userInfo: [UIResponder.keyboardFrameEndUserInfoKey: CGRect(x: 0, y: 874, width: 402, height: 384)])
        #expect(SayKeyboard.top(from: away) == 874)
        #expect(!SayKeyboard.hidesPlay(button: tobysButton, keyboardTop: SayKeyboard.top(from: away)))
        let hiding = Notification(name: UIResponder.keyboardWillHideNotification, object: nil,
                                  userInfo: [UIResponder.keyboardFrameEndUserInfoKey: CGRect(x: 0, y: 490, width: 402, height: 384)])
        #expect(SayKeyboard.top(from: hiding) == nil, "on its way down")
        #expect(SayKeyboard.top(from: Notification(name: UIResponder.keyboardWillChangeFrameNotification)) == nil)
    }

    /// D313 (the recordings of 2026-12-12, "inget hoppar när tangentbordet öppnas"): the strip's ground was laid out
    /// at once when the keyboard began to come, so the lower half of the screen was empty and dark until the keys
    /// had slid up over it. Now the list stays in sight under the keys on their way up.
    @Test func theGroundUnderTheKeyboardsRowIsNotLaidOutBeforeTheKeysAreThere() {
        #expect(SayKeyboard.foot(isUp: false, hasArrived: false) == .row, "no keyboard: the screen's own row")
        #expect(SayKeyboard.foot(isUp: true, hasArrived: false) == .clear, "on its way up: nothing covers the list")
        #expect(SayKeyboard.foot(isUp: true, hasArrived: true) == .filled, "up: the row's words on a plain ground")
        // From one field to the other the keyboard stays (the system says "will show" again): the ground stays too.
        #expect(SayKeyboard.foot(isUp: true, hasArrived: true) == .filled)
        #expect(SayKeyboard.foot(isUp: false, hasArrived: true) == .row, "on its way down: the row is back at once")
    }

    /// D313 (the second recording, 48982021549): the system's "did show" came about half a second after the keys
    /// stood still, and the ground came with it. Now it comes when the keys are there, by the system's own time.
    @Test func theGroundComesWhenTheKeysAreThereByTheSystemsOwnTime() {
        func willShow(_ seconds: Double?) -> Notification {
            let info: [AnyHashable: Any]? = seconds.map { [UIResponder.keyboardAnimationDurationUserInfoKey: $0] }
            return Notification(name: UIResponder.keyboardWillShowNotification, object: nil, userInfo: info)
        }
        #expect(SayKeyboard.arrival(from: willShow(0.25)) == 0.25)
        #expect(SayKeyboard.arrival(from: willShow(nil)) == 0.25, "not said: the system's usual time")
        #expect(SayKeyboard.arrival(from: willShow(0.9)) == 0.35, "a long settling is not waited for")
        #expect(SayKeyboard.arrival(from: willShow(0)) == 0.1, "at once (Reduce Motion, a keyboard that changes): no flash before it")
    }

    @Test func theRowSaysTheCostAndIsShorterOnANarrowScreen() {
        // Kelly (2026-11-19): the cost stands in the row above the keyboard.
        #expect(SayKeyboard.costWords("120 krediter", narrow: false) == "120 krediter")
        #expect(SayKeyboard.costWords("120 krediter · du har 88", narrow: false) == "120 krediter · du har 88")
        #expect(SayKeyboard.costWords("120 krediter · du har 88", narrow: true) == "120 krediter")
        #expect(SayKeyboard.costWords("Ingår", narrow: true) == "Ingår")
        #expect(SayKeyboard.playWords("Spela i 10 min", narrow: false, withCost: true) == "Spela i 10 min")
        #expect(SayKeyboard.playWords("Spela i 10 min", narrow: true, withCost: false) == "Spela i 10 min")
        #expect(SayKeyboard.playWords("Spela i 10 min", narrow: true, withCost: true) == "Spela")
        #expect(SayKeyboard.narrowCard < SayKeyboard.widthForAllSuggestions)
        // The card is 343 points on an iPhone SE, 370 on an iPhone 17 Pro and 408 on the widest phones.
        #expect(!SayKeyboard.isNarrow(cardWidth: 343, largeText: false), "the ordinary sizes have room on every phone")
        #expect(SayKeyboard.isNarrow(cardWidth: 343, largeText: true) && SayKeyboard.isNarrow(cardWidth: 370, largeText: true))
        #expect(!SayKeyboard.isNarrow(cardWidth: 408, largeText: true), "the widest phones have room at the largest text too")
    }

    @Test func theStripUnderTheRowReachesFromTheRowsTopToTheContentsEnd() {
        // iPhone 17 Pro, iOS 26 (the pictures of 2026-11-19): the row begins at 491, the content ends at 525.
        #expect(SayKeyboard.stripHeight(bottom: 525, keyboardTop: 491) == 34)
        #expect(SayKeyboard.stripHeight(bottom: nil, keyboardTop: 491) == 34, "a guess until it is measured")
        #expect(SayKeyboard.stripHeight(bottom: 525, keyboardTop: nil) == 34)
        #expect(SayKeyboard.stripHeight(bottom: 525, keyboardTop: 874) == 0, "the keyboard has gone: no strip")
        #expect(SayKeyboard.stripHeight(bottom: 525, keyboardTop: 200) == 72, "never more than a row and a half")
    }

    @Test func theViewsGeometryAnswersFromBoth() {
        let geometry = SayKeyboard.Geometry()
        #expect(!geometry.hidesPlay, "no keyboard yet")
        geometry.keyboardTop = 490
        #expect(geometry.hidesPlay, "a keyboard, and the button not measured")
        geometry.button = 300...344
        #expect(!geometry.hidesPlay)
        geometry.button = tobysButton
        #expect(geometry.hidesPlay)
        geometry.keyboardTop = nil
        #expect(!geometry.hidesPlay)
    }

    // Toby T76 (12 Dec): the button in the row above the keyboard had no name, so a UI test could only find it by
    // its words.
    @Test func theRowsButtonsHaveNamesOfTheirOwnForTheUITests() {
        #expect(SayKeyboard.rowButtonID(leadsToCredits: false) == "say.keyboardPlay")
        #expect(SayKeyboard.rowButtonID(leadsToCredits: true) == "say.keyboardRefill", "Fyll på is not Spela")
        #expect(SayKeyboard.rowButtonID(leadsToCredits: false) != "say.play", "the card's own Spela keeps its name")
    }
}
