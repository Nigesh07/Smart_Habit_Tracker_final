import XCTest

final class HabitCRUDUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func dismissSavePasswordPromptIfPresent(in app: XCUIApplication) {
        let notNow = app.buttons["Not Now"]
        if notNow.waitForExistence(timeout: 1.0) {
            notNow.tap()
            _ = app.sheets["Save Password?"].waitForNonExistence(timeout: 2.0)
        }
    }

    private func launchSignedInApp() -> XCUIApplication {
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
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 5))
        dismissSavePasswordPromptIfPresent(in: app)
        return app
    }

    func testAddEditStatusArchiveAndDeleteHabit() throws {
        let app = launchSignedInApp()

        // Add Habit
        app.buttons["Add New Habit"].tap()
        let titleField = app.textFields["e.g., Morning Run, Read 20 Pages"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 3))
        titleField.tap()
        titleField.typeText("Evening Meditation")

        app.buttons["Save Habit"].tap()
        let successAlert = app.alerts["Habit Created"]
        XCTAssertTrue(successAlert.waitForExistence(timeout: 4))
        XCTAssertTrue(successAlert.staticTexts["Your habit was added and is syncing in the background."].exists)
        successAlert.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Evening Meditation"].waitForExistence(timeout: 4))

        // Navigate to Details
        app.staticTexts["Evening Meditation"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Habit Details"].waitForExistence(timeout: 3))

        // Update Status
        if app.buttons["Mark Completed"].exists {
            app.buttons["Mark Completed"].tap()
        }

        // Edit Habit
        app.buttons["Edit"].tap()
        XCTAssertTrue(app.navigationBars["Edit Habit"].waitForExistence(timeout: 3))
        app.buttons["Update Habit"].tap()

        // Archive Habit
        let archiveButton = app.buttons["Archive Habit"]
        XCTAssertTrue(archiveButton.waitForExistence(timeout: 3))
        archiveButton.tap()
        let confirmArchiveSheet = app.sheets.buttons["Archive Habit"]
        let confirmArchiveAlert = app.alerts.buttons["Archive Habit"]
        if confirmArchiveSheet.waitForExistence(timeout: 2) {
            confirmArchiveSheet.tap()
        } else if confirmArchiveAlert.waitForExistence(timeout: 2) {
            confirmArchiveAlert.tap()
        }

        // Verify Archived Habit appears on Archived Habits screen and delete permanently with confirmation
        XCTAssertTrue(app.tabBars.buttons["Profile"].waitForExistence(timeout: 4))
        app.tabBars.buttons["Profile"].tap()

        let archivedRow = app.staticTexts["Archived Habits (1)"]
        XCTAssertTrue(archivedRow.waitForExistence(timeout: 3))
        archivedRow.tap()

        XCTAssertTrue(app.navigationBars["Archived Habits"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Evening Meditation"].waitForExistence(timeout: 3))

        app.buttons["Delete"].tap()
        let confirmDeleteSheet = app.sheets.buttons["Delete Permanently"]
        let confirmDeleteAlert = app.alerts.buttons["Delete Permanently"]
        if confirmDeleteSheet.waitForExistence(timeout: 2) {
            confirmDeleteSheet.tap()
        } else if confirmDeleteAlert.waitForExistence(timeout: 2) {
            confirmDeleteAlert.tap()
        }

        XCTAssertTrue(app.staticTexts["No Archived Habits"].waitForExistence(timeout: 3))
    }
}
