import Foundation

/// Coarse grouping used for filtering and pin colours.
enum FindingCategory: String, CaseIterable, Identifiable {
    case food = "Food"
    case plant = "Plant"
    case other = "Other"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .food: return "fork.knife"
        case .plant: return "leaf.fill"
        case .other: return "sparkle"
        }
    }

    private static let foodWords = [
        "food", "rice", "curry", "bread", "fruit", "banana", "coconut", "mango", "pizza", "soup",
        "noodle", "cake", "vegetable", "dish", "meal", "snack", "drink", "tea", "coffee", "egg",
        "fish", "meat", "chicken", "salad", "sweet", "dessert", "pineapple", "papaya", "lime"
    ]

    private static let plantWords = [
        "plant", "flower", "tree", "leaf", "palm", "orchid", "lotus", "grass", "herb", "shrub",
        "fern", "blossom", "bloom", "rose", "hibiscus", "bamboo", "moss", "cactus", "vine"
    ]

    /// Maps a free-text classifier label to a category. Pure function, easy to unit test.
    static func classify(label: String) -> FindingCategory {
        let text = label.lowercased()
        if foodWords.contains(where: { text.contains($0) }) { return .food }
        if plantWords.contains(where: { text.contains($0) }) { return .plant }
        return .other
    }
}
