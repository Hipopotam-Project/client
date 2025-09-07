//
//  FarmApi.swift
//  farmalert
//
//  Created by Nikola Andreev on 7.09.25.
//

import Foundation
import os

// MARK: - Request DTO (matches your curl)
struct FarmRegistrationRequest: Codable {
    let location_field: [[Double]]   // [[swLat, swLon], [neLat, neLon]]
    let name: String
    let email: String
    let phone: String
    let edur_rogat: Int
    let dreben_rogat: Int
    let svine: Int
    let konevudstvo: Int
    let pticevudstvo: Int
    let workers: Int
}

enum APIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case server(status: Int, message: String?)
    case underlying(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Невалиден адрес за заявката."
        case .invalidResponse: return "Невалиден отговор от сървъра."
        case let .server(status, message):
            return "Сървърна грешка (\(status)). " + (message ?? "")
        case .underlying(let err):
            return err.localizedDescription
        }
    }
}

final class FarmAPI {
    static let shared = FarmAPI()

    // Update this if you switch environments
    private let baseURL = URL(string: "https://api-production-e7f8.up.railway.app")!

    // Debug logger (no-ops in Release)
    #if DEBUG
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "FarmAPI", category: "FarmAPI")
    #endif

    func registerFarm(_ reqBody: FarmRegistrationRequest) async throws {
        let url = baseURL.appendingPathComponent("farm")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Encode body (pretty for logs, compact on the wire)
        let encoder = JSONEncoder()
        if #available(iOS 15.0, *) {
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        } else {
            encoder.outputFormatting = [.sortedKeys]
        }
        request.httpBody = try encoder.encode(reqBody)

        // ---- DEBUG LOG: Outgoing request ----
        #if DEBUG
        logRequest(request, prettyBodyFrom: reqBody)
        #endif

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let http = response as? HTTPURLResponse else {
                #if DEBUG
                logger.error("❌ Invalid response object")
                #endif
                throw APIError.invalidResponse
            }

            // ---- DEBUG LOG: Incoming response ----
            #if DEBUG
            logResponse(http, data: data)
            #endif

            guard (200...299).contains(http.statusCode) else {
                let msg = String(data: data, encoding: .utf8)
                throw APIError.server(status: http.statusCode, message: msg)
            }

            // Success (200) → nothing else to do
        } catch let apiErr as APIError {
            #if DEBUG
            logger.error("❌ APIError: \(apiErr.localizedDescription, privacy: .public)")
            #endif
            throw apiErr
        } catch {
            #if DEBUG
            logger.error("❌ Underlying error: \(error.localizedDescription, privacy: .public)")
            #endif
            throw APIError.underlying(error)
        }
    }

    // MARK: - Debug logging helpers
    #if DEBUG
    private func logRequest(_ req: URLRequest, prettyBodyFrom body: FarmRegistrationRequest) {
        let method = req.httpMethod ?? "GET"
        let urlStr = req.url?.absoluteString ?? "<nil>"

        // Headers (mask sensitive if you add any later)
        let headers = (req.allHTTPHeaderFields ?? [:])
            .map { key, value in
                key.lowercased() == "authorization" ? "\(key): ***" : "\(key): \(value)"
            }
            .sorted()
            .joined(separator: ", ")

        // Pretty body string
        let prettyBody = makePrettyJSONString(fromEncodable: body) ?? "<unprintable body>"

        logger.debug("""
        ➡️ \(method, privacy: .public) \(urlStr, privacy: .public)
        Headers: [\(headers, privacy: .public)]
        Body:
        \(prettyBody, privacy: .public)
        """)
    }

    private func logResponse(_ http: HTTPURLResponse, data: Data) {
        let status = http.statusCode

        let headers = http.allHeaderFields
            .map { "\($0.key): \($0.value)" }
            .sorted()
            .joined(separator: ", ")

        // Try to pretty print JSON; otherwise raw UTF-8 (truncated)
        let bodyStr = makePrettyJSONString(fromData: data)
            ?? String(data: data, encoding: .utf8)
            ?? "<\(data.count) bytes>"

        let truncated = truncate(bodyStr, limit: 4000) // avoid flooding console

        logger.debug("""
        ⬅️ Status: \(status, privacy: .public)
        Response Headers: [\(headers, privacy: .public)]
        Response Body:
        \(truncated, privacy: .public)
        """)
    }

    private func makePrettyJSONString<T: Encodable>(fromEncodable enc: T) -> String? {
        do {
            let encPretty = JSONEncoder()
            if #available(iOS 15.0, *) {
                encPretty.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            } else {
                encPretty.outputFormatting = [.prettyPrinted, .sortedKeys]
            }
            let data = try encPretty.encode(enc)
            return String(data: data, encoding: .utf8)
        } catch {
            return nil
        }
    }

    private func makePrettyJSONString(fromData data: Data) -> String? {
        guard
            let obj = try? JSONSerialization.jsonObject(with: data, options: []),
            JSONSerialization.isValidJSONObject(obj),
            let pretty = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted])
        else { return nil }
        return String(data: pretty, encoding: .utf8)
    }

    private func truncate(_ s: String, limit: Int) -> String {
        guard s.count > limit else { return s }
        let endIdx = s.index(s.startIndex, offsetBy: limit)
        return s[s.startIndex..<endIdx] + "…"
    }
    #endif
}
public protocol EquatableBytes: Equatable {
    
}
