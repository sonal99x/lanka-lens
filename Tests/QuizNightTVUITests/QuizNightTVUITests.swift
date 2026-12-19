import XCTest

/// Plays one full round with the Siri Remote. Doubles as the recorded tvOS demo.
/// The default focus lands on the first focusable control on every screen, so a
/// sequence of `select` presses is enough to drive the game.
final class QuizNightTVUITests: XCTestCase {
    func testPlayFullRound() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Quiz Night"].waitForExistence(timeout: 10))
        let remote = XCUIRemote.shared
        pause(2)

        remote.press(.select)                        // Start game
        for _ in 0..<RoundConfig.roundLength {
            pause(1.5)
            remote.press(.select)                    // pick first option
            pause(1.5)
            remote.press(.select)                    // next question / see results
        }

        XCTAssertTrue(app.buttons["Play again"].waitForExistence(timeout: 5))
        pause(3)
    }

    private func pause(_ seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }
}

/// Mirrors RoundConfig.roundLength without importing the app module (UI tests run out of process).
private enum RoundConfig {
    static let roundLength = 6
}
