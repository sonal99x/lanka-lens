import UIKit
import Vision

/// A single label returned by the classifier.
struct Prediction: Identifiable, Equatable {
    let id = UUID()
    let label: String
    let confidence: Double

    static func == (lhs: Prediction, rhs: Prediction) -> Bool {
        lhs.label == rhs.label && lhs.confidence == rhs.confidence
    }
}

enum ClassifierError: LocalizedError {
    case badImage

    var errorDescription: String? { "That image could not be read." }
}

/// Abstraction so the view model can be tested with a fake classifier.
protocol ImageClassifying {
    func classify(_ image: UIImage) async throws -> [Prediction]
}

/// On-device image classification using Apple's Vision framework (`VNClassifyImageRequest`).
/// No network and no image ever leaves the phone.
struct VisionClassifier: ImageClassifying {
    var minimumConfidence: Float = 0.03
    var maxResults = 5

    static let genericLabels: Set<String> = [
        "outdoor", "indoor", "sky", "night sky", "celestial body", "moon", "structure", "material",
        "machine", "people", "adult", "text", "document", "land", "nature", "cloudy", "sunset sunrise",
        "water", "wood", "container", "tableware", "kitchen", "room", "clothing", "baby", "child"
    ]

    /// "night_sky" -> "Night Sky"
    static func clean(_ identifier: String) -> String {
        identifier.replacingOccurrences(of: "_", with: " ").capitalized
    }

    func classify(_ image: UIImage) async throws -> [Prediction] {
        guard let cgImage = image.cgImage else { throw ClassifierError.badImage }
        let orientation = CGImagePropertyOrientation(uiOrientation: image.imageOrientation)
        let minimum = minimumConfidence
        let limit = maxResults

        // Vision is CPU/GPU heavy, so keep it off the main actor.
        return try await Task.detached(priority: .userInitiated) {
            let request = VNClassifyImageRequest()
            #if targetEnvironment(simulator)
            // The simulator has no Neural Engine; force CPU so the request succeeds.
            request.usesCPUOnly = true
            #endif
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
            try handler.perform([request])
            let observations = (request.results ?? []).sorted { $0.confidence > $1.confidence }
            return observations
                .filter { $0.confidence >= minimum }
                .map { (label: Self.clean($0.identifier), confidence: Double($0.confidence)) }
                // Vision's taxonomy contains very broad labels ("Outdoor", "Sky") that say nothing
                // useful about a food or plant photo, so drop them.
                .filter { !VisionClassifier.genericLabels.contains($0.label.lowercased()) }
                .prefix(limit)
                .map { Prediction(label: $0.label, confidence: $0.confidence) }
        }.value
    }
}

extension CGImagePropertyOrientation {
    /// UIImage and EXIF orientation use different raw values, so map them explicitly.
    init(uiOrientation: UIImage.Orientation) {
        switch uiOrientation {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
