import SwiftUI

struct ContentView: View {
    @State private var path: [Route] = []
    @State private var isAuthenticated: Bool
    @Environment(\.scenePhase) private var scenePhase

    enum Route: Hashable {
        case registerFarm
        case farmerSignUp
        case login
        case live
    }

    init() {
        // Read token from Keychain to decide initial root
        let hasToken = KeychainHelper.getString(service: "farmalert.auth", account: "accessToken") != nil
        _isAuthenticated = State(initialValue: hasToken)
    }

    var body: some View {
        NavigationStack(path: $path) {
            if isAuthenticated {
                // 🔒 Protected root
                LiveView(
                    onUnauthenticated: {
                        isAuthenticated = false
                        path.removeAll()
                    },
                    onLogout: {
                        isAuthenticated = false
                        path.removeAll()
                    }
                )
                .navigationBarBackButtonHidden(true)
            } else {
                // 🌐 Public root
                LandingView(
                    onLoginTap: { path.append(.farmerSignUp) },
                    onRegisterTap: { path.append(.registerFarm) }
                )
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .registerFarm:
                        RegisterFarmFlowView()

                    case .farmerSignUp:
                        FarmerSignUpView(
                            onSubmit: {
                                // token saved in VM → go to protected
                                isAuthenticated = true
                                path = [.live]
                            },
                            onSignInTap: {
                                path.append(.login)
                            }
                        )

                    case .login:
                        LoginView(
                            onSubmit: {
                                // token saved in VM → go to protected
                                isAuthenticated = true
                                path = [.live]
                            },
                            onBackToSignUp: {
                                path.append(.farmerSignUp)
                            }
                        )

                    case .live:
                        LiveView(
                            onUnauthenticated: {
                                isAuthenticated = false
                                path.removeAll()
                            },
                            onLogout: {
                                isAuthenticated = false
                                path.removeAll()
                            }
                        )
                        .navigationBarBackButtonHidden(true)
                    }
                }
            }
        }
        // Re-check token each time app becomes active (after kill/relaunch)
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                let hasToken = KeychainHelper.getString(service: "farmalert.auth", account: "accessToken") != nil
                if hasToken != isAuthenticated {
                    isAuthenticated = hasToken
                    if hasToken { path = [.live] } else { path.removeAll() }
                }
            }
        }
    }
}

#Preview { ContentView() }
