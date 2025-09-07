import SwiftUI
import Combine

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var email: String = ""     // Имейл
    @Published var password: String = ""  // Парола

    @Published var emailError: String?
    @Published var passwordError: String?

    // Submit state
    @Published var isSubmitting: Bool = false
    @Published var submitError: String?

    // Result (optional to store)
    @Published var accessToken: String?
    @Published var userEmail: String?

    // Pure checks
    private var isEmailValid: Bool {
        let e = email.trimmingCharacters(in: .whitespacesAndNewlines)
        return e.range(of: #"^\S+@\S+\.\S+$"#, options: .regularExpression) != nil
    }
    private var isPasswordValid: Bool { !password.isEmpty }

    var formIsValid: Bool { isEmailValid && isPasswordValid }

    func assignErrors() {
        emailError    = isEmailValid    ? nil : "Моля, въведете валиден имейл."
        passwordError = isPasswordValid ? nil : "Моля, въведете парола."
    }
    func clearErrorsForValidFields() {
        if isEmailValid    { emailError = nil }
        if isPasswordValid { passwordError = nil }
    }

    // Build body
    private func makeRequestBody() -> LoginRequest? {
        guard formIsValid else { return nil }
        return LoginRequest(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password
        )
    }

    // Submit (returns true only on 2xx)
    func submitLogin() async -> Bool {
        submitError = nil
        assignErrors()
        guard let body = makeRequestBody() else {
            submitError = "Моля, въведете валиден имейл и парола."
            Haptics.error()
            return false
        }
        if isSubmitting { return false }
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let resp = try await AuthAPI.shared.login(body)
            AuthStore.shared.setAccessToken(resp.accessToken, email: resp.user.email) // ⬅️ save token
            self.accessToken = resp.accessToken
            self.userEmail = resp.user.email
            Haptics.success()
            return true
            return true
        } catch let e as AuthAPIError {
            switch e {
            case .server(status: 401, let msg):
                submitError = msg ?? "Невалидни идентификационни данни."
            case .server(status: 429, let msg):
                submitError = msg ?? "Твърде много опити. Опитайте по-късно."
            case .server(status: let s, let msg) where s >= 500:
                submitError = msg ?? "Сървърна грешка. Опитайте отново."
            default:
                submitError = e.localizedDescription
            }
            Haptics.error()
            return false
        } catch {
            submitError = "Възникна неочаквана грешка. Проверете връзката и опитайте отново."
            Haptics.error()
            return false
        }
    }
}
