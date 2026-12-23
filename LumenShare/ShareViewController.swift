import UIKit

// D340 (2): "Spela i EarMind" in the share sheet. Nothing to choose here (Kelly, genomgang-1-1.md): what was shared
// is put in the app group's inbox and EarMind opens on Start, where the Säg field takes it with Spela on top.
// Nothing is sent from this extension and no sound is made here. In the app, the field reads a link or a Word
// document with the server when it takes the share (D353), and the text goes to the server when Spela is pressed.

/// The few lines this screen can say, in the language chosen in the app (D253; the choice is in the app group).
enum ShareLines {
    static var swedish: Bool { AppLanguage.current == .sv }
    static var working: String { swedish ? "Lägger det i EarMind …" : "Putting it in EarMind …" }
    /// The app did not come up by itself: the share waits in it.
    /// Kelly (`docs/design/dela-till-earmind.md` del 2): also the ordinary way when the app does not open by itself.
    static var saved: String { swedish ? "Det ligger i EarMind. Öppna appen och tryck Spela i AirPods." : "It's in EarMind. Open the app and tap Play in AirPods." }
    static var nothing: String { swedish ? "Det här går inte att läsa upp. Dela en text, en länk, en pdf eller en bild." : "This can't be read aloud. Share a text, a link, a PDF or a picture." }
    static var failed: String { swedish ? "Det gick inte att lägga det i EarMind. Försök igen." : "It couldn't be put in EarMind. Try again." }
    static var done: String { "OK" }
}

/// How the app is brought up from here.
@MainActor
enum ShareOpen {
    /// Apple documents `NSExtensionContext.open` for widgets only; from a share sheet it answers no. The way that
    /// does work there (asking the application object found through the responder chain) is a public call used
    /// from a place Apple does not promise it for, so it is one switch. D351 (3): off until Aron has tried it on his
    /// phone (undocumented, a risk in the review); the line "Det ligger i EarMind …" is the way then.
    static var asksApplication: Bool { ShareInbox.opensApp }

    static func open(_ url: URL, from responder: UIResponder, context: NSExtensionContext?) async -> Bool {
        if let context, await asked(context, to: url) { return true }
        guard asksApplication else { return false }
        var next: UIResponder? = responder
        while let here = next {
            if let application = here as? UIApplication {
                return await withCheckedContinuation { continuation in
                    application.open(url, options: [:]) { opened in continuation.resume(returning: opened) }
                }
            }
            next = here.next
        }
        return false
    }

    private static func asked(_ context: NSExtensionContext, to url: URL) async -> Bool {
        await withCheckedContinuation { continuation in
            context.open(url) { opened in continuation.resume(returning: opened) }
        }
    }
}

final class ShareViewController: UIViewController {
    /// Fable D364: at the largest text the card can be taller than a small iPhone, so it scrolls (centred when it fits).
    private let scroll = UIScrollView()
    private let card = UIView()
    private let line = UILabel()
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let button = UIButton(configuration: .borderedProminent())
    private var started = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        card.backgroundColor = .secondarySystemGroupedBackground
        card.layer.cornerRadius = 20
        card.layer.cornerCurve = .continuous
        line.font = .preferredFont(forTextStyle: .body)
        line.adjustsFontForContentSizeCategory = true
        line.numberOfLines = 0
        line.textAlignment = .center
        line.text = ShareLines.working
        button.configuration?.title = ShareLines.done
        button.isHidden = true
        button.addTarget(self, action: #selector(finish), for: .touchUpInside)
        spinner.hidesWhenStopped = true
        line.isHidden = true // Kelly: nothing is shown for the first half second; most shares are done by then
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard let self, self.button.isHidden else { return }
            self.line.isHidden = false
            self.spinner.startAnimating()
            UIAccessibility.post(notification: .layoutChanged, argument: self.line) // Fable D364: VoiceOver hears it
        }
        let stack = UIStackView(arrangedSubviews: [spinner, line, button])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.translatesAutoresizingMaskIntoConstraints = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.alwaysBounceVertical = false
        card.addSubview(stack)
        scroll.addSubview(card)
        view.addSubview(scroll)
        let content = scroll.contentLayoutGuide, frame = scroll.frameLayoutGuide
        let fills = content.heightAnchor.constraint(equalTo: frame.heightAnchor)
        fills.priority = .defaultLow // taller than the screen only when the card is
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            content.widthAnchor.constraint(equalTo: frame.widthAnchor),
            content.heightAnchor.constraint(greaterThanOrEqualTo: frame.heightAnchor),
            fills,
            card.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 320),
            card.leadingAnchor.constraint(greaterThanOrEqualTo: content.leadingAnchor, constant: 24),
            card.topAnchor.constraint(greaterThanOrEqualTo: content.topAnchor, constant: 24),
            content.bottomAnchor.constraint(greaterThanOrEqualTo: card.bottomAnchor, constant: 24),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -24),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -24),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !started else { return }
        started = true
        Task { await take() }
    }

    private func take() async {
        let items = extensionContext?.inputItems.compactMap { $0 as? NSExtensionItem } ?? []
        let providers = items.flatMap { $0.attachments ?? [] }
        guard let inbox = ShareInbox.shared(), let folder = try? inbox.begin() else { return say(ShareLines.failed) }
        let material = await ShareReader.read(providers, into: folder)
        guard !material.isEmpty else {
            inbox.clear()
            return say(ShareLines.nothing)
        }
        guard inbox.commit(material, in: folder) else {
            inbox.clear()
            return say(ShareLines.failed)
        }
        if await ShareOpen.open(ShareInbox.appLink, from: self, context: extensionContext) {
            finish()
        } else {
            say(ShareLines.saved)
        }
    }

    /// The line stays until OK: nothing here goes away by itself.
    private func say(_ text: String) {
        spinner.stopAnimating()
        line.isHidden = false
        line.text = text
        button.isHidden = false
        UIAccessibility.post(notification: .screenChanged, argument: line)
    }

    @objc private func finish() {
        extensionContext?.completeRequest(returningItems: nil)
    }
}
