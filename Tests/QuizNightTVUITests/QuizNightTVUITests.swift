import XCTest

/// Plays one full round with the Siri Remote. Doubles as the recorded tvOS demo.
/// Instead of blind `select` presses, each step first moves focus onto the control
/// we want (checking `hasFocus`), because tvOS focus can start nowhere in a fresh simulator.
final class QuizNightTVUITests: XCTestCase {
    private let roundLength = 6   // mirrors GameViewModel.roundLength in the app
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()
    }

    func testPlayFullRound() {
        XCTAssertTrue(app.staticTexts["Quiz Night"].waitForExistence(timeout: 15))
        pause(2)

        activate("startButton")
        for _ in 0..<roundLength {
            pause(1)
            activate("option0")        // answer with the first option
            pause(1.5)
            activate("nextButton")     // next question, or results on the last one
        }

        XCTAssertTrue(element("playAgain").waitForExistence(timeout: 10), debugState())
        pause(3)
    }

    // MARK: - Helpers

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Waits for the control, walks focus onto it with the remote, then presses select.
    private func activate(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let target = element(id)
        guard target.waitForExistence(timeout: 10) else {
            XCTFail("'\(id)' never appeared.\n\(debugState())", file: file, line: line)
            return
        }
        let moves: [XCUIRemote.Button] = [.down, .right, .down, .left, .up, .right, .up, .left]
        var attempt = 0
        while !target.hasFocus && attempt < moves.count * 2 {
            XCUIRemote.shared.press(moves[attempt % moves.count])
            pause(0.4)
            attempt += 1
        }
        XCTAssertTrue(target.hasFocus, "Could not focus '\(id)'.\n\(debugState())", file: file, line: line)
        XCUIRemote.shared.press(.select)
    }

    private func debugState() -> String {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.lifetime = .keepAlways
        add(shot)
        return app.debugDescription
    }

    private func pause(_ seconds: TimeInterval) {
        Thread.sleep(forTimeInterval: seconds)
    }
}
