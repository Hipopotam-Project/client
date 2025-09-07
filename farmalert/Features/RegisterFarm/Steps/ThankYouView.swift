//
//  ThankYouView.swift
//  farmalert
//
//  Created by Nikola Andreev on 7.09.25.
//


import SwiftUI

struct ThankYouView: View {
    var body: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 24)

            // App logo
            Image("AppLogo")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 140, maxHeight: 140)
                .accessibilityLabel("Лого на приложението")

            // Title
            Text("Благодарим Ви за доверието")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            // Description
            Text("Нашият екип ще се свърже с вас до 3 работни дни чрез e-mail")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            // Contact card
            ContactCard()

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 20)
        .background(
            LinearGradient(
                colors: [Color(uiColor: .systemBackground), Color(uiColor: .secondarySystemBackground)],
                startPoint: .top, endPoint: .bottom
            )
        )
        .navigationBarBackButtonHidden(true) // optional: prevents going back into the wizard
        .navigationTitle("Регистрация")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ContactCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Свържете се с нас", systemImage: "envelope.fill")
                .font(.subheadline.bold())

            // mailto link
            Link("farmalert@gmail.com", destination: URL(string: "mailto:farmalert@gmail.com")!)
                .font(.body)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.secondary.opacity(0.15), lineWidth: 1)
        )
        .padding(.horizontal, 4)
    }
}
