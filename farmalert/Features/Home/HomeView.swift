//
//  HomeView.swift
//  farmalert
//
//  Created by Nikola Andreev on 7.09.25.
//


import SwiftUI

struct HomeView: View {
    @ObservedObject private var auth = AuthStore.shared

    var body: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 12)

            Image("AppLogo")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 100)
                .accessibilityHidden(true)

            Text("Добре дошли!")
                .font(.title.bold())

            if let email = auth.userEmail ?? AuthStore.shared.userEmail {
                Text(email).font(.subheadline).foregroundStyle(.secondary)
            }

            Text("Това е защитен екран. Достъпен само за удостоверени потребители.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            Spacer()

            Button("Изход") {
                Haptics.tap()
                AuthStore.shared.logout()
            }
            .buttonStyle(OutlineSecondaryButtonStyle())
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 20)
        .navigationTitle("Начало")
        .navigationBarTitleDisplayMode(.inline)
    }
}
