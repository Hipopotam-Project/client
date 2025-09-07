import SwiftUI
import Combine
import CoreLocation

@MainActor
final class RegisterFarmViewModel: ObservableObject {
    // ===== Step 1 fields =====
    @Published var companyName: String = ""
    @Published var contactPhone: String = ""
    @Published var contactEmail: String = ""
    @Published var workerCount: String = ""  // keep as String for clean input

    // Step 1 errors
    @Published var companyNameError: String?
    @Published var contactPhoneError: String?
    @Published var contactEmailError: String?
    @Published var workerCountError: String?

    // ===== Step 2 fields (animal counts) =====
    @Published var cattle: String = ""            // Едър рогат
    @Published var smallRuminants: String = ""    // Дребен рогат
    @Published var pigs: String = ""              // Прасета
    @Published var horses: String = ""            // Коневъдство
    @Published var poultry: String = ""           // Птицевъдство

    // Step 2 errors
    @Published var cattleError: String?
    @Published var smallRuminantsError: String?
    @Published var pigsError: String?
    @Published var horsesError: String?
    @Published var poultryError: String?

    // ===== Step 3 fields (map rectangle for "Материална база") =====
    @Published var boundsSouthWest: CLLocationCoordinate2D?
    @Published var boundsNorthEast: CLLocationCoordinate2D?

    // ===== Submit state =====
    @Published var isSubmitting: Bool = false
    @Published var submitError: String?

    // ===== Step 1: Pure checks =====
    private var isCompanyNameValid: Bool {
        !companyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    private var isPhoneValid: Bool {
        contactPhone.filter(\.isNumber).count >= 7
    }
    private var isEmailValid: Bool {
        let email = contactEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        return email.range(of: #"^\S+@\S+\.\S+$"#, options: .regularExpression) != nil
    }
    private var isWorkerCountValid: Bool {
        if let n = Int(workerCount), n > 0, n < 100_000 { return true }
        return false
    }
    var step1IsValid: Bool {
        isCompanyNameValid && isPhoneValid && isEmailValid && isWorkerCountValid
    }

    // ===== Step 2: Pure checks =====
    private func isNonNegativeInt(_ s: String) -> Bool {
        guard let n = Int(s), n >= 0, n < 1_000_000 else { return false }
        return true
    }
    var step2IsValid: Bool {
        isNonNegativeInt(cattle)
        && isNonNegativeInt(smallRuminants)
        && isNonNegativeInt(pigs)
        && isNonNegativeInt(horses)
        && isNonNegativeInt(poultry)
    }

    // ===== Step 3: Pure checks =====
    var step3IsValid: Bool {
        guard let sw = boundsSouthWest, let ne = boundsNorthEast else { return false }
        return ne.latitude > sw.latitude && ne.longitude > sw.longitude
    }

    // ===== Mutating assignments =====
    func assignStep1Errors() {
        companyNameError   = isCompanyNameValid   ? nil : "Моля, въведете име на корпорацията."
        contactPhoneError  = isPhoneValid         ? nil : "Моля, въведете валиден телефон."
        contactEmailError  = isEmailValid         ? nil : "Моля, въведете валиден имейл."
        workerCountError   = isWorkerCountValid   ? nil : "Въведете положително число."
    }
    func clearErrorsForValidFields() {
        if isCompanyNameValid   { companyNameError  = nil }
        if isPhoneValid         { contactPhoneError = nil }
        if isEmailValid         { contactEmailError = nil }
        if isWorkerCountValid   { workerCountError  = nil }
    }
    func assignStep2Errors() {
        let msg = "Въведете цяло число ≥ 0."
        cattleError          = isNonNegativeInt(cattle)         ? nil : msg
        smallRuminantsError  = isNonNegativeInt(smallRuminants) ? nil : msg
        pigsError            = isNonNegativeInt(pigs)           ? nil : msg
        horsesError          = isNonNegativeInt(horses)         ? nil : msg
        poultryError         = isNonNegativeInt(poultry)        ? nil : msg
    }
    func clearStep2ErrorsForValidFields() {
        if isNonNegativeInt(cattle)         { cattleError = nil }
        if isNonNegativeInt(smallRuminants) { smallRuminantsError = nil }
        if isNonNegativeInt(pigs)           { pigsError = nil }
        if isNonNegativeInt(horses)         { horsesError = nil }
        if isNonNegativeInt(poultry)        { poultryError = nil }
    }

    // MARK: - Build request body for API
    private func makeRequestBody() -> FarmRegistrationRequest? {
        guard step1IsValid, step2IsValid, step3IsValid,
              let sw = boundsSouthWest, let ne = boundsNorthEast else { return nil }

        return FarmRegistrationRequest(
            location_field: [
                [sw.latitude, sw.longitude],
                [ne.latitude, ne.longitude]
            ],
            name: companyName.trimmingCharacters(in: .whitespacesAndNewlines),
            email: contactEmail.trimmingCharacters(in: .whitespacesAndNewlines),
            phone: contactPhone.trimmingCharacters(in: .whitespacesAndNewlines),
            edur_rogat: Int(cattle) ?? 0,
            dreben_rogat: Int(smallRuminants) ?? 0,
            svine: Int(pigs) ?? 0,
            konevudstvo: Int(horses) ?? 0,
            pticevudstvo: Int(poultry) ?? 0,
            workers: Int(workerCount) ?? 0
        )
    }

    // MARK: - Submit to API (returns true on HTTP 200)
    func submitRegistration() async -> Bool {
        if isSubmitting { return false }
        submitError = nil

        guard let body = makeRequestBody() else {
            submitError = "Моля, попълнете всички полета коректно и изберете област на картата."
            return false
        }

        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await FarmAPI.shared.registerFarm(body)
            return true
        } catch let apiErr as APIError {
            submitError = apiErr.localizedDescription
            return false
        } catch {
            submitError = "Възникна неочаквана грешка. Опитайте отново."
            return false
        }
    }
}
