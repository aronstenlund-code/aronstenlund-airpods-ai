import SwiftUI

// A117 (D205, Kelly Ke69 `sag/krediter.png`), A131 (D213): the credits, visible. A small capsule on Start ("1,2k
// krediter kvar") opens a sheet with the number, how it is counted and the packs. The numbers come from the server
// (`/drill quota`); nothing is hard-coded here. D351: the server no longer counts in questions, so a quota in questions
// is not shown at all. That more would be used than is
// left is said before the action (Nytt prov, Starta prov, Säg i AirPods), never after.

/// The sheet's rows, made from the server's table.
@MainActor
enum CreditsText {
    /// D351: the server counts in credits; a quota in questions (an old server) is not shown on Start or in the sheet.
    static func shows(_ quota: DrillQuota) -> Bool { quota.isCredits || quota.isUnlimited }

    /// "1,2k krediter kvar" (A131, D213). D351: always in credits.
    static func capsule(_ quota: DrillQuota) -> String {
        if quota.isUnlimited { return String(localized: "Obegränsat") } // A133 (D216): the owner's account
        if quota.hasWeeklyCard { return String(localized: "Veckokort") } // A139 (D222, K94): a subscription
        return CreditText.capsule(quota.left)
    }

    /// The words under the sheet's number. With purchases the credits are not only the month's (Ke73: "krediter kvar").
    static func leftLine(_ quota: DrillQuota, withShop: Bool) -> String {
        let noun = quota.left == 1 ? String(localized: "kredit kvar") : String(localized: "krediter kvar")
        return withShop ? noun : String(localized: "\(noun) den här månaden")
    }
}

/// The capsule on Start. Shown once the month's quota is known.
struct CreditsCapsule: View {
    let model: RepetitionModel
    @State private var showsSheet = false
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    private var reduceMotion: Bool { SayMotion.reduces(systemReduceMotion) }

    var body: some View {
        if let quota = model.quota, CreditsText.shows(quota) {
            let words = CreditsText.capsule(quota)
            Button {
                showsSheet = true
            } label: {
                // A150 (D231): the number rolls in place when it changes; it never jumps.
                Text(verbatim: words).font(.subheadline).monospacedDigit()
                    .contentTransition(SayMotion.number(reduceMotion))
                    .animation(SayMotion.change(reduceMotion), value: words)
            }
            .accessibilityHint("Visar vad som kostar vad")
            .sheet(isPresented: $showsSheet) { CreditsSheet(model: model) }
            // A141 (D224, K98): the welcome credits are asked for once per installation, when Start is first shown.
            .task { await model.shop?.claimWelcome() }
        }
    }
}

/// Ke69, A131: "Krediter": the number big, how it is counted, and the packs.
struct CreditsSheet: View {
    let model: RepetitionModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    private var reduceMotion: Bool { SayMotion.reduces(systemReduceMotion) }

    /// A150 (D231): what makes the sheet's list change: the products that arrive from the App Store, a line after a
    /// purchase, a reward. The rows then make room with a spring that does not overshoot instead of jumping.
    private struct Rows: Hashable {
        var items: [String]
        var note: String?
        var rewards: [Int]
        var asked: Bool
        var weekly: Bool
    }

    private var rows: Rows {
        Rows(items: model.shop?.items.map(\.id) ?? [], note: model.shop?.note, rewards: model.shop?.newRewards ?? [],
             asked: model.shop?.hasAsked ?? false, weekly: model.quota?.hasWeeklyCard ?? false)
    }

    var body: some View {
        NavigationStack {
            List {
                if let quota = model.quota, CreditsText.shows(quota) { // D351: never a quota in questions
                    Section {
                        VStack(spacing: 2) {
                            // A134 (Ke73 §3): with the weekly card the sheet says so, and how much of the week is left.
                            let weekly = quota.hasWeeklyCard && !quota.isUnlimited ? quota.subscription : nil
                            Text(verbatim: quota.isUnlimited ? String(localized: "Obegränsat") : weekly != nil ? ShopText.weeklyTitle
                                 : CreditText.number(quota.left))
                                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                                .monospacedDigit()
                                .contentTransition(SayMotion.number(reduceMotion)) // A150: rolls up after a purchase
                                .animation(SayMotion.change(reduceMotion), value: quota.left)
                            Text(verbatim: quota.isUnlimited ? String(localized: "Det här kontot har ingen gräns")
                                 : weekly.map(ShopText.weekLine)
                                 ?? (quota.isOnlyWelcome ? ShopText.welcomeLine : CreditsText.leftLine(quota, withShop: model.shop != nil)))
                                .foregroundStyle(LumenColor.secondaryText)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 8)
                        .accessibilityElement(children: .combine)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                    }
                    // A134 (D218), A141 (D224): the packs, the weekly card and the invitation.
                    if quota.isCredits, !quota.isUnlimited, let shop = model.shop {
                        ShopSections(model: model, shop: shop, quota: quota)
                    }
                    if quota.isCredits {
                        // A131 (D213, Kelly Ke71): how it is counted, in credits.
                        Section {
                            ForEach(CreditText.rows, id: \.title) { row in
                                LabeledContent(row.title, value: row.value)
                            }
                        } header: {
                            Text("Så räknas det").foregroundStyle(LumenColor.secondaryText) // A148: AA
                        } footer: {
                            Text(verbatim: CreditText.footnote(limit: quota.limit, resetsDay: quota.resetsDay))
                                .foregroundStyle(LumenColor.secondaryText)
                        }
                    }
                }
            }
            .animation(SayMotion.change(reduceMotion), value: rows)
            .contentMargins(.top, 8, for: .scrollContent) // Kelly (review of A134): the number stands right under the title
            .navigationTitle(String(localized: "Krediter"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Klar") { dismiss() } } }
            .task { await model.refreshQuota() }
            .task {
                await model.shop?.load()
                await model.shop?.loadOffer(maxAge: 60) // A161 (D259): the launch week, if it runs
            }
        }
        // A134: with the purchase part the sheet is a whole page.
        .presentationDetents(typeSize.isAccessibilitySize || (model.shop != nil && model.quota?.isCredits == true && model.quota?.isUnlimited != true)
                             ? [.large] : [.fraction(model.quota?.isCredits == true ? 0.72 : 0.64), .large]) // Kelly K3: half the height cut the footnote; the largest text needs it all
    }
}
