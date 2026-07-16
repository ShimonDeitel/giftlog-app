import XCTest
@testable import GiftLog

final class GiftLogTests: XCTestCase {

    // MARK: Helpers

    private let cal = Calendar.current
    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d))!
    }
    private func fact(_ name: String, _ cat: GiftCategory, _ y: Int = 2025) -> GiftFact {
        GiftFact(name: name, date: date(y, 6, 1), categoryID: cat.id, occasionID: Occasion.birthday.id)
    }

    // MARK: Catalog lookups

    func testCatalogIDRoundTrip() {
        XCTAssertEqual(GiftCategory.byID("tech"), GiftCategory.tech)
        XCTAssertEqual(GiftCategory.byID("does-not-exist"), GiftCategory.other)
        XCTAssertEqual(Occasion.byID("wedding"), Occasion.wedding)
        XCTAssertEqual(Occasion.byID("nope"), Occasion.justBecause)
    }

    // MARK: Category counts

    func testCategoryCountsSortedByFrequency() {
        let facts = [
            fact("Novel", .books), fact("Cookbook", .books), fact("Memoir", .books),
            fact("Speaker", .tech), fact("Charger", .tech),
            fact("Candle", .home)
        ]
        let counts = Insights.categoryCounts(facts)
        XCTAssertEqual(counts.count, 3)
        XCTAssertEqual(counts[0].category, .books)
        XCTAssertEqual(counts[0].count, 3)
        XCTAssertEqual(counts[1].category, .tech)
        XCTAssertEqual(counts[1].count, 2)
        XCTAssertEqual(Insights.topCategory(facts)?.category, .books)
        XCTAssertNil(Insights.topCategory([]))
    }

    // MARK: Name normalization & matching

    func testNameNormalizationAndMatch() {
        XCTAssertEqual(Insights.normalize("  The  Great   Gatsby! "), "the great gatsby")
        XCTAssertTrue(Insights.namesMatch("Wireless Speaker", "wireless speaker"))
        XCTAssertTrue(Insights.namesMatch("Coffee Mug.", "coffee mug"))
        XCTAssertFalse(Insights.namesMatch("Coffee Mug", "Tea Cup"))
        // Empty names never match (so a blank draft never warns).
        XCTAssertFalse(Insights.namesMatch("", "anything"))
    }

    // MARK: Duplicate hints (the core "never repeat a gift" logic)

    func testDuplicateHintFlagsExactRepeat() {
        let existing = [fact("Bluetooth Speaker", .tech)]
        let hints = Insights.duplicateHints(existing: existing,
                                            draftName: "bluetooth speaker",
                                            draftCategoryID: GiftCategory.tech.id)
        XCTAssertTrue(hints.contains { $0.kind == .similarName })
    }

    func testDuplicateHintFlagsOverusedCategory() {
        let existing = [fact("A", .books), fact("B", .books), fact("C", .books)]
        let hints = Insights.duplicateHints(existing: existing,
                                            draftName: "A brand new title",
                                            draftCategoryID: GiftCategory.books.id)
        XCTAssertTrue(hints.contains { $0.kind == .repeatedCategory })
    }

    func testNoHintsForFreshGift() {
        let existing = [fact("Novel", .books), fact("Speaker", .tech)]
        let hints = Insights.duplicateHints(existing: existing,
                                            draftName: "A scented candle",
                                            draftCategoryID: GiftCategory.home.id)
        XCTAssertTrue(hints.isEmpty)
    }

    // MARK: Year recap

    func testRecapAggregatesAcrossRecipients() {
        let byRecipient: [String: [GiftFact]] = [
            "mom": [fact("Novel", .books, 2025), fact("Cookbook", .books, 2025),
                    fact("Old gift", .home, 2024)],
            "alex": [fact("Speaker", .tech, 2025)]
        ]
        let recap = Insights.recap(year: 2025, byRecipient: byRecipient)
        XCTAssertEqual(recap.year, 2025)
        XCTAssertEqual(recap.giftCount, 3)          // 2 books + 1 tech in 2025
        XCTAssertEqual(recap.recipientCount, 2)      // both had a 2025 gift
        XCTAssertEqual(recap.topCategory, .books)    // books is the standout
    }

    func testRecapEmptyYear() {
        let byRecipient: [String: [GiftFact]] = ["mom": [fact("Novel", .books, 2024)]]
        let recap = Insights.recap(year: 2030, byRecipient: byRecipient)
        XCTAssertEqual(recap.giftCount, 0)
        XCTAssertEqual(recap.recipientCount, 0)
        XCTAssertNil(recap.topCategory)
    }

    // MARK: CSV export escaping

    func testCSVEscaping() {
        XCTAssertEqual(AppModel.csvEscape("plain"), "plain")
        XCTAssertEqual(AppModel.csvEscape("has,comma"), "\"has,comma\"")
        XCTAssertEqual(AppModel.csvEscape("has \"quote\""), "\"has \"\"quote\"\"\"")
        XCTAssertEqual(AppModel.csvEscape("line\nbreak"), "\"line\nbreak\"")
    }

    // MARK: Store

    @MainActor
    func testStoreStartsLockedAtRightPrice() async {
        let store = Store()
        try? await Task.sleep(for: .seconds(0.3))
        XCTAssertEqual(Store.productID, "giftlog_pro_unlock")
        XCTAssertEqual(store.displayPrice, "$0.99")
        XCTAssertFalse(store.isPro, "Pro must start locked")
    }
}
