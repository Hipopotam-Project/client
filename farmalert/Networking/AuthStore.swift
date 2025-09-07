//
//  AuthStore.swift
//  farmalert
//
//  Created by Nikola Andreev on 7.09.25.
//


import Foundation

final class AuthStore: ObservableObject {
    static let shared = AuthStore()

    @Published private(set) var accessToken: String?
    @Published private(set) var userEmail: String?

    var isAuthenticated: Bool { accessToken != nil }

    private let service = "farmalert.auth"
    private let account = "accessToken"

    private init() {
        self.accessToken = KeychainHelper.getString(service: service, account: account)
    }

    func setAccessToken(_ token: String?, email: String?) {
        if let token {
            KeychainHelper.setString(token, service: AuthConstants.kcService, account: AuthConstants.kcAccount)
        } else {
            KeychainHelper.delete(service: service, account: account)
        }
        accessToken = token
        if let email { userEmail = email }
    }

    func logout() {
        setAccessToken(nil, email: nil)
        // Clear refresh cookie(s) for your API host
        HTTPCookieStorage.shared.cookies?.forEach { cookie in
            if cookie.domain.contains("api-production-e7f8.up.railway.app") {
                HTTPCookieStorage.shared.deleteCookie(cookie)
            }
        }
    }
}
