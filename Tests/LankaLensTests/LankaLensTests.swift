import XCTest
import SwiftData
import CoreLocation
import UIKit
import Vision
@testable import LankaLens

/// Fake classifier so view-model logic can be tested without running Vision.
private struct MockClassifier: ImageClassifying {
    var result: [Prediction] = []
    var error: Error?

    func classify(_ image: UIImage) async throws -> [Prediction] {
        if let error { throw error }
        return result
    }
}

private func makeImage() -> UIImage {
    UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
        UIColor.green.setFill()
        context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
    }
}

final class FindingCategoryTests: XCTestCase {
    func testFoodLabelsMapToFood() {
        XCTAssertEqual(FindingCategory.classify(label: "Banana"), .food)
        XCTAssertEqual(FindingCategory.classify(label: "Rice Dish"), .food)
    }

    func testPlantLabelsMapToPlant() {
        XCTAssertEqual(FindingCategory.classify(label: "Lotus"), .plant)
        XCTAssertEqual(FindingCategory.classify(label: "Palm Tree"), .plant)
    }

    func testUnknownLabelsMapToOther() {
        XCTAssertEqual(FindingCategory.classify(label: "Bicycle"), .other)
    }

    func testClassificationIsCaseInsensitive() {
        XCTAssertEqual(FindingCategory.classify(label: "COCONUT"), .food)
    }
}

@MainActor
final class ScanViewModelTests: XCTestCase {
    func testSuccessfulAnalysisMovesToDone() async {
        let predictions = [Prediction(label: "Banana", confidence: 0.9),
                           Prediction(label: "Fruit", confidence: 0.5)]
        let vm = ScanViewModel(classifier: MockClassifier(result: predictions))

        await vm.analyse(makeImage())

        XCTAssertEqual(vm.state, .done)
        XCTAssertEqual(vm.best?.label, "Banana")
        XCTAssertEqual(vm.predictions.count, 2)
    }

    func testEmptyResultFails() async {
        let vm = ScanViewModel(classifier: MockClassifier(result: []))
        await vm.analyse(makeImage())
        if case .failed = vm.state {} else { XCTFail("Expected failed state, got \(vm.state)") }
    }

    func testClassifierErrorFails() async {
        let vm = ScanViewModel(classifier: MockClassifier(error: ClassifierError.badImage))
        await vm.analyse(makeImage())
        XCTAssertEqual(vm.state, .failed(ClassifierError.badImage.localizedDescription))
    }

    func testMakeFindingUsesTopPredictionAndCoordinate() async throws {
        let vm = ScanViewModel(classifier: MockClassifier(result: [Prediction(label: "Lotus", confidence: 0.8)]))
        await vm.analyse(makeImage())
        let coordinate = CLLocationCoordinate2D(latitude: 7.0, longitude: 80.0)

        let finding = try XCTUnwrap(vm.makeFinding(at: coordinate))

        XCTAssertEqual(finding.name, "Lotus")
        XCTAssertEqual(finding.category, .plant)
        XCTAssertEqual(finding.latitude, 7.0)
        XCTAssertEqual(finding.longitude, 80.0)
        XCTAssertNotNil(finding.imageData)
    }

    func testMakeFindingIsNilBeforeAnalysis() {
        let vm = ScanViewModel(classifier: MockClassifier())
        XCTAssertNil(vm.makeFinding(at: LocationProvider.colombo))
    }

    func testResetClearsState() async {
        let vm = ScanViewModel(classifier: MockClassifier(result: [Prediction(label: "Banana", confidence: 0.9)]))
        await vm.analyse(makeImage())
        vm.reset()
        XCTAssertEqual(vm.state, .idle)
        XCTAssertNil(vm.image)
        XCTAssertTrue(vm.predictions.isEmpty)
    }
}

@MainActor
final class PersistenceTests: XCTestCase {
    func testSeedAndFetchRoundTrip() throws {
        let container = try ModelContainer(
            for: Finding.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        SampleData.seed(into: container.mainContext)

        let all = try container.mainContext.fetch(FetchDescriptor<Finding>())
        XCTAssertEqual(all.count, 4)
        XCTAssertEqual(all.filter(\.isFavourite).count, 1)
    }

    func testUnknownCategoryFallsBackToOther() {
        let finding = Finding(name: "x", category: .food, confidence: 1, coordinate: LocationProvider.colombo)
        finding.categoryRaw = "nonsense"
        XCTAssertEqual(finding.category, .other)
    }
}

/// Runs the real Vision classifier on the bundled sample photo (needs a simulator or device).
final class VisionClassifierTests: XCTestCase {
    private func sampleImage() throws -> UIImage {
        let path = try XCTUnwrap(Bundle.main.path(forResource: "sample-banana", ofType: "jpg"))
        return try XCTUnwrap(UIImage(contentsOfFile: path))
    }

    private func run(_ name: String, cgImage: CGImage, cpuOnly: Bool?, revision: Int?) {
        let request = VNClassifyImageRequest()
        if let revision { request.revision = revision }
        #if targetEnvironment(simulator)
        if let cpuOnly { request.usesCPUOnly = cpuOnly }
        #endif
        do {
            try VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request])
            let top = (request.results ?? []).sorted { $0.confidence > $1.confidence }.prefix(6)
                .map { "\($0.identifier)=\(String(format: "%.2f", $0.confidence))" }
            NSLog("VISION_VARIANT %@ rev=%d -> %@", name, request.revision, top.joined(separator: ", "))
        } catch {
            NSLog("VISION_VARIANT %@ FAILED: %@", name, "\(error)")
        }
    }

    /// Diagnostic only: logs what Vision returns under different settings.
    func testVisionVariantsAreLogged() throws {
        let image = try sampleImage()
        let cg = try XCTUnwrap(image.cgImage)
        run("default", cgImage: cg, cpuOnly: nil, revision: nil)
        run("cpuOnly=true", cgImage: cg, cpuOnly: true, revision: nil)
        run("cpuOnly=false", cgImage: cg, cpuOnly: false, revision: nil)
        run("rev1", cgImage: cg, cpuOnly: nil, revision: Int(VNClassifyImageRequestRevision1))

        // Re-rendered into a plain 224x224 sRGB bitmap, in case the JPEG colour space is the problem.
        let size = CGSize(width: 224, height: 224)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let redrawn = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            UIColor.white.setFill()
            UIRectFill(CGRect(origin: .zero, size: size))
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        run("redrawn224", cgImage: try XCTUnwrap(redrawn.cgImage), cpuOnly: nil, revision: nil)
    }

    func testSamplePhotoGetsUsefulLabels() async throws {
        let predictions = try await VisionClassifier().classify(try sampleImage())
        for item in predictions { NSLog("VISION_FINAL %@ %.3f", item.label, item.confidence) }
        XCTAssertFalse(predictions.isEmpty, "Vision should return at least one specific label")
    }
}
