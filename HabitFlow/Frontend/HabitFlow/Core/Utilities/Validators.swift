import Foundation

enum ValidationResult: Equatable {
    case valid
    case invalid(String)

    var isValid: Bool {
        if case .valid = self { return true }
        return false
    }

    var errorMessage: String? {
        if case .invalid(let message) = self { return message }
        return nil
    }
}

enum Validators {
    static func validateName(_ name: String) -> ValidationResult {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return .invalid("Full name is required.")
        }
        if trimmed.count < 2 {
            return .invalid("Full name must be at least 2 characters.")
        }
        return .valid
    }

    static func validateEmail(_ email: String) -> ValidationResult {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return .invalid("Email address is required.")
        }
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        if trimmed.range(of: pattern, options: .regularExpression) == nil {
            return .invalid("Please enter a valid email address.")
        }
        return .valid
    }

    static func validatePassword(_ password: String) -> ValidationResult {
        if password.isEmpty {
            return .invalid("Password is required.")
        }
        if password.count < AppConfig.minimumPasswordLength {
            return .invalid("Password must be at least \(AppConfig.minimumPasswordLength) characters.")
        }
        return .valid
    }

    static func validatePasswordConfirmation(_ password: String, confirmation: String) -> ValidationResult {
        if confirmation.isEmpty {
            return .invalid("Please confirm your password.")
        }
        if password != confirmation {
            return .invalid("Passwords do not match.")
        }
        return .valid
    }

    static func validateHabitTitle(_ title: String) -> ValidationResult {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return .invalid("Habit title is required.")
        }
        if trimmed.count > AppConfig.maxHabitTitleLength {
            return .invalid("Habit title must be \(AppConfig.maxHabitTitleLength) characters or fewer.")
        }
        return .valid
    }

    static func validateWeekdays(frequency: HabitFrequency, selectedWeekdays: [Int]) -> ValidationResult {
        let validRange = Set(1...7)
        let cleaned = selectedWeekdays.filter { validRange.contains($0) }
        if frequency == .custom && cleaned.isEmpty {
            return .invalid("Select at least one weekday for a custom schedule.")
        }
        return .valid
    }

    static func validateReminder(enabled: Bool, hour: Int, minute: Int) -> ValidationResult {
        guard enabled else { return .valid }
        guard (0...23).contains(hour), (0...59).contains(minute) else {
            return .invalid("Please select a valid reminder time.")
        }
        return .valid
    }
}
