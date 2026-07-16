import Foundation

/// One bundled, original gift suggestion tied to a category. Loaded from `gift_ideas.json` at launch.
struct GiftIdea: Identifiable, Equatable, Decodable {
    var category: String
    var text: String
    var id: String { "\(category)|\(text)" }
}

/// Loads and serves the bundled gift-idea dataset. All content is original and family-friendly.
enum GiftIdeas {
    private struct File: Decodable {
        var version: Int
        var ideas: [GiftIdea]
    }

    /// Decoded once, lazily, from the app bundle. Falls back to an empty list if the resource is
    /// missing (so the app never crashes on a packaging mistake).
    static let all: [GiftIdea] = {
        guard let url = Bundle.main.url(forResource: "gift_ideas", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data) else {
            return []
        }
        return file.ideas
    }()

    /// Ideas for a specific category id.
    static func forCategory(_ categoryID: String) -> [GiftIdea] {
        all.filter { $0.category == categoryID }
    }

    /// A small set of fresh suggestions for a recipient that avoid the categories they've already
    /// received most. `usedCategoryIDs` are the categories to de-prioritise.
    static func suggestions(avoiding usedCategoryIDs: Set<String>, limit: Int = 4) -> [GiftIdea] {
        let fresh = all.filter { !usedCategoryIDs.contains($0.category) }
        let pool = fresh.isEmpty ? all : fresh
        return Array(pool.shuffled().prefix(limit))
    }
}
