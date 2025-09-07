import Foundation
import CoreLocation

struct FIRMSPoint: Hashable {
    let latitude: Double
    let longitude: Double
    let bright_ti4: Double?
    let bright_ti5: Double?
    let scan: Double?
    let track: Double?
    let acq_date: String
    let acq_time: String
    let satellite: String
    let instrument: String
    let confidence: String
    let version: String
    let frp: Double?
    let daynight: String

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

enum FIRMSServiceError: LocalizedError {
    case badURL
    case badResponse
    case http(Int, String?)
    case parse(String)

    var errorDescription: String? {
        switch self {
        case .badURL: return "Невалиден URL за FIRMS."
        case .badResponse: return "Невалиден отговор от FIRMS."
        case .http(let code, let msg): return "FIRMS грешка (\(code)). \(msg ?? "")"
        case .parse(let msg): return "Грешка при парсване на CSV: \(msg)"
        }
    }
}

final class FIRMSService {
    /// Върни точки от FIRMS area API (VIIRS_SNPP_NRT).
    /// - Parameters:
    ///   - apiKey: FIRMS API key (напр. a4ea9f5afb0b12f1e948a47124b75dc8).
    ///   - bbox: (minLon, minLat, maxLon, maxLat), напр. България: (22, 41, 28, 44)
    ///   - days: последните `days` дни (стринг в края на URL-а).
    static func fetchPoints(apiKey: String,
                            bbox: (Double, Double, Double, Double),
                            days: Int = 2) async throws -> [FIRMSPoint] {
        let (minLon, minLat, maxLon, maxLat) = bbox
        guard let url = URL(string:
            "https://firms.modaps.eosdis.nasa.gov/api/area/csv/\(apiKey)/VIIRS_SNPP_NRT/\(minLon),\(minLat),\(maxLon),\(maxLat)/\(days)"
        ) else { throw FIRMSServiceError.badURL }

        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("text/csv", forHTTPHeaderField: "Accept")

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw FIRMSServiceError.badResponse }
        guard (200...299).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8)
            throw FIRMSServiceError.http(http.statusCode, msg)
        }

        guard let csv = String(data: data, encoding: .utf8) else {
            throw FIRMSServiceError.parse("Не може да се декодира отговорът като UTF-8.")
        }
        return parseCSV(csv: csv)
    }

    /// Лек CSV парсер (без сложни кавички, достатъчен за FIRMS).
    private static func parseCSV(csv: String) -> [FIRMSPoint] {
        var lines = csv.split(whereSeparator: \.isNewline).map { String($0) }
        guard !lines.isEmpty else { return [] }
        let header = lines.removeFirst().split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }

        // мап: име на колонка → индекс
        var idx: [String:Int] = [:]
        for (i, h) in header.enumerated() { idx[h] = i }

        func val(_ cols: [String], _ key: String) -> String? {
            guard let i = idx[key], i < cols.count else { return nil }
            let raw = cols[i].trimmingCharacters(in: .whitespaces)
            return raw.isEmpty ? nil : raw
        }

        func dbl(_ cols: [String], _ key: String) -> Double? {
            guard let s = val(cols, key) else { return nil }
            return Double(s)
        }

        var out: [FIRMSPoint] = []
        out.reserveCapacity(lines.count)

        for line in lines {
            // FIRMS CSV използва запетаи и без кавички за посочените полета.
            let cols = line.split(separator: ",", omittingEmptySubsequences: false).map { String($0) }
            guard
                let lat = dbl(cols, "latitude"),
                let lon = dbl(cols, "longitude"),
                let acq_date = val(cols, "acq_date"),
                let acq_time = val(cols, "acq_time"),
                let satellite = val(cols, "satellite"),
                let instrument = val(cols, "instrument"),
                let confidence = val(cols, "confidence"),
                let version = val(cols, "version"),
                let daynight = val(cols, "daynight")
            else { continue }

            let point = FIRMSPoint(
                latitude: lat,
                longitude: lon,
                bright_ti4: dbl(cols, "bright_ti4"),
                bright_ti5: dbl(cols, "bright_ti5"),
                scan: dbl(cols, "scan"),
                track: dbl(cols, "track"),
                acq_date: acq_date,
                acq_time: acq_time,
                satellite: satellite,
                instrument: instrument,
                confidence: confidence,
                version: version,
                frp: dbl(cols, "frp"),
                daynight: daynight
            )
            out.append(point)
        }
        return out
    }
}
