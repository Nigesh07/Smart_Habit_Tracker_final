import Testing
@testable import HabitFlow

struct ValidatorsTests {
    @Test func validEmailsPass() {
        #expect(Validators.validateEmail("alex@habitflow.app").isValid)
        #expect(Validators.validateEmail("  user.name+tag@university.edu  ").isValid)
    }

    @Test func invalidEmailsFail() {
        #expect(!Validators.validateEmail("").isValid)
        #expect(!Validators.validateEmail("not-an-email").isValid)
        #expect(!Validators.validateEmail("user@domain").isValid)
    }

    @Test func passwordValidationRequiresEightCharacters() {
        #expect(!Validators.validatePassword("short").isValid)
        #expect(!Validators.validatePassword("1234567").isValid)
        #expect(Validators.validatePassword("12345678").isValid)
        #expect(Validators.validatePassword("StrongPass123").isValid)
    }

    @Test func passwordConfirmationMatchesExactly() {
        #expect(Validators.validatePasswordConfirmation("Password1", confirmation: "Password1").isValid)
        #expect(!Validators.validatePasswordConfirmation("Password1", confirmation: "Password2").isValid)
    }

    @Test func habitTitleAndCustomWeekdaysValidation() {
        #expect(!Validators.validateHabitTitle("   ").isValid)
        #expect(Validators.validateHabitTitle("Morning Meditation").isValid)
        #expect(!Validators.validateWeekdays(frequency: .custom, selectedWeekdays: []).isValid)
        #expect(Validators.validateWeekdays(frequency: .custom, selectedWeekdays: [2, 4]).isValid)
        #expect(Validators.validateWeekdays(frequency: .daily, selectedWeekdays: []).isValid)
    }
}
