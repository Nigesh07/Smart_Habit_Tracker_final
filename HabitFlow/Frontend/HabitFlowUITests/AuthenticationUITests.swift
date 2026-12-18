import XCTest

final class AuthenticationUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()
        return app
    }

    private func dismissSavePasswordPromptIfPresent(in app: XCUIApplication) {
        let notNow = app.buttons["Not Now"]
        if notNow.waitForExistence(timeout: 1.0) {
            notNow.tap()
            _ = app.sheets["Save Password?"].waitForNonExistence(timeout: 2.0)
        }
    }

    func testLoginAndLogoutFlow() throws {
        let app = launchApp()

        XCTAssertTrue(app.staticTexts["Welcome Back"].waitForExistence(timeout: 5))

        let emailField = app.textFields["you@example.com"]
        XCTAssertTrue(emailField.exists)
        emailField.tap()
        emailField.typeText("alex@habitflow.test")

        let passwordField = app.secureTextFields["Enter your password"]
        XCTAssertTrue(passwordField.exists)
        passwordField.tap()
        passwordField.typeText("Password123")

        app.buttons["Login"].tap()

        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 5))
        dismissSavePasswordPromptIfPresent(in: app)

        app.tabBars.buttons["Profile"].tap()
        XCTAssertTrue(app.staticTexts["Alex Morgan"].waitForExistence(timeout: 3))

        app.buttons["Logout"].tap()

        let sheetLogout = app.sheets.buttons["Logout"]
        let alertLogout = app.alerts.buttons["Logout"]
        if sheetLogout.waitForExistence(timeout: 2) {
            sheetLogout.tap()
        } else if alertLogout.waitForExistence(timeout: 2) {
            alertLogout.tap()
        }

        XCTAssertTrue(app.staticTexts["Welcome Back"].waitForExistence(timeout: 5))
    }

    func testRegistrationValidationAndSuccess() throws {
        let app = launchApp()
        app.buttons["Create Account"].tap()

        XCTAssertTrue(app.navigationBars["Sign Up"].waitForExistence(timeout: 3))

        // Verify empty form triggers validation errors
        app.buttons["Create Account"].tap()
        XCTAssertTrue(app.staticTexts["Full name is required."].waitForExistence(timeout: 2))

        let nameField = app.textFields["Alex Morgan"]
        nameField.tap()
        nameField.typeText("Jamie Lee")

        let emailField = app.textFields["you@example.com"]
        emailField.tap()
        emailField.typeText("jamie.\(Int.random(in: 1000...9999))@habitflow.test")

        let passField = app.secureTextFields["At least 8 characters"]
        passField.tap()
        passField.typeText("Password123")

        let confirmField = app.secureTextFields["Re-enter your password"]
        confirmField.tap()
        confirmField.typeText("Password123")

        app.buttons["Create Account"].tap()

        dismissSavePasswordPromptIfPresent(in: app)

        let skipBiometric = app.buttons["Skip for Now"]
        if skipBiometric.waitForExistence(timeout: 3) {
            skipBiometric.tap()
        }

        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 5))
    }
}
