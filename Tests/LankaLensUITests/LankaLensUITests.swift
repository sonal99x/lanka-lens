import XCTest

/// End-to-end UI tests. The app is launched with `-uiTesting`, which gives an in-memory,
/// pre-seeded store (Kottu Roti, Coconut, Lotus, Hibiscus).
final class LankaLensUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-demoClassifier"]
        app.launch()
    }

    func testAllThreeTabsExist() {
        XCTAssertTrue(app.tabBars.buttons["Scan"].exists)
        XCTAssertTrue(app.tabBars.buttons["Collection"].exists)
        XCTAssertTrue(app.tabBars.buttons["Map"].exists)
    }

    func testCollectionShowsSeededFinds() {
        app.tabBars.buttons["Collection"].tap()
        let kottu = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Kottu Roti")).firstMatch
        XCTAssertTrue(kottu.waitForExistence(timeout: 5))
    }

    func testOpeningAFindShowsDetail() {
        app.tabBars.buttons["Collection"].tap()
        let lotus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Lotus")).firstMatch
        XCTAssertTrue(lotus.waitForExistence(timeout: 5))
        lotus.tap()
        XCTAssertTrue(app.staticTexts["Lotus"].waitForExistence(timeout: 5))
    }

    func testMapShowsPinCount() {
        app.tabBars.buttons["Map"].tap()
        XCTAssertTrue(app.staticTexts["4 finds pinned"].waitForExistence(timeout: 5))
    }

    func testScanSampleThenSaveAddsAFind() {
        app.tabBars.buttons["Scan"].tap()
        app.buttons["sampleButton"].tap()
        let save = app.buttons["saveButton"]
        XCTAssertTrue(save.waitForExistence(timeout: 30), "Vision should classify the sample photo")
        save.tap()

        app.tabBars.buttons["Map"].tap()
        XCTAssertTrue(app.staticTexts["5 finds pinned"].waitForExistence(timeout: 5))
    }
}

/// Slow, human-paced walkthrough. Run separately in CI while the simulator is being recorded.
final class DemoTourUITests: XCTestCase {
    func testDemoTour() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-demoClassifier"]
        app.launch()
        pause(2)

        // 1. Scan a sample photo with on-device Vision.
        app.buttons["sampleButton"].tap()
        _ = app.buttons["saveButton"].waitForExistence(timeout: 30)
        pause(3)
        if app.buttons["saveButton"].exists { app.buttons["saveButton"].tap() }
        pause(2)

        // 2. Browse the collection and open a find.
        app.tabBars.buttons["Collection"].tap()
        pause(2)
        let lotus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Lotus")).firstMatch
        if lotus.waitForExistence(timeout: 5) {
            lotus.tap()
            pause(2)
            // Double tap to favourite with the heart animation.
            app.scrollViews.firstMatch.doubleTap()
            pause(2)
            app.navigationBars.buttons.firstMatch.tap()
        }
        pause(1)

        // 3. See everything on the map.
        app.tabBars.buttons["Map"].tap()
        pause(4)
    }

    private func pause(_ seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }
}
