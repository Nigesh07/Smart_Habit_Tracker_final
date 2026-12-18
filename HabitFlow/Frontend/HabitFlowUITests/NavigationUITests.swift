import XCTest

final class NavigationUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func dismissSavePasswordPromptIfPresent(in app: XCUIApplication) {
        let notNow = app.buttons["Not Now"]
        if notNow.waitForExistence(timeout: 2.0) {
            notNow.tap()
            _ = app.sheets["Save Password?"].waitForNonExistence(timeout: 2.0)
        }
    }

    func testTabNavigationAcrossMainTabs() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()

        let emailField = app.textFields["you@example.com"]
        XCTAssertTrue(emailField.waitForExistence(timeout: 5))
        emailField.tap()
        emailField.typeText("alex@habitflow.test")

        let passwordField = app.secureTextFields["Enter your password"]
        passwordField.tap()
        passwordField.typeText("Password123")
        app.buttons["Login"].tap()

        let tabBar = app.tabBars
        XCTAssertTrue(tabBar.buttons["Home"].waitForExistence(timeout: 5))
        dismissSavePasswordPromptIfPresent(in: app)

        tabBar.buttons["Habits"].tap()
        XCTAssertTrue(app.navigationBars["Habits"].waitForExistence(timeout: 3))

        tabBar.buttons["Insights"].tap()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 3))

        tabBar.buttons["Profile"].tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 3))

        tabBar.buttons["Home"].tap()
        XCTAssertTrue(app.navigationBars["Dashboard"].waitForExistence(timeout: 3))
    }
}
