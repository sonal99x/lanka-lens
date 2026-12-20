import UIKit

/// Stand-in classifier used ONLY when the app is launched with `-demoClassifier`.
///
/// Why it exists: Vision does not give meaningful results on the virtualised iOS simulators
/// used by GitHub Actions (no GPU / Neural Engine; every photo comes back as "sky"), so the
/// recorded demo video could not show a real recognition. In this mode the UI shows a visible
/// "Demo mode" notice. Real devices and normal launches always use `VisionClassifier`.
struct DemoClassifier: ImageClassifying {
    func classify(_ image: UIImage) async throws -> [Prediction] {
        try? await Task.sleep(for: .seconds(1.2)) // mimic real inference latency
        return [
            Prediction(label: "Banana", confidence: 0.94),
            Prediction(label: "Fruit", confidence: 0.88),
            Prediction(label: "Produce", confidence: 0.71)
        ]
    }
}

enum ClassifierFactory {
    static var isDemoMode: Bool { CommandLine.arguments.contains("-demoClassifier") }

    static func make() -> ImageClassifying {
        isDemoMode ? DemoClassifier() : VisionClassifier()
    }
}
