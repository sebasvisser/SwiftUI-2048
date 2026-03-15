//
//  StandardGameComponents.swift
//  SwiftUI2048
//
//  Standardized UI components for all games.
//

// TODO: [Compass Design System] This file is the HIGHEST PRIORITY for migration.
// All shared components here feed every game view in the app.
//
// PREREQUISITE: Create new file CompassDesignTokens.swift with:
//   - Color.Compass namespace (surfacePrimary, textPrimary, interactivePrimary, etc.)
//   - Font.Compass namespace (display, sectionTitle, cardTitle, eyebrow, body, etc.)
//   - CGFloat.Compass spacing scale (xxs=2, xs=4, sm=8, md=12, base=16, lg=20, xl=24, xxl=32, section=48)
//   - CGFloat.CompassRadius scale (xs=4, sm=8, md=12, lg=20, xl=28)
//   - CompassShadowLevel modifier (.sm, .md, .lg, .xl) with navy-based shadows
//   - Animation.Compass presets (standard, snappy, expressive, smooth, micro)
//   - LinearGradient extensions (.heroOverlay, .aegeanSea, .sunset)
//   - EyebrowStyle & TagStyle ViewModifiers
//   - CompassScrollReveal ViewModifier
//   - CompassIconContainer view
//   - AdaptiveHStack layout helper
//   See: /Users/sebasvisser/WebstormProjects/xcode/MediterraneanDesignSystem.md

import SwiftUI

// MARK: - Shared Game Difficulty

/// Standard difficulty levels used by GameBottomControls.
/// Games can use this or their own difficulty enum.
enum GameDifficulty: String, CaseIterable, Sendable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
}

// MARK: - Standard Background

struct GameBackground: View {
    // TODO: [Compass] Replace hardcoded dark gradient with Color.Compass.surfacePrimary
    // Light mode: #FAFBFC, Dark mode: #0F1923 (from surface.primary token)
    // Consider supporting both light and dark mode instead of dark-only
    var body: some View {
        LinearGradient(
            gradient: Gradient(colors: [
                Color(red: 0.10, green: 0.12, blue: 0.16),
                Color(red: 0.15, green: 0.17, blue: 0.22)
            ]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}

// MARK: - Standard Header

struct GameHeader<LeftContent: View, RightContent: View>: View {
    let title: String
    let titleColor: Color
    let leftContent: LeftContent
    let rightContent: RightContent

    init(
        title: String,
        titleColor: Color = .white,
        @ViewBuilder leftContent: () -> LeftContent,
        @ViewBuilder rightContent: () -> RightContent
    ) {
        self.title = title
        self.titleColor = titleColor
        self.leftContent = leftContent()
        self.rightContent = rightContent()
    }

    // TODO: [Compass] Replace font with Font.Compass.sectionTitle (Playfair Display Bold 28pt)
    // TODO: [Compass] Replace .foregroundColor(.white) → Color.Compass.textPrimary
    // TODO: [Compass] Replace shadow with .compassShadow(.md) navy-based shadow
    // TODO: [Compass] Replace .padding(.horizontal, 16) → .padding(.horizontal, .Compass.base)
    var body: some View {
        HStack {
            leftContent
                .frame(width: 70, alignment: .leading)

            Spacer()

            Text(title)
                .font(Font.system(size: 28).weight(.black))
                .foregroundColor(.white)
                .shadow(color: titleColor.opacity(0.5), radius: 10)

            Spacer()

            rightContent
                .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - Score Display

struct ScoreDisplay: View {
    let label: String
    let value: Int
    let color: Color
    let alignment: HorizontalAlignment

    init(label: String, value: Int, color: Color = .white, alignment: HorizontalAlignment = .leading) {
        self.label = label
        self.value = value
        self.color = color
        self.alignment = alignment
    }

    // TODO: [Compass] Label → .compassEyebrow() modifier (Montserrat SemiBold 11pt, uppercase, tracking +1.5)
    // TODO: [Compass] Label color → Color.Compass.textTertiary instead of .white.opacity(0.5)
    // TODO: [Compass] Value font → Font.Compass.overviewValue (Playfair Display SemiBold 20pt)
    // TODO: [Compass] Value color → Color.Compass.textPrimary (default), keep accent override option
    // TODO: [Compass] Replace shadow with .compassShadow(.sm)
    // TODO: [Compass] Spacing 2 → .Compass.xxs
    var body: some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white.opacity(0.5))
            Text("\(value)")
                .font(Font.system(size: 24).weight(.black))
                .foregroundColor(color)
                .shadow(color: color.opacity(0.5), radius: 8)
        }
    }
}

// MARK: - Turn Indicator

struct TurnIndicator: View {
    let text: String
    let color: Color
    let showCircle: Bool

    init(_ text: String, color: Color, showCircle: Bool = true) {
        self.text = text
        self.color = color
        self.showCircle = showCircle
    }

    // TODO: [Compass] Spacing 8 → .Compass.sm
    // TODO: [Compass] Circle shadow → .compassShadow(.sm)
    // TODO: [Compass] Text font → Font.Compass.bodySmall (Lato Regular 15pt)
    // TODO: [Compass] Text color → Color.Compass.textSecondary instead of .white.opacity(0.8)
    var body: some View {
        HStack(spacing: 8) {
            if showCircle {
                Circle()
                    .fill(color)
                    .frame(width: 14, height: 14)
                    .shadow(color: color.opacity(0.8), radius: 4)
            }

            Text(text)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white.opacity(0.8))
        }
    }
}

// MARK: - Game Result View

struct GameResultView: View {
    let text: String
    let color: Color

    // TODO: [Compass] Font → Font.Compass.cardTitle (Playfair Display SemiBold 22pt)
    // TODO: [Compass] Replace color shadow with .compassShadow(.md)
    // TODO: [Compass] Win/Loss colors → Color.Compass.statusSuccess / .statusError
    var body: some View {
        Text(text)
            .font(.system(size: 20, weight: .bold))
            .foregroundColor(color)
            .shadow(color: color.opacity(0.5), radius: 8)
    }
}

// MARK: - Standard Bottom Controls

struct GameBottomControls: View {
    let difficulty: GameDifficulty
    let onDifficultyChange: (GameDifficulty) -> Void
    let onNewGame: () -> Void
    let newGameText: String

    init(
        difficulty: GameDifficulty,
        onDifficultyChange: @escaping (GameDifficulty) -> Void,
        onNewGame: @escaping () -> Void,
        newGameText: String = "New"
    ) {
        self.difficulty = difficulty
        self.onDifficultyChange = onDifficultyChange
        self.onNewGame = onNewGame
        self.newGameText = newGameText
    }

    // TODO: [Compass] Spacing 16 → .Compass.base
    // TODO: [Compass] Menu label font → Font.Compass.captionStrong (Lato Bold 13pt)
    // TODO: [Compass] .foregroundColor(.white) → Color.Compass.textPrimary
    // TODO: [Compass] Menu padding → .Compass.base horizontal, .Compass.sm vertical
    // TODO: [Compass] Menu cornerRadius 10 → .CompassRadius.md (12)
    // TODO: [Compass] Menu background → Color.Compass.surfaceSecondary or .ultraThinMaterial
    // TODO: [Compass] Button font → Font.Compass.captionStrong
    // TODO: [Compass] Button padding → .Compass.lg horizontal, .Compass.md vertical
    // TODO: [Compass] Replace .glass button style with Compass button style (cornerRadius .CompassRadius.md)
    // TODO: [Compass] Add .sensoryFeedback(.impact(weight: .medium)) on button tap
    var body: some View {
        HStack(spacing: 16) {
            // Difficulty picker
            Menu {
                ForEach(GameDifficulty.allCases, id: \.self) { diff in
                    Button(action: { onDifficultyChange(diff) }) {
                        HStack {
                            Text(diff.rawValue)
                            if difficulty == diff {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "brain")
                        .font(.system(size: 14, weight: .bold))
                    Text(difficulty.rawValue)
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.white.opacity(0.1))
                )
            }

            // New Game button
            Button(action: onNewGame) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 16, weight: .bold))
                    Text(newGameText)
                        .font(.system(size: 16, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
            .buttonStyle(.glass)
        }
    }
}

// MARK: - Menu Button Style

// TODO: [Compass] Replace MenuButtonStyle with Compass-themed button modifier:
//   - Font → Font.Compass.captionStrong (Lato Bold 13pt)
//   - Color → Color.Compass.textPrimary
//   - Padding → .Compass.base / .Compass.sm
//   - CornerRadius → .CompassRadius.md (12)
//   - Background → Color.Compass.surfaceSecondary or .ultraThinMaterial
//   - Add .compassShadow(.sm) for subtle depth
struct MenuButtonStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.white.opacity(0.1))
            )
    }
}

extension View {
    func menuButtonStyle() -> some View {
        modifier(MenuButtonStyle())
    }
}

// MARK: - Standard Colors

// TODO: [Compass] Replace with Compass status tokens:
//   gameWin → Color.Compass.statusSuccess (#6B8F3C light / #92B85A dark)
//   gameLoss → Color.Compass.statusError (#D95B43)
//   gameDraw → Color.Compass.textPrimary
extension Color {
    static let gameWin = Color(red: 0.2, green: 0.8, blue: 0.4)
    static let gameLoss = Color(red: 0.9, green: 0.3, blue: 0.3)
    static let gameDraw = Color.white
}

// MARK: - Preview

#Preview {
    ZStack {
        GameBackground()

        VStack(spacing: 20) {
            GameHeader(
                title: "Sample Game",
                titleColor: .blue
            ) {
                ScoreDisplay(label: "YOU", value: 5, color: .red)
            } rightContent: {
                ScoreDisplay(label: "AI", value: 3, color: .yellow, alignment: .trailing)
            }

            TurnIndicator("Your turn", color: .red)

            GameResultView(text: "You Won!", color: .gameWin)

            Spacer()

            GameBottomControls(
                difficulty: .medium,
                onDifficultyChange: { _ in },
                onNewGame: { }
            )
            .padding(.bottom, 32)
        }
        .padding(.top, 8)
    }
}
