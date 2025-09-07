//
//  ButtonStyles.swift
//  farmalert
//
//  Created by Nikola Andreev on 7.09.25.
//

import SwiftUI

public struct FilledPrimaryButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(resolvePrimaryColor())
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .foregroundStyle(.white)
            .shadow(radius: 4, y: 2)
            .accessibilityAddTraits(.isButton)
    }

    private func resolvePrimaryColor() -> Color {
        // Try asset color first, fallback to accentColor
        if let _ = UIColor(named: "BrandPrimary") {
            return Color("BrandPrimary")
        }
        return .accentColor
    }
}

public struct OutlineSecondaryButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(.secondary.opacity(0.25), lineWidth: 1)
            )
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .foregroundStyle(.primary)
            .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Helpers
private extension Color {
    /// If an asset color with this name exists, use it; otherwise fall back to accentColor.
    var resolveOrAccent: Color {
        #if os(iOS)
        // Attempt to read a concrete UIColor; on failure, use accentColor.
        if let ui = UIColor(self) as UIColor? {
            return Color(ui)
        }
        #endif
        return .accentColor
    }
}
