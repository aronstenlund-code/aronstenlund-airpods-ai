import UIKit

// D340 (2): "Spela i EarMind" in the share sheet. Nothing to choose here (Kelly, genomgang-1-1.md): what was shared
// is put in the app group's inbox and EarMind opens on Start, where the Säg field takes it with Spela on top.
// Nothing is sent anywhere from here, and no sound is made: that happens in the app, when Spela is pressed.

/// The few lines this screen can say, in the language chosen in the app (D253; the choice is in the app group).
enum ShareLines {
    static var swedish: Bool { AppLanguage.current == .sv }
    static var working: String { swedish ? "Lägger det i EarMind …" : "Putting it in EarMind …" }
    /// The app did not come up by itself: the share waits in it.
    static var saved: String { swedish ? "Sparat. Öppna EarMind och tryck Spela." : "Saved. Open EarMind and tap Play." }
    static var nothing: String { swedish ? "Det här går inte att läsa upp i EarMind." : "EarMind can't read this aloud." }
    static var failed: String { swedish ? "Det gick inte att lägga det i EarMind." : "It couldn't be put in EarMind." }
    static var done: String { "OK" }
}

/// How the app is brought up from here.
@MainActor
enum ShareOpen {
    /// Apple documents `NSExtensionContext.open` for widgets only; from a share sheet it answers no. The way that
    /// does work there (asking the application object found through the responder chain) is a public call used
    /// from a place Apple does not promise it for, so it is one switch (the report's question to Aron, D340).
    static let asksApplication = true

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
        spinner.startAnimating()
        let stack = UIStackView(arrangedSubviews: [spinner, line, button])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        view.addSubview(card)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 320),
            card.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            card.topAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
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
        spinner.isHidden = true
        line.text = text
        button.isHidden = false
        UIAccessibility.post(notification: .screenChanged, argument: line)
    }

    @objc private func finish() {
        extensionContext?.completeRequest(returningItems: nil)
    }
}
