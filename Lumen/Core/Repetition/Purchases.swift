import CryptoKit
import DeviceCheck
import Foundation
import Observation
import StoreKit

// A134 (D218, D214) and A141 (D224): credits can be bought. The App Store does the buying (StoreKit 2); the server
// decides what a purchase is worth: the signed transaction goes to `/purchase` (Kevin's K94), which checks Apple's
// signature and fills the wallet. The app never adds credits itself. No key and no price is in the app: the prices
// come from the App Store (`displayPrice`), the product ids stand in one place (`StoreCatalog`).

/// The four products (K94, `store_products` on the server; TILL-ARON #26). The only place their ids stand.
enum StoreCatalog {
    struct Entry: Equatable, Sendable {
        var id: String
        /// The credits of a pack; nil for the weekly card.
        var credits: Int?
    }

    static let weekly = "se.earmind.sub.week"
    static let entries = [Entry(id: "se.earmind.credits.100", credits: 100),
                          Entry(id: "se.earmind.credits.500", credits: 500),
                          Entry(id: "se.earmind.credits.2000", credits: 2000),
                          Entry(id: weekly, credits: nil)]
    static var ids: [String] { entries.map(\.id) }
    /// Ke77 (D224): the pack marked "Bäst värde".
    static let bestValue = "se.earmind.credits.2000"

    /// A161 (D259): the packs' launch twins (`….credits.<n>.launch`): the same credits at the launch price. The
    /// weekly pass has none.
    static func launchIDs(suffix: String) -> [String] {
        entries.filter { $0.credits != nil }.map { $0.id + suffix }
    }

    /// The badge follows the pack, also when its launch twin stands in its place.
    static func isBestValue(_ id: String) -> Bool {
        id == bestValue || id.hasPrefix(bestValue + ".")
    }
}

/// A161 (D259, Kevin's K119): the launch week as the server says it (`GET /purchase` → `launch_offer`, no sign-in):
/// when it starts and ends and how many percent. The server decides, so the week can be started and stopped without
/// a new app; outside the week the answer is null.
struct LaunchOffer: Equatable, Sendable {
    var startsAt: Date
    var endsAt: Date
    var percent: Int
    var productSuffix: String = ".launch"

    func isOn(_ now: Date) -> Bool { now >= startsAt && now < endsAt }

    /// `{"launch_offer": {"starts_at", "ends_at", "percent", "product_suffix"} | null}`. A week that cannot be right
    /// (it ends before it starts, no percent) is no week.
    static func read(_ data: Data) -> LaunchOffer? {
        struct Body: Decodable {
            struct Offer: Decodable {
                var starts_at: String
                var ends_at: String
                var percent: Int
                var product_suffix: String?
            }
            var launch_offer: Offer?
        }
        guard let offer = (try? JSONDecoder().decode(Body.self, from: data))?.launch_offer,
              let start = date(offer.starts_at), let end = date(offer.ends_at),
              end > start, (1...99).contains(offer.percent) else { return nil }
        let suffix = offer.product_suffix.flatMap { $0.isEmpty ? nil : $0 } ?? ".launch"
        return LaunchOffer(startsAt: start, endsAt: end, percent: offer.percent, productSuffix: suffix)
    }

    private static func date(_ text: String) -> Date? {
        let withFraction = ISO8601DateFormatter()
        withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return withFraction.date(from: text) ?? ISO8601DateFormatter().date(from: text)
    }
}

/// A product as the sheet shows it: the App Store's own price text.
struct StoreItem: Equatable, Identifiable, Sendable {
    var id: String
    var displayPrice: String
    var credits: Int?
    /// A161 (D259): the ordinary pack's price, shown struck through while this is its launch twin. nil otherwise.
    var regularPrice: String? = nil
    /// A161 (Deangelo 2026-11-23 20:55): the weekly pass's introductory price in the App Store (the first week), when
    /// the product has one and this Apple account can still get it. nil otherwise, and for the packs.
    var introPrice: String? = nil

    var isWeekly: Bool { credits == nil }
}

/// A purchase the App Store has signed: what the server is given, and the transaction to finish once it has it.
struct StoreReceipt: Equatable, Sendable {
    var jws: String
    var transactionID: UInt64
}

enum StoreOutcome: Equatable, Sendable {
    case bought(StoreReceipt)
    case cancelled
    /// Ask to Buy and the like: nothing is bought yet; it arrives later as an update.
    case pending
}

enum StoreFailure: Error, Equatable {
    case unknownProduct
    case unverified
}

/// The App Store, as the shop needs it (the tests and the screenshots have their own).
@MainActor
protocol StoreFront: AnyObject {
    func items() async -> [StoreItem]
    func buy(_ id: String, account: UUID?) async throws -> StoreOutcome
    /// Told when the server has the purchase; until then the App Store keeps giving it back.
    func finish(_ transactionID: UInt64) async
    /// "Återställ köp": asks the App Store again and gives what this Apple account holds.
    func restore() async throws -> [StoreReceipt]
    /// Purchases that arrive outside a tap on a button (a renewal, Ask to Buy, one bought on another device).
    func listen(_ onReceipt: @escaping @MainActor (StoreReceipt) async -> Void)
    /// A161 (D259): the packs' launch twins that the App Store has, with their own prices. Empty when it has none.
    func launchItems(suffix: String) async -> [StoreItem]
}

extension StoreFront {
    func launchItems(suffix: String) async -> [StoreItem] { [] }
}

/// StoreKit 2.
@MainActor
final class AppStoreFront: StoreFront {
    private var products: [String: Product] = [:]
    private var open: [UInt64: Transaction] = [:]
    private var updates: Task<Void, Never>?

    func items() async -> [StoreItem] {
        let found = (try? await Product.products(for: StoreCatalog.ids)) ?? []
        for product in found { products[product.id] = product }
        // A161: the pass's introductory offer (the launch week's 65 % off the first week), if this account can have it.
        var passIntro: String?
        if let pass = products[StoreCatalog.weekly]?.subscription, let intro = pass.introductoryOffer,
           await pass.isEligibleForIntroOffer {
            passIntro = intro.displayPrice
        }
        return StoreCatalog.entries.compactMap { entry in
            products[entry.id].map {
                StoreItem(id: entry.id, displayPrice: $0.displayPrice, credits: entry.credits,
                          introPrice: entry.credits == nil ? passIntro : nil)
            }
        }
    }

    func launchItems(suffix: String) async -> [StoreItem] {
        let found = (try? await Product.products(for: StoreCatalog.launchIDs(suffix: suffix))) ?? []
        for product in found { products[product.id] = product }
        return StoreCatalog.entries.compactMap { entry in
            guard let credits = entry.credits, let product = products[entry.id + suffix] else { return nil }
            return StoreItem(id: product.id, displayPrice: product.displayPrice, credits: credits)
        }
    }

    func buy(_ id: String, account: UUID?) async throws -> StoreOutcome {
        guard let product = products[id] else { throw StoreFailure.unknownProduct }
        // K94: the purchase is tied to this account, so the server refuses it for another one.
        let options: Set<Product.PurchaseOption> = account.map { [.appAccountToken($0)] } ?? []
        switch try await product.purchase(options: options) {
        case .success(let result):
            guard case .verified(let transaction) = result else { throw StoreFailure.unverified }
            open[transaction.id] = transaction
            return .bought(StoreReceipt(jws: result.jwsRepresentation, transactionID: transaction.id))
        case .pending:
            return .pending
        case .userCancelled:
            return .cancelled
        @unknown default:
            return .cancelled
        }
    }

    func finish(_ transactionID: UInt64) async {
        await open[transactionID]?.finish()
        open[transactionID] = nil
    }

    func restore() async throws -> [StoreReceipt] {
        try await AppStore.sync()
        var receipts: [StoreReceipt] = []
        // What is still owed (a pack the server never got) and what is held now (the weekly card).
        for await result in Transaction.unfinished { keep(result, in: &receipts) }
        for await result in Transaction.currentEntitlements { keep(result, in: &receipts) }
        return receipts
    }

    private func keep(_ result: VerificationResult<Transaction>, in receipts: inout [StoreReceipt]) {
        guard case .verified(let transaction) = result, !receipts.contains(where: { $0.transactionID == transaction.id }) else { return }
        open[transaction.id] = transaction
        receipts.append(StoreReceipt(jws: result.jwsRepresentation, transactionID: transaction.id))
    }

    func listen(_ onReceipt: @escaping @MainActor (StoreReceipt) async -> Void) {
        updates?.cancel()
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                self?.open[transaction.id] = transaction
                await onReceipt(StoreReceipt(jws: result.jwsRepresentation, transactionID: transaction.id))
            }
        }
    }
}

// MARK: - The server (`/purchase`, K94 and K98)

/// What `/purchase` answers for "verify" and "welcome".
struct PurchaseReply: Decodable, Sendable, Equatable {
    var ok: Bool? = nil
    /// "credits" or "subscription".
    var kind: String? = nil
    /// The credits this call added; 0 for a purchase the server already had.
    var added: Int? = nil
    /// "already" or "key_used" when the welcome credits were given before.
    var reason: String? = nil
}

/// K98: `{code, url, app_url}`.
struct InviteLink: Decodable, Sendable, Equatable {
    var code: String
    var url: String
    var app_url: String? = nil
    /// K99: the invitation credits given this month, the month's ceiling in invitations, what one gives, and the
    /// rewards of the last 30 days (newest first).
    var month_rewarded: Int? = nil
    var month_max: Int? = nil
    var invite_credits: Int? = nil
    var rewards: [Reward]? = nil

    struct Reward: Decodable, Sendable, Equatable {
        var credits: Int
        var at: String
    }

    /// The month's ceiling is reached: more invitations give credits next month.
    var monthIsFull: Bool {
        guard let month_rewarded, let month_max, let each = invite_credits, each > 0 else { return false }
        return month_rewarded / each >= month_max
    }

    var shareURL: URL? { URL(string: url) }

    /// `earmind://invite/<code>`: the code of an invitation that was opened.
    static func code(in url: URL) -> String? {
        guard url.scheme == "earmind", url.host() == "invite" else { return nil }
        let code = url.lastPathComponent
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        guard (4...64).contains(code.count), code.unicodeScalars.allSatisfy(allowed.contains) else { return nil }
        return code
    }
}

@MainActor
protocol PurchaseServing: AnyObject {
    func verify(jws: String) async throws(DrillCloudError) -> PurchaseReply
    func attestChallenge() async throws(DrillCloudError) -> String
    func welcome(keyID: String, challenge: String, attestation: String) async throws(DrillCloudError) -> PurchaseReply
    func inviteCode() async throws(DrillCloudError) -> InviteLink
    func claimInvite(_ code: String) async throws(DrillCloudError)
    /// A161 (D259, K119): the launch week, asked without signing in. nil when there is none, or no answer.
    func launchOffer() async -> LaunchOffer?
}

extension PurchaseServing {
    func launchOffer() async -> LaunchOffer? { nil }
}

@MainActor
final class PurchaseClient: PurchaseServing {
    private let config: BackendConfig
    private let auth: SupabaseAuth
    private let http: any HTTPStreaming

    init(config: BackendConfig, auth: SupabaseAuth, http: any HTTPStreaming) {
        self.config = config
        self.auth = auth
        self.http = http
    }

    func verify(jws: String) async throws(DrillCloudError) -> PurchaseReply {
        try await call(["action": "verify", "jws": jws])
    }

    func attestChallenge() async throws(DrillCloudError) -> String {
        struct Reply: Decodable { var challenge: String }
        let reply: Reply = try await call(["action": "attest_challenge"])
        return reply.challenge
    }

    func welcome(keyID: String, challenge: String, attestation: String) async throws(DrillCloudError) -> PurchaseReply {
        try await call(["action": "welcome", "key_id": keyID, "challenge": challenge, "attestation": attestation])
    }

    func inviteCode() async throws(DrillCloudError) -> InviteLink {
        try await call(["action": "invite_code"])
    }

    func claimInvite(_ code: String) async throws(DrillCloudError) {
        let _: PurchaseReply = try await call(["action": "invite_claim", "code": code])
    }

    /// K119: `GET /purchase` needs no account; only the app's public key goes with it.
    func launchOffer() async -> LaunchOffer? {
        var request = URLRequest(url: config.projectURL.appending(path: "functions/v1/purchase"))
        request.httpMethod = "GET"
        request.setValue(config.publishableKey, forHTTPHeaderField: "apikey")
        request.markTestTraffic()
        request.timeoutInterval = 15
        guard let (response, data) = try? await http.data(for: request), response.statusCode == 200 else { return nil }
        return LaunchOffer.read(data)
    }

    private func call<Reply: Decodable>(_ body: [String: String]) async throws(DrillCloudError) -> Reply {
        let action = body["action"] ?? ""
        let response: HTTPURLResponse
        let data: Data
        do {
            let token = try await auth.accessToken()
            var request = URLRequest(url: config.projectURL.appending(path: "functions/v1/purchase"))
            request.httpMethod = "POST"
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue(config.publishableKey, forHTTPHeaderField: "apikey")
            request.markTestTraffic()
            request.markLanguage()
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = 30
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            (response, data) = try await http.data(for: request)
        } catch {
            Log.repetition.error("purchase \(action, privacy: .public): \(error.localizedDescription, privacy: .public)")
            throw .offline(error.localizedDescription)
        }
        guard response.statusCode == 200 else {
            let refusal = DrillCloudClient.refusal(status: response.statusCode, data: data)
            Log.repetition.error("purchase \(action, privacy: .public): HTTP \(response.statusCode, privacy: .public) \(refusal.errorCode, privacy: .public)")
            throw refusal
        }
        do {
            return try JSONDecoder().decode(Reply.self, from: data)
        } catch {
            throw .offline("bad reply")
        }
    }
}

// MARK: - App Attest (K98)

/// Apple's proof that this is the real app on a real iPhone. The welcome credits are given once per proven
/// installation, so scripts and changed apps get none.
protocol DeviceAttesting: Sendable {
    var isSupported: Bool { get }
    func newKey() async throws -> String
    /// The attestation of the key over the server's challenge (clientDataHash = SHA-256 of the challenge's bytes).
    func attest(keyID: String, challenge: String) async throws -> Data
}

struct AppAttest: DeviceAttesting {
    var isSupported: Bool { DCAppAttestService.shared.isSupported }

    func newKey() async throws -> String {
        try await DCAppAttestService.shared.generateKey()
    }

    func attest(keyID: String, challenge: String) async throws -> Data {
        let hash = Data(SHA256.hash(data: Data(challenge.utf8)))
        return try await DCAppAttestService.shared.attestKey(keyID, clientDataHash: hash)
    }
}

// MARK: - The shop

/// What the credits sheet works with: the products, a purchase in progress, and the words when something did not
/// go through. It also asks for the welcome credits once (A141) and hands an opened invitation to the server.
@MainActor
@Observable
final class CreditShop {
    private(set) var items: [StoreItem] = []
    /// The product being bought (its button shows a spinner).
    private(set) var buying: String?
    private(set) var isRestoring = false
    /// What is said under the products after a purchase or a restore that needs words.
    var note: String?
    /// K98: this account's invitation, once asked for.
    private(set) var invite: InviteLink?

    /// The wallet changed on the server: the month's number is read again.
    @ObservationIgnored var onWalletChanged: (@MainActor () async -> Void)?
    /// K94: the signed-in account, so a purchase belongs to it.
    @ObservationIgnored var accountID: (@MainActor () async -> String?)?

    @ObservationIgnored private let front: any StoreFront
    @ObservationIgnored private let server: any PurchaseServing
    @ObservationIgnored private let attest: any DeviceAttesting
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var listens = false
    @ObservationIgnored private var askedWelcome = false

    // Kelly Ke73/Ke77 §5.
    nonisolated static var failedLine: String { String(localized: "Köpet gick inte igenom. Inget har dragits.") }
    nonisolated static var nothingToRestoreLine: String { String(localized: "Det fanns inga köp att hämta.") }
    // Kelly (kop.md §5): the App Store took the purchase but the server could not be told yet.
    nonisolated static var owedLine: String { String(localized: "Köpet är gjort. Krediterna kommer när EarMind har kontakt igen.") }
    nonisolated static var pendingLine: String { String(localized: "Köpet väntar på godkännande. Krediterna kommer när det är godkänt.") }
    nonisolated static var restoreFailedLine: String { String(localized: "Det gick inte att hämta köpen just nu. Försök igen om en stund.") }
    nonisolated static var inviteText: String { String(localized: "Plugga med EarMind. Du får 5 000 krediter att börja med.") }

    static let welcomeDoneKey = "credits.welcomeDone"
    /// Oscar O90 (2026-11-19): a new name, so tries that were used up while the server was not set up (it answered 503
    /// and that counted) are forgotten. From now on only a real no counts.
    static let welcomeTriesKey = "credits.welcomeRefusals"
    static let attestKeyKey = "credits.attestKeyID"
    static let pendingInviteKey = "credits.pendingInvite"
    /// A proof that keeps failing (a build Apple does not attest) is not asked for at every start for ever.
    static let maxWelcomeTries = 3

    init(front: any StoreFront, server: any PurchaseServing, attest: any DeviceAttesting = AppAttest(),
         defaults: UserDefaults = .standard) {
        self.front = front
        self.server = server
        self.attest = attest
        self.defaults = defaults
    }

    var packs: [StoreItem] { packs(now: Date()) }
    var weeklyCard: StoreItem? { items.first(where: \.isWeekly) }

    // MARK: The launch week (A161, D259)

    /// The week as the server said it, and the launch packs the App Store has.
    private(set) var offer: LaunchOffer?
    private(set) var launchItems: [StoreItem] = []
    @ObservationIgnored private var offerAskedAt: Date?
    static let launchSheetDayKey = "launch.sheetDay"

    /// Asks the server whether the launch week runs and, if it does, the App Store for the launch packs.
    /// `maxAge`: an answer newer than this is kept (the home screen asks when the app comes forward).
    func loadOffer(now: Date = Date(), maxAge: TimeInterval = 0) async {
        if let offerAskedAt, maxAge > 0, now >= offerAskedAt, now.timeIntervalSince(offerAskedAt) < maxAge { return }
        offerAskedAt = now
        let found = await server.launchOffer()
        offer = found
        guard let found, found.isOn(now) else {
            launchItems = []
            return
        }
        launchItems = await front.launchItems(suffix: found.productSuffix)
    }

    /// The week, while it runs and the App Store has something at the launch price: a launch pack, or the pass's
    /// introductory price. Nothing is promised before that exists in App Store Connect, and nothing after the week's
    /// last second.
    func activeOffer(now: Date = Date()) -> LaunchOffer? {
        guard let offer, offer.isOn(now) else { return nil }
        return launchItems.isEmpty && weeklyCard?.introPrice == nil ? nil : offer
    }

    /// What the week's offer is on, for the words: the packs, the pass, or both.
    func offerCovers(now: Date = Date()) -> LaunchOfferText.Covers {
        guard let offer, offer.isOn(now) else { return LaunchOfferText.Covers(packs: false, pass: false) }
        return LaunchOfferText.Covers(packs: !launchItems.isEmpty, pass: weeklyCard?.introPrice != nil)
    }

    /// The weekly pass during the week: the same product at its first week's price (the App Store gives that price by
    /// itself to an account that can have it), with the ordinary price to strike through. nil outside the week and
    /// when there is no such price; the pass is then shown as it is.
    func weeklyOffer(now: Date = Date()) -> StoreItem? {
        guard let offer, offer.isOn(now), let card = weeklyCard, let intro = card.introPrice else { return nil }
        return StoreItem(id: card.id, displayPrice: intro, credits: nil, regularPrice: card.displayPrice, introPrice: intro)
    }

    /// The packs as the sheet shows them: during the week each pack's launch twin (its own price, the ordinary one
    /// to strike through), otherwise the ordinary packs as before.
    func packs(now: Date) -> [StoreItem] {
        let ordinary = items.filter { !$0.isWeekly }
        guard let offer = activeOffer(now: now) else { return ordinary }
        return ordinary.map { pack in
            guard let twin = launchItems.first(where: { $0.id == pack.id + offer.productSuffix }) else { return pack }
            return StoreItem(id: twin.id, displayPrice: twin.displayPrice, credits: pack.credits, regularPrice: pack.displayPrice)
        }
    }

    /// The sheet that says the offer when the app is opened: during the week, once a day at most.
    func shouldShowLaunchSheet(now: Date = Date()) -> Bool {
        activeOffer(now: now) != nil && defaults.string(forKey: Self.launchSheetDayKey) != Self.day(now)
    }

    /// The week's last second has passed (the credits sheet waits for it while it is open).
    func launchWeekHasEnded(now: Date = Date()) {
        guard let offer, !offer.isOn(now) else { return }
        self.offer = nil
        launchItems = []
    }

    func launchSheetShown(now: Date = Date()) {
        defaults.set(Self.day(now), forKey: Self.launchSheetDayKey)
    }

    private static func day(_ date: Date) -> String {
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    /// The products from the App Store, and from now on purchases that arrive by themselves.
    func load() async {
        if !listens {
            listens = true
            front.listen { [weak self] receipt in _ = await self?.deliver(receipt) }
        }
        if items.isEmpty {
            items = await front.items()
            hasAsked = true
        }
    }

    /// Toby T48: the App Store has been asked and gave no products (no network, not set up yet, the Simulator). The
    /// sheet then says so instead of showing nothing where the packs would be.
    private(set) var hasAsked = false
    var hasNoProducts: Bool { hasAsked && items.isEmpty }

    /// Asked again from the sheet.
    func reload() async {
        items = await front.items()
        hasAsked = true
    }

    func buy(_ item: StoreItem) async {
        guard buying == nil else { return }
        buying = item.id
        note = nil
        defer { buying = nil }
        do {
            let account = await accountID?().flatMap { UUID(uuidString: $0) }
            switch try await front.buy(item.id, account: account) {
            case .bought(let receipt):
                // The App Store has the purchase. It is only finished when the server has it too; until then the App
                // Store gives it back at the next start, so a paid pack is never lost.
                if await !deliver(receipt) { note = Self.owedLine }
            case .pending:
                note = Self.pendingLine
            case .cancelled:
                break // nothing happened, nothing is said
            }
        } catch {
            Log.repetition.error("Purchase: \(error.localizedDescription, privacy: .public)")
            note = Self.failedLine
        }
    }

    /// "Återställ köp".
    func restore() async {
        guard !isRestoring else { return }
        isRestoring = true
        note = nil
        defer { isRestoring = false }
        // Toby T48: without an Apple account the App Store never answered, and the button span for ever. After a
        // while the sheet says that it did not work. What the App Store gives later is still handed to the server.
        let race = Race()
        let patience = restorePatience
        let (answers, feed) = AsyncStream<[StoreReceipt]?>.makeStream()
        Task {
            let found = try? await front.restore()
            if race.isOpen {
                feed.yield(found)
            } else if let found {
                for receipt in found { await deliver(receipt) } // too late for the button, not for the purchase
            }
        }
        Task {
            try? await Task.sleep(for: patience)
            feed.yield(nil)
        }
        var receipts: [StoreReceipt]?
        for await first in answers {
            receipts = first
            break
        }
        race.isOpen = false
        guard let receipts else {
            note = Self.restoreFailedLine
            return
        }
        var delivered = 0
        for receipt in receipts {
            if await deliver(receipt) { delivered += 1 }
        }
        if receipts.isEmpty { note = Self.nothingToRestoreLine } else if delivered == 0 { note = Self.restoreFailedLine }
    }

    /// How long "Återställ köp" waits for the App Store.
    @ObservationIgnored var restorePatience: Duration = .seconds(15)

    @MainActor private final class Race { var isOpen = true }

    /// Gives the server the signed transaction. True when the server has it (also when it already had it).
    @discardableResult
    func deliver(_ receipt: StoreReceipt) async -> Bool {
        do throws(DrillCloudError) {
            _ = try await server.verify(jws: receipt.jws)
        } catch {
            Log.repetition.error("Purchase verify: \(error.errorCode, privacy: .public)")
            // Kevin (K94): a purchase that belongs to another account (409) has given that account its credits; it is
            // finished here, quietly. Any other no (422, 5xx, no network) may be the server's fault: not finished, so
            // the App Store gives it back and it is tried again.
            if case .refused(let status, _, _) = error, status == 409 {
                await front.finish(receipt.transactionID)
                return true
            }
            return false
        }
        await front.finish(receipt.transactionID)
        await onWalletChanged?()
        return true
    }

    // MARK: Bjud in (K98)

    /// The account's invitation link (the same every time).
    func loadInvite() async {
        guard let link = try? await server.inviteCode() else { return }
        invite = link
        // K99: a reward not seen before is said once ("+2 000 krediter för en inbjudan.").
        let seen = defaults.string(forKey: Self.seenRewardKey) ?? ""
        let fresh = (link.rewards ?? []).filter { $0.at > seen }
        if let newest = fresh.map(\.at).max() {
            defaults.set(newest, forKey: Self.seenRewardKey)
            newRewards = fresh.map(\.credits)
        }
    }

    /// The rewards for invitations that have come since the sheet was last shown (their credits).
    private(set) var newRewards: [Int] = []
    static let seenRewardKey = "credits.seenInviteReward"

    /// `earmind://invite/<code>`: kept until the server has it. It is claimed after the welcome check, since the
    /// server wants a proven installation first.
    func handle(_ url: URL) -> Bool {
        guard let code = InviteLink.code(in: url) else { return false }
        defaults.set(code, forKey: Self.pendingInviteKey)
        Task { await claimWelcome() }
        return true
    }

    // MARK: Välkomstkrediter (K98, A141)

    /// Once per installation: proves the installation to the server (App Attest), which then gives the welcome
    /// credits if this account and this key have had none. Asked at most once per app run, and no more after it has
    /// been answered or has failed three times.
    func claimWelcome() async {
        if !defaults.bool(forKey: Self.welcomeDoneKey), !askedWelcome, attest.isSupported,
           defaults.integer(forKey: Self.welcomeTriesKey) < Self.maxWelcomeTries {
            askedWelcome = true
            await proveInstallation()
        }
        await claimInvite()
    }

    private func proveInstallation() async {
        let keyID: String
        do {
            if let stored = defaults.string(forKey: Self.attestKeyKey) {
                keyID = stored
            } else {
                keyID = try await attest.newKey()
                defaults.set(keyID, forKey: Self.attestKeyKey)
            }
        } catch {
            Log.repetition.info("Welcome: no key (\(error.localizedDescription, privacy: .public))")
            return
        }
        let challenge: String
        do throws(DrillCloudError) {
            challenge = try await server.attestChallenge()
        } catch {
            Log.repetition.info("Welcome: no challenge (\(error.errorCode, privacy: .public))")
            return // the server is not set up yet (503), or no network: asked again at the next start
        }
        let attestation: Data
        do {
            attestation = try await attest.attest(keyID: keyID, challenge: challenge)
        } catch {
            // A key is attested once. One that cannot be (used before, or a build Apple does not attest) is dropped.
            defaults.removeObject(forKey: Self.attestKeyKey)
            defaults.set(defaults.integer(forKey: Self.welcomeTriesKey) + 1, forKey: Self.welcomeTriesKey)
            Log.repetition.info("Welcome: no attestation (\(error.localizedDescription, privacy: .public))")
            return
        }
        do throws(DrillCloudError) {
            let reply = try await server.welcome(keyID: keyID, challenge: challenge, attestation: attestation.base64EncodedString())
            defaults.set(true, forKey: Self.welcomeDoneKey)
            if (reply.added ?? 0) > 0 { await onWalletChanged?() }
        } catch {
            // The key has been used for an attestation now, so the next try needs a new one.
            defaults.removeObject(forKey: Self.attestKeyKey)
            // Oscar O90: a server that is not set up yet (503 `attest_unconfigured`), any other server fault, or no
            // network is not the app's proof failing. It is asked again at the next start, for as long as it takes;
            // three starts before the Team ID was set used to end the welcome credits for good.
            if Self.isANo(error) {
                defaults.set(defaults.integer(forKey: Self.welcomeTriesKey) + 1, forKey: Self.welcomeTriesKey)
            }
            Log.repetition.info("Welcome: refused (\(error.errorCode, privacy: .public))")
        }
    }

    /// Whether the server looked at the proof and said no (a 4xx), which is what the three tries are for.
    static func isANo(_ error: DrillCloudError) -> Bool {
        if case .refused(let status, _, _) = error { return (400..<500).contains(status) }
        return false
    }

    private func claimInvite() async {
        guard defaults.bool(forKey: Self.welcomeDoneKey), let code = defaults.string(forKey: Self.pendingInviteKey) else { return }
        do throws(DrillCloudError) {
            try await server.claimInvite(code)
            defaults.removeObject(forKey: Self.pendingInviteKey)
        } catch {
            // A no that will stay a no (not found, one's own, already invited) is not asked again.
            if case .refused(let status, _, _) = error, status == 404 || status == 409 {
                defaults.removeObject(forKey: Self.pendingInviteKey)
            }
            Log.repetition.info("Invite: \(error.errorCode, privacy: .public)")
        }
    }
}

/// Ke73/Ke77: the words of the purchase part of the credits sheet.
enum ShopText {
    static var bestValue: String { String(localized: "Bäst värde") }
    // Toby T48 (his words; Kelly reviews).
    static var noProducts: String { String(localized: "Paketen kunde inte hämtas från App Store just nu.") }
    static var tryAgain: String { String(localized: "Försök igen") }
    /// 1.1 nästa, point 34: says how many questions the number is for (Nytt prov's own standard).
    static var examLine: String {
        String(localized: "Ett prov med \(Drill.defaultQuestionCount) frågor ≈ \(CreditText.number(creditsPerExam)) krediter.")
    }
    /// What a question with its long answer costs in characters of sound: 5 882 for 12 questions, measured on the
    /// real server (Oscar O90, D239); K110 measured 404–548 per question. The server's own estimate before an exam is
    /// an upper bound (642 at 90 words, `ExamRoom`), so it is not what an exam usually costs.
    static let creditsPerQuestion = 490
    /// An exam as Nytt prov suggests it, to the nearest thousand.
    static let creditsPerExam = (Drill.defaultQuestionCount * creditsPerQuestion + 500) / 1000 * 1000
    static var weeklyTitle: String { String(localized: "Veckokort") }
    static var inviteTitle: String { String(localized: "Få 2 000 krediter") }
    static var inviteLine: String { String(localized: "när en kompis har spelat sin första text") }
    static var inviteFullLine: String { String(localized: "Du har bjudit in 10 i månaden. Fler ger krediter nästa månad.") }
    static var welcomeLine: String { String(localized: "välkomstkrediter") }
    /// Ke77 §1c, without a name (the accounts are anonymous): "+2 000 krediter för en inbjudan."
    static func rewardLine(_ credits: Int) -> String { String(localized: "+\(CreditText.number(credits)) krediter för en inbjudan.") }
    static var inviteButton: String { String(localized: "Bjud in") }
    static var refill: String { String(localized: "Fyll på") }
    static var included: String { String(localized: "Ingår") }
    static var weekIsOut: String { String(localized: "Veckans tak är nått") }
    static var manage: String { String(localized: "Hantera veckokortet") }
    static let termsURL = URL(string: "https://earmind.vercel.app/villkor")
    static let privacyURL = URL(string: "https://earmind.vercel.app/integritet")

    /// "100 krediter", "2 000 krediter".
    static func pack(_ credits: Int) -> String { String(localized: "\(CreditText.number(credits)) krediter") }

    /// "79 kr i veckan · cirka 3 prov" (the week's ceiling over an exam's credits).
    static func weeklyLine(price: String, weekLimit: Int?) -> String {
        let exams = (weekLimit ?? 20_000) / creditsPerExam
        return exams > 0 ? String(localized: "\(price) i veckan · cirka \(exams) prov") : String(localized: "\(price) i veckan")
    }

    /// A161: "Första veckan 27,65 kr, sedan 79,00 kr i veckan" (the pass during the launch week).
    static func weeklyIntroLine(intro: String, regular: String) -> String {
        String(localized: "Första veckan \(intro), sedan \(regular) i veckan")
    }

    /// 3.1.2 with an introductory price: what the first week costs, and what it costs after that.
    static func terms(price: String, intro: String?) -> String {
        guard let intro else { return terms(price: price) }
        return String(localized: "Första veckan kostar \(intro). Sedan kostar veckokortet \(price) i veckan och förnyas automatiskt tills du säger upp det, senast 24 timmar före nästa vecka. ")
            + String(localized: "Säg upp i Inställningar › ditt namn › Prenumerationer.")
    }

    /// Apple's guideline 3.1.2: what the subscription costs, that it renews, and how it is ended.
    static func terms(price: String) -> String {
        String(localized: "Veckokortet kostar \(price) i veckan och förnyas automatiskt tills du säger upp det, senast 24 timmar före nästa vecka. ")
            + String(localized: "Säg upp i Inställningar › ditt namn › Prenumerationer.")
    }

    /// "24 nov" from the server's "2026-11-24T10:00:00.000Z".
    static func day(_ iso: String?) -> String? {
        guard let iso else { return nil }
        let withFraction = ISO8601DateFormatter()
        withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = withFraction.date(from: iso) ?? ISO8601DateFormatter().date(from: iso) else { return nil }
        let formatter = DateFormatter()
        let language = AppLanguage.current
        formatter.locale = language == .sv ? Locale(identifier: "sv_SE") : language.locale
        formatter.timeZone = TimeZone(identifier: "Europe/Stockholm")
        if language == .sv {
            formatter.dateFormat = "d MMM"
        } else {
            formatter.setLocalizedDateFormatFromTemplate("dMMM") // A157: "Nov 24" in English
        }
        return formatter.string(from: date).replacingOccurrences(of: ".", with: "")
    }

    /// "till 24 nov · 16 200 av 20 000 krediter kvar i veckan".
    static func weekLine(_ subscription: DrillQuota.Subscription) -> String {
        var parts: [String] = []
        if let day = day(subscription.until) { parts.append(String(localized: "till \(day)")) }
        if let limit = subscription.week_limit {
            let left = max(0, limit - (subscription.week_used ?? 0))
            parts.append(String(localized: "\(CreditText.number(left)) av \(CreditText.number(limit)) krediter kvar i veckan"))
        }
        return parts.joined(separator: " · ")
    }

    /// "Förnyas automatiskt den 24 nov för 79 kr."
    static func renews(_ subscription: DrillQuota.Subscription, price: String?) -> String? {
        guard let day = day(subscription.until) else { return nil }
        return price.map { String(localized: "Förnyas automatiskt den \(day) för \($0).") } ?? String(localized: "Förnyas automatiskt den \(day).")
    }

    /// K94: the week's characters are used up (the month's and the bought credits may still cover a text).
    static func weekIsOut(_ subscription: DrillQuota.Subscription?) -> Bool {
        guard let subscription, subscription.active == true, let limit = subscription.week_limit else { return false }
        return (subscription.week_used ?? 0) >= limit
    }
}
