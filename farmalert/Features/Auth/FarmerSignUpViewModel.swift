import SwiftUI
import Combine

@MainActor
final class FarmerSignUpViewModel: ObservableObject {
    // Inputs
    @Published var fullName: String = ""
    @Published var email: String = ""
    @Published var phone: String = ""
    @Published var password: String = ""
    @Published var confirmPassword: String = ""
    @Published var farmCode: String = ""

    // Inline errors
    @Published var fullNameError: String?
    @Published var emailError: String?
    @Published var phoneError: String?
    @Published var passwordError: String?
    @Published var confirmPasswordError: String?
    @Published var farmCodeError: String?

    // Submit state
    @Published var isSubmitting: Bool = false
    @Published var submitError: String?

    // Optional result
    @Published var accessToken: String?
    @Published var registeredEmail: String?

    // MARK: - Pure checks
    private var isFullNameValid: Bool {
        !fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    private var isEmailValid: Bool {
        let e = email.trimmingCharacters(in: .whitespacesAndNewlines)
        return e.range(of: #"^\S+@\S+\.\S+$"#, options: .regularExpression) != nil
    }
    private var isPhoneValid: Bool { phone.filter(\.isNumber).count >= 7 }
    private var isPasswordValid: Bool { password.count >= 8 }
    private var doPasswordsMatch: Bool { !confirmPassword.isEmpty && confirmPassword == password }
    private var isFarmCodeValid: Bool { !farmCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var formIsValid: Bool {
        isFullNameValid && isEmailValid && isPhoneValid && isPasswordValid && doPasswordsMatch && isFarmCodeValid
    }

    // MARK: - Error helpers
    func assignErrors() {
        fullNameError         = isFullNameValid      ? nil : "Моля, въведете име и фамилия."
        emailError            = isEmailValid         ? nil : "Моля, въведете валиден имейл."
        phoneError            = isPhoneValid         ? nil : "Моля, въведете валиден телефон."
        passwordError         = isPasswordValid      ? nil : "Паролата трябва да е поне 8 символа."
        confirmPasswordError  = doPasswordsMatch     ? nil : "Паролите не съвпадат."
        farmCodeError         = isFarmCodeValid      ? nil : "Моля, въведете код за вход към ферма."
    }
    func clearErrorsForValidFields() {
        if isFullNameValid     { fullNameError = nil }
        if isEmailValid        { emailError = nil }
        if isPhoneValid        { phoneError = nil }
        if isPasswordValid     { passwordError = nil }
        if doPasswordsMatch    { confirmPasswordError = nil }
        if isFarmCodeValid     { farmCodeError = nil }
    }

    // MARK: - Build body
    private func makeRequestBody() -> FarmerRegisterRequest? {
        guard formIsValid else { return nil }
        return FarmerRegisterRequest(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password,
            phone: phone.trimmingCharacters(in: .whitespacesAndNewlines),
            name: fullName.trimmingCharacters(in: .whitespacesAndNewlines),
            farm_join_code: farmCode.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    // MARK: - Submit (returns true only on HTTP 200)
    func submitRegistration() async -> Bool {
        submitError = nil
        assignErrors()
        guard let body = makeRequestBody() else {
            submitError = "Моля, попълнете всички полета коректно."
            Haptics.error()
            return false
        }
        if isSubmitting { return false }
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            // inside do { let resp = try await AuthAPI.shared.registerFarmer(body) … }
            let resp = try await AuthAPI.shared.registerFarmer(body)
            AuthStore.shared.setAccessToken(resp.accessToken, email: resp.user.email) // ⬅️ save token
            self.accessToken = resp.accessToken
            self.registeredEmail = resp.user.email
            Haptics.success()
            return true

        } catch let e as AuthAPIError {
            // Friendlier messages for common statuses if server didn’t provide one
            switch e {
            case .server(status: 400, let msg):
                submitError = msg ?? "Невалидни данни. Проверете въведената информация."
            case .server(status: 401, let msg):
                submitError = msg ?? "Невалиден код за вход към ферма или данни."
            case .server(status: 409, let msg):
                submitError = msg ?? "Имейлът вече е регистриран."
            case .server(status: 422, let msg):
                submitError = msg ?? "Невалидни данни. Проверете полетата."
            case .server(status: 429, let msg):
                submitError = msg ?? "Твърде много заявки. Опитайте отново по-късно."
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
