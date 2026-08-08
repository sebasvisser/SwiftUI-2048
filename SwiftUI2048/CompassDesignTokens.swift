//
//  CompassDesignTokens.swift
//  SwiftUI2048
//
//  Compass Design System — Mediterranean-inspired tokens.
//  Single source of truth for colors, typography, spacing, radii, shadows, and motion.
//
//  Usage: Never hardcode colors, fonts, spacing, or radii in views.
//  Always reference Color.Compass.*, Font.Compass.*, CGFloat.Compass.*, etc.
//

import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - Primitive Colors (Tier 1 — internal only)

private enum ColorPrimitive {
    // Aegean blues
    static let navy900   = Color(hex: "#0D2D42")
    static let navy700   = Color(hex: "#1B4965")
    static let navy500   = Color(hex: "#2D6A8F")
    static let aegean500 = Color(hex: "#0077B6")
    static let aegean300 = Color(hex: "#48CAE4")
    static let sky200    = Color(hex: "#CAF0F8")
    static let sky100    = Color(hex: "#E8F8FD")

    // Warm neutrals
    static let sand50    = Color(hex: "#FAFBFC")
    static let sand100   = Color(hex: "#F5F5F0")
    static let cream50   = Color(hex: "#FFF8F0")
    static let white     = Color(hex: "#FFFFFF")

    // Accent pigments
    static let gold500   = Color(hex: "#F4B942")
    static let gold300   = Color(hex: "#FAD87A")
    static let terra700  = Color(hex: "#A04820")
    static let terra600  = Color(hex: "#C45B28")
    static let terra400  = Color(hex: "#E07848")
    static let coral500  = Color(hex: "#D95B43")
    static let olive700  = Color(hex: "#4A6B28")
    static let olive500  = Color(hex: "#6B8F3C")
    static let olive300  = Color(hex: "#92B85A")
    static let plum500   = Color(hex: "#7B4FA2")
    static let aegean200 = Color(hex: "#6AD8F0")

    // Dark mode surfaces
    static let ink900    = Color(hex: "#0F1923")
    static let ink800    = Color(hex: "#121D27")
    static let ink700    = Color(hex: "#182430")
    static let ink600    = Color(hex: "#1E2D3A")
    static let ink500    = Color(hex: "#243340")
    static let ink400    = Color(hex: "#2D3F4E")

    // Semantic grays
    static let gray900   = Color(hex: "#1A1A1A")
    static let gray700   = Color(hex: "#546978")
    static let gray500   = Color(hex: "#8B95A2")
    static let gray300   = Color(hex: "#C8CDD3")
    static let gray100   = Color(hex: "#E2E6EA")
    static let gray50    = Color(hex: "#F4F5F6")
}

// MARK: - Color.Compass (Tier 2 — Semantic Tokens)

extension Color {
    enum Compass {
        // MARK: Surfaces
        static let surfacePrimary = Color.adaptive(
            light: ColorPrimitive.sand50,
            dark: ColorPrimitive.ink900
        )
        static let surfaceElevated = Color.adaptive(
            light: ColorPrimitive.white,
            dark: ColorPrimitive.ink800
        )
        static let surfaceSecondary = Color.adaptive(
            light: ColorPrimitive.sand100,
            dark: ColorPrimitive.ink700
        )
        static let surfaceWarm = Color.adaptive(
            light: ColorPrimitive.cream50,
            dark: Color(hex: "#1A1510")
        )
        static let surfaceAccent = Color.adaptive(
            light: ColorPrimitive.sky100,
            dark: Color(hex: "#0A1F2E")
        )

        // MARK: Text
        static let textPrimary = Color.adaptive(
            light: ColorPrimitive.navy700,
            dark: Color(hex: "#E8F0F5")
        )
        static let textSecondary = Color.adaptive(
            light: ColorPrimitive.gray700,
            dark: Color(hex: "#A8B5BF")
        )
        static let textTertiary = Color.adaptive(
            light: ColorPrimitive.gray500,
            dark: Color(hex: "#7B8D9A")
        )
        static let textDisabled = Color.adaptive(
            light: ColorPrimitive.gray300,
            dark: Color(hex: "#4A5A67")
        )
        static let textInverse = Color.adaptive(
            light: ColorPrimitive.white,
            dark: ColorPrimitive.navy700
        )
        static let textLink = Color.adaptive(
            light: ColorPrimitive.aegean500,
            dark: ColorPrimitive.aegean300
        )
        static let textOnAccent = ColorPrimitive.white
        static let textOnGold = ColorPrimitive.navy700

        // MARK: Interactive
        static let interactivePrimary = Color.adaptive(
            light: ColorPrimitive.aegean500,
            dark: ColorPrimitive.aegean300
        )
        static let interactivePrimaryPressed = Color.adaptive(
            light: Color(hex: "#005A8A"),
            dark: Color(hex: "#6AD8F0")
        )
        static let interactivePrimarySubtle = Color.adaptive(
            light: ColorPrimitive.sky200,
            dark: Color(hex: "#0D2A3D")
        )
        static let interactiveSecondary = Color.adaptive(
            light: ColorPrimitive.navy700,
            dark: Color(hex: "#E8F0F5")
        )
        static let interactiveDestructive = ColorPrimitive.coral500
        static let interactiveDisabled = Color.adaptive(
            light: ColorPrimitive.gray300,
            dark: Color(hex: "#4A5A67")
        )

        // MARK: Borders
        static let borderDefault = Color.adaptive(
            light: ColorPrimitive.gray100,
            dark: ColorPrimitive.ink500
        )
        static let borderSubtle = Color.adaptive(
            light: Color(hex: "#EEF1F4"),
            dark: ColorPrimitive.ink600
        )
        static let borderStrong = Color.adaptive(
            light: ColorPrimitive.gray300,
            dark: Color(hex: "#3D5060")
        )
        static let borderFocus = Color.adaptive(
            light: ColorPrimitive.aegean500,
            dark: ColorPrimitive.aegean300
        )

        // MARK: Status
        static let statusSuccess = Color.adaptive(
            light: ColorPrimitive.olive500,
            dark: ColorPrimitive.olive300
        )
        static let statusSuccessSubtle = Color.adaptive(
            light: Color(hex: "#E8F5E9"),
            dark: Color(hex: "#0A1F0D")
        )
        static let statusWarning = ColorPrimitive.gold500
        static let statusWarningSubtle = Color.adaptive(
            light: Color(hex: "#FFF8E1"),
            dark: Color(hex: "#1A1500")
        )
        static let statusError = ColorPrimitive.coral500
        static let statusErrorSubtle = Color.adaptive(
            light: Color(hex: "#FDECEA"),
            dark: Color(hex: "#200A07")
        )
        static let statusInfo = Color.adaptive(
            light: ColorPrimitive.aegean500,
            dark: ColorPrimitive.aegean300
        )

        // MARK: Brand (stable across modes)
        static let gold       = ColorPrimitive.gold500
        static let terracotta = ColorPrimitive.terra600
        static let coral      = ColorPrimitive.coral500
        static let olive      = ColorPrimitive.olive500

        // MARK: Game Palette (stable accents for game pieces & illustrations)
        // Named shades of the brand pigments so game art never hardcodes hex.
        static let aegean          = ColorPrimitive.aegean500
        static let aegeanLight     = ColorPrimitive.aegean300
        static let aegeanGlow      = ColorPrimitive.aegean200
        static let skyPale         = ColorPrimitive.sky200
        static let skyMist         = ColorPrimitive.sky100
        static let navy            = ColorPrimitive.navy700
        static let navyMid         = ColorPrimitive.navy500
        static let navyDeep        = ColorPrimitive.navy900
        static let goldLight       = ColorPrimitive.gold300
        static let terracottaLight = ColorPrimitive.terra400
        static let terracottaDeep  = ColorPrimitive.terra700
        static let oliveLight      = ColorPrimitive.olive300
        static let oliveDeep       = ColorPrimitive.olive700
        static let plum            = ColorPrimitive.plum500
    }
}

// MARK: - Adaptive Color Helper

extension Color {
    /// Resolves per appearance rather than per launch, so a token follows the
    /// system when the user flips light/dark mid-session. UIKit and AppKit each
    /// need their own dynamic colour; the macOS target is native, not Catalyst.
    static func adaptive(light: Color, dark: Color) -> Color {
        #if canImport(UIKit)
        return Color(UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(dark)
                : UIColor(light)
        })
        #elseif canImport(AppKit)
        return Color(NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                ? NSColor(dark)
                : NSColor(light)
        })
        #else
        return light
        #endif
    }
}

// MARK: - Hex Initializer

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}

// MARK: - Font.Compass (Typography)

extension Font {
    enum Compass {
        // Display — Playfair Display (fallback: serif)
        static let display       = Font.system(.largeTitle, design: .serif).weight(.bold)
        static let heroTitle     = Font.system(size: 34, weight: .bold, design: .serif)
        static let sectionTitle  = Font.system(size: 28, weight: .bold, design: .serif)
        static let cardTitle     = Font.system(size: 22, weight: .semibold, design: .serif)
        static let cardSubtitle  = Font.system(size: 18, weight: .semibold, design: .serif)
        static let overviewValue = Font.system(size: 20, weight: .semibold, design: .serif)

        // Labels — system semibold (Montserrat fallback)
        static let eyebrow = Font.system(size: 11, weight: .semibold)
        static let tag     = Font.system(size: 10, weight: .semibold)
        static let navLink = Font.system(size: 11, weight: .semibold)

        // Body — system rounded (Lato fallback)
        static let body          = Font.system(size: 17, weight: .regular, design: .rounded)
        static let bodySmall     = Font.system(size: 15, weight: .regular, design: .rounded)
        static let caption       = Font.system(size: 13, weight: .regular, design: .rounded)
        static let captionStrong = Font.system(size: 13, weight: .bold, design: .rounded)
        static let label         = Font.system(size: 12, weight: .regular, design: .rounded)
    }
}

// MARK: - Text Style Modifiers

struct EyebrowStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.Compass.eyebrow)
            .tracking(1.5)
            .textCase(.uppercase)
            .foregroundStyle(Color.Compass.interactivePrimary)
    }
}

struct TagStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.Compass.tag)
            .tracking(0.8)
            .textCase(.uppercase)
    }
}

extension View {
    func compassEyebrow() -> some View { modifier(EyebrowStyle()) }
    func compassTag() -> some View { modifier(TagStyle()) }
}

// MARK: - Spacing (4pt grid)

extension CGFloat {
    enum Compass {
        static let xxs:       CGFloat = 2
        static let xs:        CGFloat = 4
        static let sm:        CGFloat = 8
        static let md:        CGFloat = 12
        static let base:      CGFloat = 16
        static let lg:        CGFloat = 20
        static let xl:        CGFloat = 24
        static let xxl:       CGFloat = 32
        static let xxxl:      CGFloat = 40
        static let section:   CGFloat = 48
        static let sectionLg: CGFloat = 64
        static let hero:      CGFloat = 80
    }
}

// MARK: - Corner Radii

extension CGFloat {
    enum CompassRadius {
        static let xs:   CGFloat = 4
        static let sm:   CGFloat = 8
        static let md:   CGFloat = 12
        static let lg:   CGFloat = 20
        static let xl:   CGFloat = 28
        static let xxl:  CGFloat = 36
    }
}

// MARK: - Shadows

enum CompassShadowLevel { case sm, md, lg, xl }

struct CompassShadowModifier: ViewModifier {
    let level: CompassShadowLevel
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let color = scheme == .dark
            ? Color.black
            : Color(hex: "#1B4965")

        switch level {
        case .sm:
            content.shadow(color: color.opacity(0.08), radius: 3, x: 0, y: 1)
        case .md:
            content.shadow(color: color.opacity(0.10), radius: 12, x: 0, y: 4)
        case .lg:
            content.shadow(color: color.opacity(0.12), radius: 30, x: 0, y: 8)
        case .xl:
            content.shadow(color: color.opacity(0.15), radius: 60, x: 0, y: 20)
        }
    }
}

extension View {
    func compassShadow(_ level: CompassShadowLevel = .sm) -> some View {
        modifier(CompassShadowModifier(level: level))
    }
}

// MARK: - Animation Presets

extension Animation {
    enum Compass {
        static let standard   = Animation.spring(response: 0.35, dampingFraction: 0.8)
        static let snappy     = Animation.snappy(duration: 0.3)
        static let expressive = Animation.bouncy(duration: 0.5)
        static let smooth     = Animation.smooth(duration: 0.4)
        static let micro      = Animation.spring(response: 0.2, dampingFraction: 0.9)

        static func stagger(index: Int) -> Animation {
            .spring(response: 0.35, dampingFraction: 0.8)
             .delay(Double(index) * 0.05)
        }
    }
}

// MARK: - Scroll Reveal

struct CompassScrollReveal: ViewModifier {
    let index: Int
    @State private var isVisible = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(isVisible || reduceMotion ? 1 : 0)
            .offset(y: isVisible || reduceMotion ? 0 : 24)
            .animation(.Compass.standard.delay(Double(index) * 0.05), value: isVisible)
            .onAppear { isVisible = true }
    }
}

extension View {
    func compassReveal(index: Int = 0) -> some View {
        modifier(CompassScrollReveal(index: index))
    }
}

// MARK: - Gradient Presets

extension LinearGradient {
    static let aegeanSea = LinearGradient(
        colors: [Color(hex: "#0077B6"), Color(hex: "#48CAE4"), Color(hex: "#CAF0F8")],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    static let sunset = LinearGradient(
        colors: [Color.Compass.gold, Color.Compass.terracotta],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
}

// MARK: - Icon Container

struct CompassIconContainer: View {
    let icon: String
    let tintColor: Color
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.55, weight: .medium))
            .foregroundStyle(tintColor)
            .frame(width: size, height: size)
            .background(tintColor.opacity(0.12), in: RoundedRectangle(cornerRadius: size * 0.3))
    }
}

// MARK: - Section Header

struct CompassSectionHeader: View {
    let eyebrow: String
    let title: String
    var description: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: .Compass.md) {
            HStack(spacing: .Compass.md) {
                Text(eyebrow)
                    .compassEyebrow()

                Rectangle()
                    .fill(Color.Compass.borderSubtle)
                    .frame(height: 1)
            }

            Text(title)
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)

            if let description {
                Text(description)
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textSecondary)
                    .frame(maxWidth: 600, alignment: .leading)
            }
        }
    }
}

// MARK: - Adaptive Layout

struct AdaptiveHStack<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        let isAccessibility = typeSize >= .accessibility1
        let layout = isAccessibility
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: .Compass.sm))
            : AnyLayout(HStackLayout(alignment: .center, spacing: .Compass.sm))

        layout { content }
    }
}
