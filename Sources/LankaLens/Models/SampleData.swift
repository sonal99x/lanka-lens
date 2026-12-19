import Foundation
import SwiftData
import CoreLocation

/// Seed data used by UI tests and the recorded demo (`-uiTesting` launch argument).
enum SampleData {
    static func seed(into context: ModelContext) {
        let items: [(String, FindingCategory, Double, Double, Double, Bool)] = [
            ("Kottu Roti", .food, 0.91, 6.9344, 79.8428, true),
            ("Coconut", .food, 0.87, 7.2906, 80.6337, false),
            ("Lotus", .plant, 0.82, 6.9271, 79.8612, false),
            ("Hibiscus", .plant, 0.78, 6.0535, 80.2210, false)
        ]
        for (index, item) in items.enumerated() {
            let date = Date().addingTimeInterval(Double(-index) * 86_400)
            context.insert(Finding(
                name: item.0,
                category: item.1,
                confidence: item.2,
                coordinate: CLLocationCoordinate2D(latitude: item.3, longitude: item.4),
                date: date,
                isFavourite: item.5
            ))
        }
        try? context.save()
    }
}
