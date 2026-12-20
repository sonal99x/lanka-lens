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

    func testSamplePhotoGetsUsefulLabels() async throws {
        let image = try sampleImage()

        // Print the raw taxonomy so CI logs show what Vision really returns.
        let request = VNClassifyImageRequest()
        #if targetEnvironment(simulator)
        request.usesCPUOnly = true
        #endif
        try VNImageRequestHandler(cgImage: try XCTUnwrap(image.cgImage), options: [:]).perform([request])
        let raw = (request.results ?? []).sorted { $0.confidence > $1.confidence }.prefix(15)
        for item in raw { NSLog("VISION_RAW %@ %.3f", item.identifier, item.confidence) }

        let predictions = try await VisionClassifier().classify(image)
        for item in predictions { NSLog("VISION_FINAL %@ %.3f", item.label, item.confidence) }

        XCTAssertFalse(predictions.isEmpty, "Vision should return at least one specific label")
        XCTAssertNotEqual(FindingCategory.classify(label: predictions.first?.label ?? ""), .other,
                          "A banana photo should land in Food or Plant, got \(predictions.map(\.label))")
    }
}
