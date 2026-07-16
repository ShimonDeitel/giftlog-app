import Foundation
import SwiftData

/// A person you give gifts to. All properties have defaults and there are no unique constraints,
/// so the schema is CloudKit private-DB mirroring compatible. The `gifts` relationship is optional
/// (CloudKit requirement) with a cascade delete rule so removing a recipient removes their gifts.
@Model
final class Recipient {
    var id: UUID = UUID()
    var name: String = ""
    var relationship: String = ""
    var createdAt: Date = Date.now

    @Relationship(deleteRule: .cascade, inverse: \Gift.recipient)
    var gifts: [Gift]? = []

    init(id: UUID = UUID(), name: String = "", relationship: String = "", createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.relationship = relationship
        self.createdAt = createdAt
    }

    /// Non-optional view of the stored gifts.
    var giftList: [Gift] { gifts ?? [] }
}

/// One gift given to a recipient. `categoryID` / `occasionID` are stable string keys into `Catalog`.
@Model
final class Gift {
    var id: UUID = UUID()
    var name: String = ""
    var date: Date = Date.now
    var categoryID: String = GiftCategory.other.id
    var occasionID: String = Occasion.justBecause.id
    var note: String = ""
    var recipient: Recipient?

    init(id: UUID = UUID(), name: String = "", date: Date = .now,
         categoryID: String = GiftCategory.other.id,
         occasionID: String = Occasion.justBecause.id,
         note: String = "", recipient: Recipient? = nil) {
        self.id = id
        self.name = name
        self.date = date
        self.categoryID = categoryID
        self.occasionID = occasionID
        self.note = note
        self.recipient = recipient
    }

    var category: GiftCategory { GiftCategory.byID(categoryID) }
    var occasion: Occasion { Occasion.byID(occasionID) }
}
