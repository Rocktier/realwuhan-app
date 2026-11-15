import XCTest

/// Launch smoke test for CI: boots the app on an iOS simulator, verifies the
/// six tabs exist and render, taps through them, and attaches a screenshot of
/// each so failures are visible in the CI run artifacts.
final class SmokeTests: XCTestCase {

    @MainActor
    func testLaunchAndAllTabsRender() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 15),
                      "tab bar did not appear after launch")

        let tabs = ["Home", "Stories", "Places", "Survival", "Plan", "Settings"]
        for label in tabs {
            XCTAssertTrue(app.tabBars.buttons[label].exists, "missing tab: \(label)")
        }

        attachScreenshot("tab-home")

        for label in ["Stories", "Places", "Survival", "Plan", "Settings"] {
            app.tabBars.buttons[label].tap()
            // Let the tab settle; content loads from the bundled offline package.
            _ = app.tabBars.buttons[label].waitForExistence(timeout: 3)
            attachScreenshot("tab-\(label.lowercased())")
        }

        app.tabBars.buttons["Home"].tap()
        XCTAssertEqual(app.state, .runningForeground, "app left the foreground during tab walkthrough")
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
