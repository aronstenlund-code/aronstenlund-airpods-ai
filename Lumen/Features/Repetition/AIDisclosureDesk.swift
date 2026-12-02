import SwiftUI
import UIKit

/// A184 (D299): the one place that shows the sheet about third-party AI. The core (Angela Schrute's A183,
/// `AIConsent.permits`) asks at the very moment something would be sent and no yes is saved – from Spela, Skriv åt
/// mig, Sammanfatta, Komprimera or Nytt prov, whatever is on the screen then (Start, a sheet, the player). So the
/// sheet is not hung on each of those screens: it comes up in a window of its own above them all, and the call that
/// asked goes on when it is answered.
@MainActor
@Observable
final class AIDisclosureDesk {
    /// What the sheet's answers do and leave (tested as a value).
    var flow = AIDisclosureFlow()
    /// The app's light or dark (Inställningar › Utseende), which a window of its own does not inherit.
    @ObservationIgnored var colorScheme: ColorScheme?
    /// A low screen (iPhone SE): the sheet takes the whole height.
    private(set) var isLowScreen = false
    /// The saved yes or no (the core's), for the switch in Inställningar.
    private(set) var consent: AIConsent?

    @ObservationIgnored private var waiting: CheckedContinuation<Bool, Never>?
    @ObservationIgnored private var window: UIWindow?
    @ObservationIgnored private weak var keyBefore: UIWindow?

    /// "Inte nu" was the last answer: the line that says what still works is shown where the press was made.
    var saidNotNow: Bool { flow.saidNotNow }

    /// The core's question is answered here from now on.
    func serve(_ consent: AIConsent) {
        self.consent = consent
        consent.asker = { [weak self] use in await self?.ask(use) ?? false }
    }

    /// `AIConsent.asker`. True: "Jag förstår, fortsätt". False: "Inte nu", a swipe down, or nowhere to show the
    /// sheet (the app is not in front): then nothing is sent.
    func ask(_ use: AIConsent.Use) async -> Bool {
        guard waiting == nil, let scene = Self.frontScene else { return false }
        Log.repetition.info("Third-party AI: the sheet is shown (\(use.rawValue, privacy: .public))")
        isLowScreen = SayStart.isLow(screenHeight: Double(scene.screen.bounds.height))
        _ = flow.press(asks: true)
        show(on: scene)
        return await withCheckedContinuation { waiting = $0 }
    }

    /// The sheet is gone (a button or a swipe): its window goes, and the call that asked gets the answer.
    func closed() {
        let yes = flow.closed()
        hide()
        waiting?.resume(returning: yes)
        waiting = nil
    }

    private static var frontScene: UIWindowScene? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive }
    }

    private func show(on scene: UIWindowScene) {
        let host = UIHostingController(rootView: AIDisclosureStage(desk: self))
        host.view.backgroundColor = .clear
        let window = UIWindow(windowScene: scene)
        window.backgroundColor = .clear
        window.rootViewController = host
        // Above the app's own sheets and covers, under the system's alerts.
        window.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.alert.rawValue - 1)
        keyBefore = scene.keyWindow
        window.makeKeyAndVisible()
        self.window = window
    }

    private func hide() {
        window?.isHidden = true
        window?.rootViewController = nil
        window = nil
        keyBefore?.makeKey()
        keyBefore = nil
    }

    #if DEBUG
    /// For the screenshots: the sheet as the core's question brings it up. (At the launch the scene is not in front
    /// at once, so it is waited for a moment.)
    func stageSheet() async {
        for _ in 0..<20 where Self.frontScene == nil { try? await Task.sleep(for: .milliseconds(250)) }
        _ = await ask(.voice)
    }

    /// For the screenshots: the line after "Inte nu", without a sheet.
    func stageNotNow() {
        _ = flow.press(asks: true)
        flow.notNow()
        _ = flow.closed()
    }
    #endif
}

/// What the sheet's own window holds: nothing but the sheet.
private struct AIDisclosureStage: View {
    @Bindable var desk: AIDisclosureDesk

    var body: some View {
        Color.clear
            .ignoresSafeArea()
            .sheet(isPresented: $desk.flow.isAsking, onDismiss: { desk.closed() }, content: {
                AIDisclosureSheet(compact: desk.isLowScreen, onYes: { desk.flow.yes() }, onNotNow: { desk.flow.notNow() })
                    .preferredColorScheme(desk.colorScheme)
                    .tint(LumenColor.blue)
            })
    }
}

/// The desk for the whole app: the core's question is answered by the sheet, and the views find the desk (for the
/// line after "Inte nu") in the environment.
struct AIDisclosureHost: ViewModifier {
    let consent: AIConsent?
    @State private var desk = AIDisclosureDesk()
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .environment(desk)
            .onChange(of: colorScheme, initial: true) { _, scheme in desk.colorScheme = scheme }
            .task {
                if let consent { desk.serve(consent) }
                #if DEBUG
                if SayText.stagedAI == "notNow" { desk.stageNotNow() }
                if SayText.stagedAI == "sheet" { await desk.stageSheet() }
                #endif
            }
    }
}
