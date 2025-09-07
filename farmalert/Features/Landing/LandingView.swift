import SwiftUI

struct LandingView: View {
    // Inject actions so you can navigate later
    var onLoginTap: () -> Void = {}
    var onRegisterTap: () -> Void = {}

    var body: some View {
        ZStack {
            BackgroundGradient()

            VStack(spacing: 0) {
                // TOP HALF — logo + headings
                VStack(spacing: 20) {
                    Image("AppLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 160, maxHeight: 160) // a bit larger, still safe on small phones
                        .accessibilityLabel("Лого на приложението")

                    VStack(spacing: 8) {
                        Text("Добре дошли")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .multilineTextAlignment(.center)

                        Text("Когато огънят е близо, ние сме още по-близо")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 460)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 48)

                Spacer(minLength: 24)

                // SMALLER FEATURE LIST (to leave more room for the logo)
                HighlightsCardSmall()
                    .padding(.horizontal, 24)

                Spacer(minLength: 0)
            }
        }
        // Sticky bottom action bar
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomActions(onLoginTap: onLoginTap, onRegisterTap: onRegisterTap)
                .background(.thinMaterial)
                .overlay(Divider(), alignment: .top)
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

// MARK: - Subviews

private struct BackgroundGradient: View {
    var body: some View {
        LinearGradient(
            gradient: Gradient(colors: [
                Color(uiColor: .systemBackground),
                Color(uiColor: .secondarySystemBackground)
            ]),
            startPoint: .top, endPoint: .bottom
        )
        .overlay(
            RadialGradient(
                colors: [
                    Color("BrandPrimary", bundle: .main).opacity(0.12),
                    .clear
                ],
                center: .top,
                startRadius: 20,
                endRadius: 420
            )
        )
        .ignoresSafeArea()
    }
}

/// Smaller, cleaner feature list so the logo comfortably fits in the top half.
private struct HighlightsCardSmall: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            FeatureRow(title: "Информация за активни огнища", systemImage: "flame.fill")
            FeatureRow(title: "Потенциална опасност от пожар", systemImage: "exclamationmark.triangle.fill")
            FeatureRow(title: "Мрежа от доброволци", systemImage: "person.3.fill")
        }
        .font(.footnote) // smaller than before
        .foregroundStyle(.primary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16) // tighter padding
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.secondary.opacity(0.15), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("""
        Предимства: Информация за активни огнища, Потенциална опасност от пожар, Мрежа от доброволци.
        """)
    }
}

private struct FeatureRow: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .imageScale(.medium)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 22, height: 22, alignment: .center)

            Text(title)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct BottomActions: View {
    var onLoginTap: () -> Void
    var onRegisterTap: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Button("Влез във Ферма") {
                Haptics.tap()
                onLoginTap()
            }
            .buttonStyle(FilledPrimaryButtonStyle())

            Button("Регистрирай ферма") {
                Haptics.tap()
                onRegisterTap()
            }
            .buttonStyle(OutlineSecondaryButtonStyle())
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 24)
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Previews
#Preview {
    Group {
        LandingView()
            .preferredColorScheme(.light)

        LandingView()
            .preferredColorScheme(.dark)
    }
}
