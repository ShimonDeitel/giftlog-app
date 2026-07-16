import Foundation

/// A gift category. Backed by a stable string `id` so it survives storage and CloudKit mirroring.
/// `iconName` is an SF Symbol — no emoji anywhere in the app.
struct GiftCategory: Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    let iconName: String

    var displayName: String { name }
}

extension GiftCategory {
    static let books      = GiftCategory(id: "books",      name: "Books",          iconName: "book.closed.fill")
    static let clothing   = GiftCategory(id: "clothing",   name: "Clothing",       iconName: "tshirt.fill")
    static let tech       = GiftCategory(id: "tech",       name: "Tech",           iconName: "desktopcomputer")
    static let jewelry    = GiftCategory(id: "jewelry",    name: "Jewelry",        iconName: "sparkles")
    static let home       = GiftCategory(id: "home",       name: "Home",           iconName: "house.fill")
    static let food       = GiftCategory(id: "food",       name: "Food & Drink",   iconName: "fork.knife")
    static let beauty     = GiftCategory(id: "beauty",     name: "Beauty",         iconName: "drop.fill")
    static let toys       = GiftCategory(id: "toys",       name: "Toys & Games",   iconName: "gamecontroller.fill")
    static let experience = GiftCategory(id: "experience", name: "Experience",     iconName: "ticket.fill")
    static let hobby      = GiftCategory(id: "hobby",      name: "Hobby",          iconName: "paintpalette.fill")
    static let money      = GiftCategory(id: "money",      name: "Gift Card",      iconName: "creditcard.fill")
    static let other      = GiftCategory(id: "other",      name: "Other",          iconName: "gift.fill")

    /// Display order used everywhere a category list is shown.
    static let all: [GiftCategory] = [
        books, clothing, tech, jewelry, home, food,
        beauty, toys, experience, hobby, money, other
    ]

    static func byID(_ id: String) -> GiftCategory {
        all.first { $0.id == id } ?? .other
    }
}

/// A gifting occasion. Same stable-id design as categories.
struct Occasion: Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    let iconName: String
}

extension Occasion {
    static let birthday    = Occasion(id: "birthday",    name: "Birthday",      iconName: "balloon.fill")
    static let holiday     = Occasion(id: "holiday",     name: "Holiday",       iconName: "snowflake")
    static let anniversary = Occasion(id: "anniversary", name: "Anniversary",   iconName: "heart.fill")
    static let wedding     = Occasion(id: "wedding",     name: "Wedding",       iconName: "bell.fill")
    static let graduation  = Occasion(id: "graduation",  name: "Graduation",    iconName: "graduationcap.fill")
    static let newBaby     = Occasion(id: "newBaby",     name: "New Baby",      iconName: "figure.and.child.holdinghands")
    static let housewarm   = Occasion(id: "housewarm",   name: "Housewarming",  iconName: "house.fill")
    static let thankYou    = Occasion(id: "thankYou",    name: "Thank You",     iconName: "hands.clap.fill")
    static let justBecause = Occasion(id: "justBecause", name: "Just Because",  iconName: "star.fill")

    static let all: [Occasion] = [
        birthday, holiday, anniversary, wedding, graduation,
        newBaby, housewarm, thankYou, justBecause
    ]

    static func byID(_ id: String) -> Occasion {
        all.first { $0.id == id } ?? .justBecause
    }
}
