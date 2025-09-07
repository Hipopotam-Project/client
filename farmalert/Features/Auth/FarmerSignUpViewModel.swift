//
//  FarmerSignUpViewModel.swift
//  farmalert
//
//  Created by Nikola Andreev on 7.09.25.
//


import SwiftUI
import Combine

final class FarmerSignUpViewModel: ObservableObject {
    // Inputs
    @Published var fullName: String = ""          // Име и фамилия
    @Published var email: String = ""             // Имейл
    @Published var phone: String = ""             // Телефон
    @Published var password: String = ""          // Парола
    @Published var confirmPassword: String = ""   // Потвърди парола
    @Published var farmCode: String = ""          // Код за вход към ферма

    // Errors (set only from handlers)
    @Published var fullNameError: String?
    @Published var emailError: String?
    @Published var phoneError: String?
    @Published var passwordError: String?
    @Published var confirmPasswordError: String?
    @Published var farmCodeError: String?

    // Pure checks (safe to read during render)
    private var isFullNameValid: Bool {
        !fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    private var isEmailValid: Bool {
        let e = email.trimmingCharacters(in: .whitespacesAndNewlines)
        return e.range(of: #"^\S+@\S+\.\S+$"#, options: .regularExpression) != nil
    }
    private var isPhoneValid: Bool {
        phone.filter(\.isNumber).count >= 7
    }
    private var isPasswordValid: Bool {
        password.count >= 8
    }
    private var doPasswordsMatch: Bool {
        !confirmPassword.isEmpty && confirmPassword == password
    }
    private var isFarmCodeValid: Bool {
        !farmCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var formIsValid: Bool {
        isFullNameValid && isEmailValid && isPhoneValid && isPasswordValid && doPasswordsMatch && isFarmCodeValid
    }

    // Mutating assignments (call from actions)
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
}
