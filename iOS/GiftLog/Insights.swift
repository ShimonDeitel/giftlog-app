import Foundation

/// A pure, storage-free snapshot of a single gift, used by all insight math so the logic is
/// trivially testable without SwiftData.
struct GiftFact: Equatable {
    var name: String
    var date: Date
    var categoryID: String
    var occasionID: String
}

/// One row of the "what you've given by category" breakdown.
struct CategoryCount: Identifiable, Equatable {
    var category: GiftCategory
    var count: Int
    var id: String { category.id }
}

/// A possible-duplicate warning surfaced while brainstorming.
struct DuplicateHint: Identifiable, Equatable {
    var id: String { kind.rawValue }
    enum Kind: String { case repeatedCategory, similarName }
    var kind: Kind
    var message: String
}

/// Pure gifting analytics. No I/O, no SwiftData, no Foundation date assumptions beyond `Calendar`.
enum Insights {

    /// Count of gifts per category, highest first, ties broken by catalog order.
    static func categoryCounts(_ facts: [GiftFact]) -> [CategoryCount] {
        var counts: [String: Int] = [:]
        for f in facts { counts[f.categoryID, default: 0] += 1 }
        return GiftCategory.all
            .compactMap { cat in
                let c = counts[cat.id] ?? 0
                return c > 0 ? CategoryCount(category: cat, count: c) : nil
            }
            .sorted { $0.count > $1.count }
    }

    /// The category this person has been given most often (their "go-to" risk), if any.
    static func topCategory(_ facts: [GiftFact]) -> CategoryCount? {
        categoryCounts(facts).first
    }

    /// Normalises a gift name for fuzzy duplicate comparison: lowercased, trimmed, punctuation
    /// stripped, internal whitespace collapsed.
    static func normalize(_ name: String) -> String {
        let lowered = name.lowercased()
        let kept = lowered.unicodeScalars.filter {
            CharacterSet.alphanumerics.contains($0) || $0 == " "
        }
        let collapsed = String(String.UnicodeScalarView(kept))
            .split(separator: " ")
            .joined(separator: " ")
        return collapsed.trimmingCharacters(in: .whitespaces)
    }

    /// True when two gift names are "the same gift" for duplicate-avoidance purposes.
    static func namesMatch(_ a: String, _ b: String) -> Bool {
        let na = normalize(a), nb = normalize(b)
        guard !na.isEmpty, !nb.isEmpty else { return false }
        return na == nb
    }

    /// Given the gifts already logged for a person and a draft gift being considered, surface
    /// up to two hints: an exact-name repeat, and an over-used category.
    /// `categoryThreshold` is how many prior gifts in a category before we flag it as a pattern.
    static func duplicateHints(existing: [GiftFact],
                               draftName: String,
                               draftCategoryID: String,
                               categoryThreshold: Int = 3) -> [DuplicateHint] {
        var hints: [DuplicateHint] = []

        if !normalize(draftName).isEmpty,
           existing.contains(where: { namesMatch($0.name, draftName) }) {
            hints.append(DuplicateHint(
                kind: .similarName,
                message: "You've already given this exact gift before."))
        }

        let sameCat = existing.filter { $0.categoryID == draftCategoryID }.count
        if sameCat >= categoryThreshold {
            let cat = GiftCategory.byID(draftCategoryID)
            hints.append(DuplicateHint(
                kind: .repeatedCategory,
                message: "That's \(sameCat) \(cat.name.lowercased()) gifts already — maybe try something new."))
        }

        return hints
    }

    /// Facts for a given calendar year, used by the year-end recap.
    static func factsInYear(_ facts: [GiftFact], year: Int, calendar: Calendar = .current) -> [GiftFact] {
        facts.filter { calendar.component(.year, from: $0.date) == year }
    }

    /// A compact recap for a year: totals plus the standout category.
    struct Recap: Equatable {
        var year: Int
        var giftCount: Int
        var recipientCount: Int
        var topCategory: GiftCategory?
    }

    /// Build a recap from per-recipient facts. `byRecipient` maps a recipient key to their facts.
    static func recap(year: Int,
                      byRecipient: [String: [GiftFact]],
                      calendar: Calendar = .current) -> Recap {
        var giftCount = 0
        var recipientsWithGifts = 0
        var pooled: [GiftFact] = []
        for (_, facts) in byRecipient {
            let inYear = factsInYear(facts, year: year, calendar: calendar)
            if !inYear.isEmpty { recipientsWithGifts += 1 }
            giftCount += inYear.count
            pooled.append(contentsOf: inYear)
        }
        return Recap(year: year,
                     giftCount: giftCount,
                     recipientCount: recipientsWithGifts,
                     topCategory: topCategory(pooled)?.category)
    }
}
