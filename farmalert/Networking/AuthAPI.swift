import Foundation
import os

// MARK: - Register DTOs
struct FarmerRegisterRequest: Codable {
    let email: String
    let password: String
    let phone: String
    let name: String
    let farm_join_code: String
}
struct FarmerRegisterResponse: Codable {
    struct User: Codable {
        let id: String
        let email: String
        let createdAt: String
        let updatedAt: String
        let joinCode: String
    }
    let user: User
    let accessToken: String
}

// MARK: - Login DTOs
struct LoginRequest: Codable { let email: String; let password: String }
struct LoginResponse: Codable {
    struct User: Codable {
        let id: String
        let email: String
        let createdAt: String
        let updatedAt: String
    }
    let user: User
    let accessToken: String
}

// MARK: - Refresh DTO
private struct AccessTokenEnvelope: Codable { let accessToken: String }

enum AuthAPIError: LocalizedError {
    case invalidResponse
    case server(status: Int, message: String?)
    case underlying(Error)

    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "Невалиден отговор от сървъра."
        case let .server(s, m): return "Сървърна грешка (\(s)). " + (m ?? "")
        case .underlying(let err): return err.localizedDescription
        }
    }
}

final class AuthAPI {
    static let shared = AuthAPI()

    // Change if you have a global prefix (e.g. /api)
    let baseURL = URL(string: "https://api-production-e7f8.up.railway.app")!

    // Single shared session so cookies (refresh token) persist
    let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 15
        cfg.timeoutIntervalForResource = 30
        cfg.httpCookieStorage = .shared
        return URLSession(configuration: cfg)
    }()

    #if DEBUG
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "AuthAPI", category: "AuthAPI")
    #endif

    // MARK: - Farmer Register
    func registerFarmer(_ body: FarmerRegisterRequest) async throws -> FarmerRegisterResponse {
        let (data, _) = try await postJSON(path: "auth/register", body: body, maskKeys: ["password"])
        return try JSONDecoder().decode(FarmerRegisterResponse.self, from: data)
    }

    // MARK: - Login
    func login(_ body: LoginRequest) async throws -> LoginResponse {
        let (data, _) = try await postJSON(path: "auth/login", body: body, maskKeys: ["password"])
        return try JSONDecoder().decode(LoginResponse.self, from: data)
    }

    // MARK: - Refresh (cookie-based)
    /// Calls `/auth/refresh` which should read the refresh token from cookie and return a fresh accessToken.
    func refreshAccessToken() async throws -> String {
        var req = URLRequest(url: baseURL.appendingPathComponent("auth/refresh")) // or "api/auth/refresh"
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = Data("{}".utf8)

        #if DEBUG
        logRequest(req, masking: [])
        #endif

        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw AuthAPIError.invalidResponse }

        #if DEBUG
        logResponse(http, data: data)
        #endif

        guard (200...299).contains(http.statusCode) else {
            let msg = Self.extractServerMessage(from: data)
            throw AuthAPIError.server(status: http.statusCode, message: msg)
        }

        if let tokenOnly = try? JSONDecoder().decode(AccessTokenEnvelope.self, from: data) {
            return tokenOnly.accessToken
        }
        if let loginLike = try? JSONDecoder().decode(LoginResponse.self, from: data) {
            return loginLike.accessToken
        }
        throw AuthAPIError.invalidResponse
    }

    // MARK: - Core POST helper
    private func postJSON<T: Encodable>(path: String, body: T, maskKeys: [String]) async throws -> (Data, HTTPURLResponse) {
        var req = URLRequest(url: baseURL.appendingPathComponent(path))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let enc = JSONEncoder()
        if #available(iOS 15, *) { enc.outputFormatting = [.sortedKeys, .withoutEscapingSlashes] }
        else { enc.outputFormatting = [.sortedKeys] }
        req.httpBody = try enc.encode(body)

        #if DEBUG
        logRequest(req, masking: maskKeys)
        #endif

        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw AuthAPIError.invalidResponse }

        #if DEBUG
        logResponse(http, data: data)
        #endif

        guard (200...299).contains(http.statusCode) else {
            let msg = Self.extractServerMessage(from: data)
            throw AuthAPIError.server(status: http.statusCode, message: msg)
        }
        return (data, http)
    }

    // MARK: - Error body parsing
    private static func extractServerMessage(from data: Data) -> String? {
        guard
            let obj = try? JSONSerialization.jsonObject(with: data, options: []),
            let dict = obj as? [String: Any]
        else { return String(data: data, encoding: .utf8) }

        if let msg = dict["message"] as? String { return msg }
        if let err = dict["error"] as? String { return err }
        if let arr = dict["errors"] as? [String] { return arr.joined(separator: "\n") }
        if let detail = dict["detail"] as? String { return detail }
        return String(data: data, encoding: .utf8)
    }

    // MARK: - DEBUG logging
    #if DEBUG
    private func logRequest(_ req: URLRequest, masking: [String]) {
        let method = req.httpMethod ?? "GET"
        let urlStr = req.url?.absoluteString ?? "<nil>"
        let headers = (req.allHTTPHeaderFields ?? [:])
            .map { "\($0.key): \($0.value)" }
            .sorted()
            .joined(separator: ", ")

        var bodyStr = "<no body>"
        if let body = req.httpBody {
            if var obj = try? JSONSerialization.jsonObject(with: body, options: []) as? [String: Any] {
                for k in masking { if obj[k] != nil { obj[k] = "****" } }
                if let pretty = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted]),
                   let s = String(data: pretty, encoding: .utf8) {
                    bodyStr = s
                }
            } else {
                bodyStr = String(data: body, encoding: .utf8) ?? "<\(body.count) bytes>"
            }
        }

        logger.debug("""
        ➡️ \(method, privacy: .public) \(urlStr, privacy: .public)
        Headers: [\(headers, privacy: .public)]
        Body:
        \(bodyStr, privacy: .public)
        """)
    }

    private func logResponse(_ http: HTTPURLResponse, data: Data) {
        let headers = http.allHeaderFields
            .map { "\($0.key): \($0.value)" }
            .sorted()
            .joined(separator: ", ")

        let bodyStr =
            (try? JSONSerialization.jsonObject(with: data, options: []))
            .flatMap { try? JSONSerialization.data(withJSONObject: $0, options: [.prettyPrinted]) }
            .flatMap { String(data: $0, encoding: .utf8) }
        ?? (String(data: data, encoding: .utf8) ?? "<\(data.count) bytes>")

        logger.debug("""
        ⬅️ Status: \(http.statusCode, privacy: .public)
        Response Headers: [\(headers, privacy: .public)]
        Response Body:
        \(bodyStr.prefix(4000), privacy: .public)
        """)
    }
    #endif
}
