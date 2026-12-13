import SwiftUI
import Testing
import UIKit
@testable import Lumen

/// A148 (D218 point 4, Kelly Ke79): what VoiceOver says on the new screens, and the colours that carry small text.
@MainActor
@Suite struct A148AccessibilityTests {
    // MARK: What VoiceOver says

    @Test func theCostIsSaidAsACost() {
        #expect(SayText.spokenCost("120 krediter") == "Kostar 120 krediter")
        #expect(SayText.spokenCost("120 krediter · du har 88") == "Kostar 120 krediter, du har 88")
        #expect(SayText.spokenCost(ShopText.included) == ShopText.included, "words that are no number stand as they are")
    }

    @Test func theTempoIsSaidInWords() {
        #expect(SayText.spokenTempo(1) == "Tempo, normal")
        #expect(SayText.spokenTempo(1.25) == "Tempo, 1,25 gånger")
        #expect(SayText.spokenTempo(0.8) == "Tempo, 0,8 gånger")
    }

    @Test func aCapsuleInSenasteSaysTheWholeTextAndItsVoice() {
        let text = "Fotosyntes: koldioxid + vatten + ljus blir socker och syre.\nCellandning: socker + syre blir energi."
        #expect(SayText.capsule(text).hasSuffix("…"), "the screen cuts it")
        let spoken = SayText.spokenCapsule(text, mark: "Astrid")
        #expect(!spoken.contains("…") && spoken.hasPrefix("Fotosyntes: koldioxid") && spoken.hasSuffix("energi., Astrid"))
        #expect(SayText.spokenCapsule("Hej", mark: nil) == "Hej")
    }

    @Test func theCardThatPlaysIsOneSentence() {
        #expect(SayText.spokenPlaying(voice: "Astrid", secondsLeft: 420, paused: false) == "Spelar i AirPods med Astrid, 7 minuter kvar")
        // Kelly Ke79 round 5: the minutes on the clock, never one more (7:07 is 7).
        #expect(SayText.spokenPlaying(voice: "Astrid", secondsLeft: 427, paused: false) == "Spelar i AirPods med Astrid, 7 minuter kvar")
        #expect(SayText.spokenPlaying(voice: nil, secondsLeft: 30, paused: false) == "Spelar i AirPods, under en minut kvar")
        #expect(SayText.spokenPlaying(voice: nil, secondsLeft: 0, paused: false) == "Spelar i AirPods, under en minut kvar")
        #expect(SayText.spokenPlaying(voice: "Astrid", secondsLeft: 61, paused: true) == "Spelar i AirPods med Astrid, 1 minut kvar, pausad")
    }

    // MARK: Contrast (WCAG AA: 4.5:1 for small text)

    private func luminance(_ color: UIColor) -> Double {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        func linear(_ value: CGFloat) -> Double {
            let v = Double(value)
            return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    private func contrast(_ text: Color, on background: UIColor, dark: Bool) -> Double {
        let traits = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
        let a = luminance(UIColor(text).resolvedColor(with: traits))
        let b = luminance(background.resolvedColor(with: traits))
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    @Test func theGreyTextPassesAAOnEveryBackgroundItStandsOn() {
        for dark in [false, true] {
            for background in [UIColor.systemBackground, .secondarySystemBackground, .secondarySystemGroupedBackground,
                               .systemGroupedBackground] {
                #expect(contrast(LumenColor.secondaryText, on: background, dark: dark) >= 4.5)
            }
        }
    }

    // 1.1 (D334; Kelly 10 Dec): the grey text may replace the system's grey on the older exam screens only if
    // Increase Contrast in iOS still makes it darker, as it does the system's own grey.
    @Test func withIncreaseContrastTheGreyTextIsDarkerStill() {
        for dark in [false, true] {
            let plain = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
            let high = plain.modifyingTraits { $0.accessibilityContrast = .high }
            let text = UIColor(LumenColor.secondaryText)
            for background in [UIColor.systemBackground, .secondarySystemBackground, .secondarySystemGroupedBackground,
                               .systemGroupedBackground] {
                func ratio(_ traits: UITraitCollection) -> Double {
                    let a = luminance(text.resolvedColor(with: traits)), b = luminance(background.resolvedColor(with: traits))
                    return (max(a, b) + 0.05) / (min(a, b) + 0.05)
                }
                #expect(ratio(high) >= 7, "AAA for small text when the reader has asked for more contrast")
                #expect(ratio(high) > ratio(plain) + 1, "clearly more than without it")
            }
        }
    }

    // Angela Schrute (13 Dec): without Increase Contrast the grey is exactly what it was, on every screen.
    @Test func theGreyTextHasItsFourValues() {
        func hex(dark: Bool, high: Bool) -> String {
            let traits = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
                .modifyingTraits { $0.accessibilityContrast = high ? .high : .normal }
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            UIColor(LumenColor.secondaryText).resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            return String(format: "%02X%02X%02X", Int((red * 255).rounded()), Int((green * 255).rounded()), Int((blue * 255).rounded()))
        }
        #expect(hex(dark: false, high: false) == "5C5C63", "as before 1.1")
        #expect(hex(dark: true, high: false) == "ABABB3", "as before 1.1")
        #expect(hex(dark: false, high: true) == "45454B")
        #expect(hex(dark: true, high: true) == "C7C7CE")
    }

    // D335: the player's quiet text (the sentences that are not being read, the headings) is there to be read along
    // with. The system's grey gave 4.4:1 for the text and 3.6:1 for the headings on white.
    @Test func theQuietTextInThePlayerPassesAA() {
        for dark in [false, true] {
            #expect(contrast(Color(SentenceText.Coordinator.quiet), on: .systemBackground, dark: dark) >= 4.5)
            #expect(contrast(Color(SentenceText.Coordinator.quiet), on: .secondarySystemGroupedBackground, dark: dark) >= 4.5,
                    "the text's own screen, on its card")
        }
    }

    @Test func theRedTextPassesAAWhereRaderaKontoStands() {
        for dark in [false, true] {
            #expect(contrast(LumenColor.redText, on: .secondarySystemGroupedBackground, dark: dark) >= 4.5)
        }
    }

    // Kelly 12 Dec (D313): the accent gave 3.8–4.0:1 on the shop's tinted capsules in dark mode (the price and "Bjud in").
    @Test func theWordsOnTheShopsCapsulesPassAAInDarkMode() {
        // The capsule's ground as the dark pictures show it (run 48973957625): the accent's tint over the row.
        let ground = UIColor(red: 0x3C / 255, green: 0x44 / 255, blue: 0x60 / 255, alpha: 1)
        #expect(contrast(ShopColor.darkWords, on: ground, dark: true) >= 4.6, "4.5 with room for a ground that is a shade lighter")
    }

    @Test func onlyDarkModeAndOnlyACapsuleThatCanBePressedGetsTheLighterWords() {
        #expect(ShopColor.words(dark: true, isEnabled: true) == ShopColor.darkWords)
        #expect(ShopColor.words(dark: false, isEnabled: true) == nil, "light mode is as it was (5.9:1)")
        #expect(ShopColor.words(dark: true, isEnabled: false) == nil, "a capsule that waits keeps the system's grey")
        #expect(ShopColor.words(dark: false, isEnabled: false) == nil)
    }

    @Test func thePlaceholdersOnTheSayCardPassAA() {
        // The placeholder is the card's text colour at `promptOpacity` over the card. Ke111: the card has the
        // system's colours, so it is counted in light and in dark.
        for style in [UIUserInterfaceStyle.light, .dark] {
            let traits = UITraitCollection(userInterfaceStyle: style)
            let ink = UIColor(SayText.ink).resolvedColor(with: traits), card = UIColor(SayText.field).resolvedColor(with: traits)
            var ir: CGFloat = 0, ig: CGFloat = 0, ib: CGFloat = 0, cr: CGFloat = 0, cg: CGFloat = 0, cb: CGFloat = 0, alpha: CGFloat = 0
            ink.getRed(&ir, green: &ig, blue: &ib, alpha: &alpha)
            card.getRed(&cr, green: &cg, blue: &cb, alpha: &alpha)
            let o = CGFloat(SayText.promptOpacity)
            let mixed = UIColor(red: ir * o + cr * (1 - o), green: ig * o + cg * (1 - o), blue: ib * o + cb * (1 - o), alpha: 1)
            let a = luminance(mixed), b = luminance(card)
            #expect((max(a, b) + 0.05) / (min(a, b) + 0.05) >= 4.5, "style \(style.rawValue)")
        }
    }
}
