import SwiftUI

struct ContentView: View {
    @State private var path: [Route] = []

    enum Route: Hashable {
        case registerFarm
        case farmerSignUp
        case login
    }

    var body: some View {
        NavigationStack(path: $path) {
            LandingView(
                onLoginTap: {
                    // Primary CTA on landing → Farmer Sign Up
                    path.append(.farmerSignUp)
                },
                onRegisterTap: {
                    // Multi-step farm registration
                    path.append(.registerFarm)
                }
            )
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .registerFarm:
                    RegisterFarmFlowView()

                case .farmerSignUp:
                    FarmerSignUpView(
                        onSubmit: {
                            // After successful sign-up, go to login (or home if you prefer)
                            path.append(.login)
                        },
                        onSignInTap: {
                            // “Вход” under the submit → push Login
                            path.append(.login)
                        }
                    )

                case .login:
                    LoginView(
                        onSubmit: {
                            // After successful login, go home (or to dashboard)
                            path.removeAll()
                        },
                        onBackToSignUp: {
                            // In login, “Регистрирайте се” → go back to sign-up
                            path.append(.farmerSignUp)
                        }
                    )
                }
            }
        }
    }
}

#Preview { ContentView() }
