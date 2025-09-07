import Foundation
import os

// MARK: - Register DTOs (already used)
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

// MARK: - Login DTOs (NEW)
struct LoginRequest: Codable {
    let email: String
    let password: String
}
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

enum AuthAPIError: LocalizedError {
    case invalidResponse
    case server(status: Int, message: String?)
    case underlying(Error)

    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "Невалиден отговор от сървъра."
        case let .server(status, message):
            return "Сървърна грешка (\(status)). " + (message ?? "")
        case .underlying(let err):
            return err.localizedDescription
        }
    }
}

final class AuthAPI {
    static let shared = AuthAPI()

    // Change if you have a global prefix (e.g. /api)
    private let baseURL = URL(string: "https://api-production-e7f8.up.railway.app")!

    // URLSession with timeouts
    private lazy var session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 15
        cfg.timeoutIntervalForResource = 30
        return URLSession(configuration: cfg)
    }()

    #if DEBUG
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "AuthAPI", category: "AuthAPI")
    #endif

    // MARK: - Farmer Register (existing)
    func registerFarmer(_ body: FarmerRegisterRequest) async throws -> FarmerRegisterResponse {
        let url = baseURL.appendingPathComponent("auth/register") // or "api/auth/register"
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let enc = JSONEncoder()
        if #available(iOS 15, *) { enc.outputFormatting = [.sortedKeys, .withoutEscapingSlashes] }
        else { enc.outputFormatting = [.sortedKeys] }
        req.httpBody = try enc.encode(body)

        #if DEBUG
        logRequest(req, masking: ["password"])
        #endif

        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw AuthAPIError.invalidResponse }

        #if DEBUG
        logResponse(http, data: data)
        #endif

        guard http.isSuccess else {
            let msg = Self.extractServerMessage(from: data)
            throw AuthAPIError.server(status: http.statusCode, message: msg)
        }

        return try JSONDecoder().decode(FarmerRegisterResponse.self, from: data)
    }

    // MARK: - Login (NEW)
    func login(_ body: LoginRequest) async throws -> LoginResponse {
        let url = baseURL.appendingPathComponent("auth/login") // or "api/auth/login"
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let enc = JSONEncoder()
        if #available(iOS 15, *) { enc.outputFormatting = [.sortedKeys, .withoutEscapingSlashes] }
        else { enc.outputFormatting = [.sortedKeys] }
        req.httpBody = try enc.encode(body)

        #if DEBUG
        logRequest(req, masking: ["password"])
        #endif

        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw AuthAPIError.invalidResponse }

        #if DEBUG
        logResponse(http, data: data)
        #endif

        // ✅ accept 2xx (200–299), so 201 Created is OK too
        guard http.isSuccess else {
            let msg = Self.extractServerMessage(from: data)
            throw AuthAPIError.server(status: http.statusCode, message: msg)
        }

        return try JSONDecoder().decode(LoginResponse.self, from: data)
    }

    // MARK: - Helpers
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

    #if DEBUG
    private func logRequest(_ req: URLRequest, masking: [String] = []) {
        let method = req.httpMethod ?? "GET"
        let urlStr = req.url?.absoluteString ?? "<nil>"
        let headers = (req.allHTTPHeaderFields ?? [:])
            .map { k, v in k.lowercased() == "authorization" ? "\(k): ***" : "\(k): \(v)" }
            .sorted()
            .joined(separator: ", ")
        var bodyPreview = "<no body>"
        if let body = req.httpBody {
            if var obj = try? JSONSerialization.jsonObject(with: body, options: []) as? [String: Any] {
                for key in masking { if obj[key] != nil { obj[key] = "****" } }
                if let pretty = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted]),
                   let s = String(data: pretty, encoding: .utf8) { bodyPreview = s }
            } else {
                bodyPreview = String(data: body, encoding: .utf8) ?? "<\(body.count) bytes>"
            }
        }
        logger.debug("""
        ➡️ \(method, privacy: .public) \(urlStr, privacy: .public)
        Headers: [\(headers, privacy: .public)]
        Body:
        \(bodyPreview, privacy: .public)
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

// MARK: - Small convenience
private extension HTTPURLResponse {
    var isSuccess: Bool { (200...299).contains(statusCode) }
}
