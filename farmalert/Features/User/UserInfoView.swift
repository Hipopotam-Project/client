import SwiftUI

// Същите Keychain константи, които ползваш другаде
private let KC_SERVICE = "farmalert.auth"
private let KC_ACCOUNT = "accessToken"

struct UserInfoView: View {
    var onSignOut: () -> Void

    @State private var name: String? = nil
    @State private var email: String? = nil
    @State private var phone: String? = nil

    @State private var farmName: String? = nil
    @State private var farmWorkers: Int? = nil
    @State private var farmJoinCode: String? = nil

    @State private var errorText: String? = nil
    @State private var isLoading = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {

                // Заглавие + икона
                HStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(.primary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Потребител").font(.title3.bold())
                        Text("Най-важната информация").font(.footnote).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                // Профил
                Card {
                    Label("Профил", systemImage: "person.fill")
                        .font(.subheadline.bold())
                    KeyValueRow(key: "Име", value: name)
                    KeyValueRow(key: "Имейл", value: email)
                    KeyValueRow(key: "Телефон", value: phone)
                }

                // Ферма
                Card {
                    Label("Ферма", systemImage: "leaf.fill")
                        .font(.subheadline.bold())
                    KeyValueRow(key: "Име на ферма", value: farmName)
                    KeyValueRow(key: "Брой работници", value: farmWorkers.map(String.init))
                    KeyValueRow(key: "Код за достъп", value: farmJoinCode)
                }

                if let err = errorText {
                    Text(err)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                }

                // Изход
                Button {
                    Haptics.tap()
                    KeychainHelper.delete(service: KC_SERVICE, account: KC_ACCOUNT)
                    onSignOut()
                } label: {
                    Text("Изход")
                }
                .buttonStyle(OutlineSecondaryButtonStyle())
                .padding(.bottom, 24)
            }
        }
        .overlay {
            if isLoading {
                ProgressView().scaleEffect(1.2)
            }
        }
        .navigationTitle("Потребител")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            loadData()
        }
    }

    // MARK: - Data
    private func loadData() {
        guard let token = KeychainHelper.getString(service: KC_SERVICE, account: KC_ACCOUNT) else {
            onSignOut()
            return
        }

        // 1) Fallback: извади имейл от JWT, ако го има
        if let emailFromJWT = decodeJWTEmail(token) {
            self.email = emailFromJWT
        }

        // 2) Опитай /auth/me (ако бекендът го поддържа). Всички полета са опционални.
        Task {
            await fetchMe(token: token)
        }
    }

    private func fetchMe(token: String) async {
        isLoading = true
        defer { isLoading = false }
        do {
            var req = URLRequest(url: AuthAPI.shared.baseURL.appendingPathComponent("auth/me"))
            req.httpMethod = "GET"
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

            let (data, resp) = try await AuthAPI.shared.session.data(for: req)
            guard let http = resp as? HTTPURLResponse else { throw URLError(.badServerResponse) }
            guard (200...299).contains(http.statusCode) else {
                errorText = String(data: data, encoding: .utf8) ?? "Грешка при заявката."
                return
            }

            if let me = try? JSONDecoder().decode(MeResponse.self, from: data) {
                await MainActor.run {
                    self.name = me.user?.name ?? self.name
                    self.email = me.user?.email ?? self.email
                    self.phone = me.user?.phone ?? self.phone
                    self.farmName = me.farm?.name ?? self.farmName
                    self.farmWorkers = me.farm?.workers ?? self.farmWorkers
                    self.farmJoinCode = me.farm?.joinCode ?? self.farmJoinCode
                }
            }
        } catch {
            await MainActor.run { self.errorText = error.localizedDescription }
        }
    }

    // MARK: - JWT helper: връща само email (String?), без tuple
    private func decodeJWTEmail(_ token: String) -> String? {
        let parts = token.split(separator: ".")
        guard parts.count >= 2 else { return nil }
        let payloadB64 = String(parts[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let padded = payloadB64.padding(
            toLength: ((payloadB64.count + 3) / 4) * 4,
            withPad: "=",
            startingAt: 0
        )
        guard let data = Data(base64Encoded: padded),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return obj["email"] as? String
    }
}

// Лек модел за /auth/me (всичко опционално)
private struct MeResponse: Decodable {
    struct User: Decodable { let id: String?; let email: String?; let name: String?; let phone: String? }
    struct Farm: Decodable { let id: String?; let name: String?; let workers: Int?; let joinCode: String? }
    let user: User?
    let farm: Farm?
}

// UI помощници
private struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.ultraThinMaterial)
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.secondary.opacity(0.15), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal, 16)
    }
}

private struct KeyValueRow: View {
    let key: String
    let value: String?
    var body: some View {
        HStack {
            Text(key).foregroundStyle(.secondary)
            Spacer()
            Text(value ?? "—")
        }.font(.subheadline)
    }
}
