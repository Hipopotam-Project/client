//
//  LoginViewModel.swift
//  farmalert
//
//  Created by Nikola Andreev on 7.09.25.
//


import SwiftUI
import Combine

final class LoginViewModel: ObservableObject {
    @Published var email: String = ""     // Имейл
    @Published var password: String = ""  // Парола

    @Published var emailError: String?
    @Published var passwordError: String?

    // Pure checks (safe to read during render)
    private var isEmailValid: Bool {
        let e = email.trimmingCharacters(in: .whitespacesAndNewlines)
        return e.range(of: #"^\S+@\S+\.\S+$"#, options: .regularExpression) != nil
    }
    private var isPasswordValid: Bool {
        !password.isEmpty
    }

    var formIsValid: Bool {
        isEmailValid && isPasswordValid
    }

    // Mutating assignments (call from actions)
    func assignErrors() {
        emailError    = isEmailValid    ? nil : "Моля, въведете валиден имейл."
        passwordError = isPasswordValid ? nil : "Моля, въведете парола."
    }

    func clearErrorsForValidFields() {
        if isEmailValid    { emailError = nil }
        if isPasswordValid { passwordError = nil }
    }
}
