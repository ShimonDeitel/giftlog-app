import Foundation
import SwiftData
import SwiftUI

/// App state: owns the SwiftData store, performs recipient/gift CRUD, derives insights, and
/// enforces the free-tier recipient cap (Pro removes it). Insights are always derived from the
/// stored gifts — never stored as truth.
@MainActor
final class AppModel: ObservableObject {
    let container: ModelContainer
    weak var store: Store?

    /// Free users can keep up to this many recipients. Pro removes the cap.
    static let freeRecipientLimit = 5

    @Published private(set) var recipientCount = 0

    init(container: ModelContainer) {
        self.container = container
        #if DEBUG
        seedIfRequested()
        #endif
        refresh()
    }

    // MARK: Container (local-only; data lives on the device)

    static func makeContainer() -> ModelContainer {
        let schema = Schema([Recipient.self, Gift.self])
        let local = ModelConfiguration(schema: schema)
        if let c = try? ModelContainer(for: schema, configurations: local) { return c }
        // Last resort so the app never crashes on launch.
        let mem = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try! ModelContainer(for: schema, configurations: mem)
    }

    // MARK: Derived gating

    var isPro: Bool { store?.isPro ?? false }

    /// Whether the user is allowed to add another recipient right now.
    func canAddRecipient(isPro: Bool) -> Bool {
        isPro || recipientCount < Self.freeRecipientLimit
    }

    // MARK: Recipients

    func allRecipients() -> [Recipient] {
        let d = FetchDescriptor<Recipient>(sortBy: [SortDescriptor(\.name, order: .forward)])
        return (try? container.mainContext.fetch(d)) ?? []
    }

    /// Adds a recipient if allowed by the current tier. Returns the new recipient, or nil if the
    /// free cap is reached (defense-in-depth past the UI gate).
    @discardableResult
    func addRecipient(name: String, relationship: String, isPro: Bool) -> Recipient? {
        guard canAddRecipient(isPro: isPro) else { return nil }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let r = Recipient(name: trimmed.isEmpty ? "Someone" : trimmed,
                          relationship: relationship.trimmingCharacters(in: .whitespacesAndNewlines))
        let ctx = container.mainContext
        ctx.insert(r)
        try? ctx.save()
        refresh()
        return r
    }

    func updateRecipient(_ recipient: Recipient, name: String, relationship: String) {
        recipient.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        recipient.relationship = relationship.trimmingCharacters(in: .whitespacesAndNewlines)
        try? container.mainContext.save()
        refresh()
    }

    func deleteRecipient(_ recipient: Recipient) {
        container.mainContext.delete(recipient)
        try? container.mainContext.save()
        refresh()
    }

    // MARK: Gifts

    @discardableResult
    func addGift(to recipient: Recipient, name: String, date: Date,
                 categoryID: String, occasionID: String, note: String) -> Gift {
        let gift = Gift(name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                        date: date, categoryID: categoryID, occasionID: occasionID,
                        note: note.trimmingCharacters(in: .whitespacesAndNewlines),
                        recipient: recipient)
        let ctx = container.mainContext
        ctx.insert(gift)
        try? ctx.save()
        refresh()
        return gift
    }

    func deleteGift(_ gift: Gift) {
        container.mainContext.delete(gift)
        try? container.mainContext.save()
        refresh()
    }

    // MARK: Insight helpers (bridge SwiftData → pure GiftFact)

    func facts(for recipient: Recipient) -> [GiftFact] {
        recipient.giftList.map {
            GiftFact(name: $0.name, date: $0.date, categoryID: $0.categoryID, occasionID: $0.occasionID)
        }
    }

    func factsByRecipient() -> [String: [GiftFact]] {
        var result: [String: [GiftFact]] = [:]
        for r in allRecipients() {
            result[r.id.uuidString] = facts(for: r)
        }
        return result
    }

    /// Year-end recap across all recipients.
    func recap(year: Int) -> Insights.Recap {
        Insights.recap(year: year, byRecipient: factsByRecipient())
    }

    /// Years that actually have at least one gift, most recent first.
    func yearsWithGifts() -> [Int] {
        let cal = Calendar.current
        var years = Set<Int>()
        for r in allRecipients() {
            for g in r.giftList { years.insert(cal.component(.year, from: g.date)) }
        }
        return years.sorted(by: >)
    }

    // MARK: Export (Pro)

    /// A CSV of every gift. Header + one row per gift. Fields are quoted/escaped.
    func exportCSV() -> String {
        var rows = ["Recipient,Gift,Date,Category,Occasion,Note"]
        let df = ISO8601DateFormatter()
        df.formatOptions = [.withFullDate]
        for r in allRecipients().sorted(by: { $0.name < $1.name }) {
            for g in r.giftList.sorted(by: { $0.date > $1.date }) {
                let cells = [r.name, g.name, df.string(from: g.date),
                             g.category.name, g.occasion.name, g.note]
                rows.append(cells.map(Self.csvEscape).joined(separator: ","))
            }
        }
        return rows.joined(separator: "\n")
    }

    nonisolated static func csvEscape(_ field: String) -> String {
        if field.contains(",") || field.contains("\"") || field.contains("\n") {
            return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return field
    }

    // MARK: State refresh

    func refresh() {
        recipientCount = (try? container.mainContext.fetchCount(FetchDescriptor<Recipient>())) ?? 0
    }

    /// Erase all on-device data (used by Delete Account).
    func deleteAllData() {
        let ctx = container.mainContext
        try? ctx.delete(model: Gift.self)
        try? ctx.delete(model: Recipient.self)
        try? ctx.save()
        Reminders.cancelAll()
        refresh()
    }

    // MARK: DEBUG seeding (compiled out of Release)

    #if DEBUG
    private func seedIfRequested() {
        let env = ProcessInfo.processInfo.environment
        guard env["GIFTLOG_SEED"] == "1" else { return }
        let ctx = container.mainContext
        let existing = (try? ctx.fetchCount(FetchDescriptor<Recipient>())) ?? 0
        guard existing == 0 else { return }

        let cal = Calendar.current
        func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
            cal.date(from: DateComponents(year: y, month: m, day: d)) ?? .now
        }

        let mom = Recipient(name: "Mom", relationship: "Family")
        let alex = Recipient(name: "Alex", relationship: "Friend")
        ctx.insert(mom); ctx.insert(alex)

        ctx.insert(Gift(name: "Mystery novel", date: date(2024, 12, 24),
                        categoryID: GiftCategory.books.id, occasionID: Occasion.holiday.id,
                        note: "She loved it.", recipient: mom))
        ctx.insert(Gift(name: "Cookbook", date: date(2025, 5, 10),
                        categoryID: GiftCategory.books.id, occasionID: Occasion.birthday.id,
                        note: "", recipient: mom))
        ctx.insert(Gift(name: "Garden seeds", date: date(2025, 3, 2),
                        categoryID: GiftCategory.hobby.id, occasionID: Occasion.justBecause.id,
                        note: "", recipient: mom))
        ctx.insert(Gift(name: "Bluetooth speaker", date: date(2025, 1, 15),
                        categoryID: GiftCategory.tech.id, occasionID: Occasion.birthday.id,
                        note: "Concert season.", recipient: alex))
        try? ctx.save()
    }
    #endif
}
