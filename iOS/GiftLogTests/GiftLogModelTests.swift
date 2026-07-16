import XCTest
import SwiftData
@testable import GiftLog

/// Integration tests for the live model layer: recipient/gift CRUD, the free-tier cap, and the
/// SwiftData → GiftFact bridge feeding insights.
@MainActor
final class GiftLogModelTests: XCTestCase {

    private func memoryModel() -> ModelContainer {
        try! ModelContainer(for: Recipient.self, Gift.self,
                            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    func testAddRecipientAndGiftFlowsIntoFacts() {
        let model = AppModel(container: memoryModel())
        XCTAssertEqual(model.recipientCount, 0)

        let r = model.addRecipient(name: "Mom", relationship: "Family", isPro: true)
        XCTAssertNotNil(r)
        XCTAssertEqual(model.recipientCount, 1)

        model.addGift(to: r!, name: "Cookbook", date: .now,
                      categoryID: GiftCategory.books.id, occasionID: Occasion.birthday.id, note: "")
        model.addGift(to: r!, name: "Novel", date: .now,
                      categoryID: GiftCategory.books.id, occasionID: Occasion.holiday.id, note: "")

        let facts = model.facts(for: r!)
        XCTAssertEqual(facts.count, 2)
        XCTAssertEqual(Insights.topCategory(facts)?.category, .books)
    }

    func testFreeTierCapBlocksSixthRecipient() {
        let model = AppModel(container: memoryModel())
        for i in 0..<AppModel.freeRecipientLimit {
            let added = model.addRecipient(name: "Person \(i)", relationship: "", isPro: false)
            XCTAssertNotNil(added, "free user should add up to the limit")
        }
        XCTAssertEqual(model.recipientCount, AppModel.freeRecipientLimit)
        XCTAssertFalse(model.canAddRecipient(isPro: false))

        // The 6th must be refused for a free user (defense-in-depth past the UI gate).
        let blocked = model.addRecipient(name: "Sixth", relationship: "", isPro: false)
        XCTAssertNil(blocked)
        XCTAssertEqual(model.recipientCount, AppModel.freeRecipientLimit)

        // Pro lifts the cap.
        XCTAssertTrue(model.canAddRecipient(isPro: true))
        let proAdded = model.addRecipient(name: "Sixth", relationship: "", isPro: true)
        XCTAssertNotNil(proAdded)
        XCTAssertEqual(model.recipientCount, AppModel.freeRecipientLimit + 1)
    }

    func testDeleteRecipientCascadesGifts() {
        let model = AppModel(container: memoryModel())
        let r = model.addRecipient(name: "Alex", relationship: "Friend", isPro: true)!
        model.addGift(to: r, name: "Speaker", date: .now,
                      categoryID: GiftCategory.tech.id, occasionID: Occasion.birthday.id, note: "")
        XCTAssertEqual(r.giftList.count, 1)

        model.deleteRecipient(r)
        XCTAssertEqual(model.recipientCount, 0)
        // No gifts should remain in the store after a cascade delete.
        let remaining = (try? model.container.mainContext.fetchCount(FetchDescriptor<Gift>())) ?? -1
        XCTAssertEqual(remaining, 0)
    }

    func testExportCSVHasHeaderAndRows() {
        let model = AppModel(container: memoryModel())
        let r = model.addRecipient(name: "Mom", relationship: "Family", isPro: true)!
        model.addGift(to: r, name: "Cook, Book", date: .now,
                      categoryID: GiftCategory.books.id, occasionID: Occasion.birthday.id, note: "She \"loved\" it")
        let csv = model.exportCSV()
        let lines = csv.split(separator: "\n", omittingEmptySubsequences: false)
        XCTAssertEqual(lines.first, "Recipient,Gift,Date,Category,Occasion,Note")
        XCTAssertTrue(csv.contains("\"Cook, Book\""), "comma field must be quoted")
        XCTAssertTrue(csv.contains("\"She \"\"loved\"\" it\""), "quotes must be doubled")
    }

    func testGiftIdeasDatasetLoads() {
        // The bundled dataset should decode and contain ideas spanning multiple categories.
        XCTAssertFalse(GiftIdeas.all.isEmpty, "bundled gift_ideas.json should load")
        let cats = Set(GiftIdeas.all.map { $0.category })
        XCTAssertGreaterThan(cats.count, 3)
        // Suggestions should avoid already-used categories when possible.
        let used: Set<String> = [GiftCategory.books.id, GiftCategory.tech.id]
        let suggestions = GiftIdeas.suggestions(avoiding: used, limit: 4)
        XCTAssertFalse(suggestions.isEmpty)
        XCTAssertTrue(suggestions.allSatisfy { !used.contains($0.category) })
    }
}
