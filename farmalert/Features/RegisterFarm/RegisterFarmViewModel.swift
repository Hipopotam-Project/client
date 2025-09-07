import SwiftUI
import Combine
import CoreLocation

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
    // All non-negative integer strings (allow "0")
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
    /// Southwest and Northeast corners of the drawn rectangle (lat/lon)
    @Published var boundsSouthWest: CLLocationCoordinate2D?
    @Published var boundsNorthEast: CLLocationCoordinate2D?

    // ===== Step 1: Pure checks (NO mutations) =====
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

    /// Safe to read in views (pure).
    var step1IsValid: Bool {
        isCompanyNameValid && isPhoneValid && isEmailValid && isWorkerCountValid
    }

    // ===== Step 2: Pure checks (NO mutations) =====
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

    // ===== Step 3: Pure checks (NO mutations) =====
    var step3IsValid: Bool {
        guard let sw = boundsSouthWest, let ne = boundsNorthEast else { return false }
        return ne.latitude > sw.latitude && ne.longitude > sw.longitude
    }

    // ===== Mutating assignments (call from handlers) =====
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
}
