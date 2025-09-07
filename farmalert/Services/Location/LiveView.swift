import SwiftUI
import CoreLocation

// Config
private let FIRMS_API_KEY = "a4ea9f5afb0b12f1e948a47124b75dc8"
private let BBOX_BG = (22.0, 41.0, 28.0, 44.0)

// Keychain + (optional) cookie host to clear refresh cookies on logout
private let KC_SERVICE = "farmalert.auth"
private let KC_ACCOUNT = "accessToken"
private let API_COOKIE_HOST = "api-production-e7f8.up.railway.app"

struct LiveView: View {
    var onUnauthenticated: () -> Void
    var onLogout: () -> Void                 // ⬅️ NEW: logout handler

    @StateObject private var location = LocationManager()
    @State private var firmsAnnotations: [FIRMSAnnotation] = []
    @State private var errorText: String?
    @State private var didLoadFIRMS = false

    var body: some View {
        ZStack {
            LiveMapView(location: location, annotations: firmsAnnotations)
                .ignoresSafeArea()

            // Permission / error banners — top center
            VStack(spacing: 8) {
                switch location.authorizationStatus {
                case .notDetermined:
                    PermBanner(
                        text: "Нуждаем се от достъп до вашата локация, за да я покажем на картата.",
                        primary: ("Дай достъп", { location.requestWhenInUse() }),
                        secondary: nil
                    )
                case .denied, .restricted:
                    PermBanner(
                        text: "Достъпът до локация е отказан. Разрешете достъп от „Настройки“ → „Поверителност“ → „Местоположение“.",
                        primary: ("Отвори Настройки", {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }),
                        secondary: ("Опитай отново", { location.requestWhenInUse() })
                    )
                default:
                    EmptyView()
                }

                if let err = errorText {
                    Text(err)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .padding(10)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .padding(.top, 12)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

            // 🔘 Top-right logout button
            VStack {
                HStack {
                    Spacer()
                    CircleIconButton(systemName: "arrow.right.circle.fill") {
                        Haptics.tap()
                        // Clear token
                        KeychainHelper.delete(service: KC_SERVICE, account: KC_ACCOUNT)
                        // Clear API cookies (refresh token) if any
                        HTTPCookieStorage.shared.cookies?
                            .filter { $0.domain.contains(API_COOKIE_HOST) }
                            .forEach { HTTPCookieStorage.shared.deleteCookie($0) }
                        onLogout()
                    }
                    .accessibilityLabel("Изход")
                }
                .padding(.top, 12)
                .padding(.trailing, 12)
                Spacer()
            }
        }
        .navigationTitle("Live View")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            // Auth guard
            if KeychainHelper.getString(service: KC_SERVICE, account: KC_ACCOUNT) == nil {
                onUnauthenticated()
                return
            }
            location.requestWhenInUse()
            if !didLoadFIRMS {
                didLoadFIRMS = true
                Task { await loadFIRMS() } // auto-load once
            }
        }
    }

    private func loadFIRMS() async {
        do {
            let raw = try await FIRMSService.fetchPoints(apiKey: FIRMS_API_KEY, bbox: BBOX_BG, days: 2)
            let unique = deduplicate(points: raw)
            let anns = unique.map { FIRMSAnnotation(point: $0) }
            await MainActor.run {
                self.firmsAnnotations = anns
                self.errorText = nil
            }
        } catch {
            await MainActor.run { self.errorText = error.localizedDescription }
        }
    }

    private func deduplicate(points: [FIRMSPoint]) -> [FIRMSPoint] {
        func ts(_ p: FIRMSPoint) -> Int64 {
            let d = Int64(p.acq_date.replacingOccurrences(of: "-", with: "")) ?? 0
            let t = Int64(Int(p.acq_time) ?? 0)
            return d * 10_000 + t
        }
        var best: [String: FIRMSPoint] = [:]
        for p in points {
            let key = String(format: "%.4f,%.4f", p.latitude, p.longitude)
            if let prev = best[key] {
                let t1 = ts(prev), t2 = ts(p)
                if t2 > t1 || (t2 == t1 && (p.frp ?? -1) > (prev.frp ?? -1)) {
                    best[key] = p
                }
            } else {
                best[key] = p
            }
        }
        return Array(best.values)
    }
}

// Minimal circular framed icon button
private struct CircleIconButton: View {
    let systemName: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 36, height: 36)
                .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
        .background(.ultraThinMaterial)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Color.secondary.opacity(0.25), lineWidth: 1))
        .shadow(radius: 1, y: 1)
    }
}

private struct PermBanner: View {
    let text: String
    let primary: (title: String, action: () -> Void)?
    let secondary: (title: String, action: () -> Void)?

    var body: some View {
        VStack(spacing: 8) {
            Text(text)
                .font(.footnote)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
            HStack(spacing: 8) {
                if let secondary {
                    Button(secondary.title, action: secondary.action)
                        .buttonStyle(OutlineSecondaryButtonStyle())
                }
                if let primary {
                    Button(primary.title, action: primary.action)
                        .buttonStyle(FilledPrimaryButtonStyle())
                }
            }
        }
        .padding(.vertical, 10)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(radius: 2, y: 1)
    }
}
