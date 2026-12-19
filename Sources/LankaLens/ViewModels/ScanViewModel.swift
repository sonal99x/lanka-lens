import UIKit
import CoreLocation
import Observation

/// Drives the Scan screen: runs classification and turns the result into a `Finding`.
@MainActor
@Observable
final class ScanViewModel {
    enum State: Equatable {
        case idle
        case analysing
        case done
        case failed(String)
    }

    private(set) var state: State = .idle
    private(set) var image: UIImage?
    private(set) var predictions: [Prediction] = []

    private let classifier: ImageClassifying

    init(classifier: ImageClassifying = VisionClassifier()) {
        self.classifier = classifier
    }

    var best: Prediction? { predictions.first }

    func analyse(_ image: UIImage) async {
        self.image = image
        predictions = []
        state = .analysing
        do {
            let result = try await classifier.classify(image)
            predictions = result
            state = result.isEmpty ? .failed("Nothing recognised. Try a closer, brighter photo.") : .done
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    /// Builds a persistable Finding from the top prediction, or nil if there is none.
    func makeFinding(at coordinate: CLLocationCoordinate2D) -> Finding? {
        guard let best else { return nil }
        return Finding(
            name: best.label,
            category: FindingCategory.classify(label: best.label),
            confidence: best.confidence,
            coordinate: coordinate,
            imageData: image?.jpegData(compressionQuality: 0.7)
        )
    }

    func reset() {
        image = nil
        predictions = []
        state = .idle
    }
}
