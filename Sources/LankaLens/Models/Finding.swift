import Foundation
import SwiftData
import CoreLocation

/// One identified item saved by the user. Persisted with SwiftData.
@Model
final class Finding {
    var name: String
    var categoryRaw: String
    var confidence: Double
    var latitude: Double
    var longitude: Double
    var date: Date
    var isFavourite: Bool
    /// Large binary data is kept outside the SQLite store to keep queries fast.
    @Attribute(.externalStorage) var imageData: Data?

    init(name: String,
         category: FindingCategory,
         confidence: Double,
         coordinate: CLLocationCoordinate2D,
         date: Date = .now,
         isFavourite: Bool = false,
         imageData: Data? = nil) {
        self.name = name
        self.categoryRaw = category.rawValue
        self.confidence = confidence
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
        self.date = date
        self.isFavourite = isFavourite
        self.imageData = imageData
    }

    var category: FindingCategory {
        FindingCategory(rawValue: categoryRaw) ?? .other
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
