//
//  StandardGameComponents.swift
//  SwiftUI2048
//
//  Standardized UI components for all games, using Compass Design System tokens.
//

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
    var body: some View {
        Color.Compass.surfacePrimary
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
        titleColor: Color = .Compass.interactivePrimary,
        @ViewBuilder leftContent: () -> LeftContent,
        @ViewBuilder rightContent: () -> RightContent
    ) {
        self.title = title
        self.titleColor = titleColor
        self.leftContent = leftContent()
        self.rightContent = rightContent()
    }

    var body: some View {
        HStack {
            leftContent
                .frame(width: 70, alignment: .leading)

            Spacer()

            Text(title)
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .compassShadow(.md)

            Spacer()

            rightContent
                .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, .Compass.base)
    }
}

// MARK: - Score Display

struct ScoreDisplay: View {
    let label: String
    let value: Int
    let color: Color
    let alignment: HorizontalAlignment

    init(label: String, value: Int, color: Color = .Compass.textPrimary, alignment: HorizontalAlignment = .leading) {
        self.label = label
        self.value = value
        self.color = color
        self.alignment = alignment
    }

    var body: some View {
        VStack(alignment: alignment, spacing: .Compass.xxs) {
            Text(label)
                .compassEyebrow()
            Text("\(value)")
                .font(.Compass.overviewValue)
                .foregroundStyle(color)
                .compassShadow(.sm)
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

    var body: some View {
        HStack(spacing: .Compass.sm) {
            if showCircle {
                Circle()
                    .fill(color)
                    .frame(width: 14, height: 14)
                    .compassShadow(.sm)
            }

            Text(text)
                .font(.Compass.bodySmall)
                .foregroundStyle(Color.Compass.textSecondary)
        }
    }
}

// MARK: - Game Result View

struct GameResultView: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.Compass.cardTitle)
            .foregroundStyle(color)
            .compassShadow(.md)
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

    var body: some View {
        HStack(spacing: .Compass.base) {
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
                HStack(spacing: .Compass.xs) {
                    Image(systemName: "brain")
                        .font(.Compass.captionStrong)
                    Text(difficulty.rawValue)
                        .font(.Compass.captionStrong)
                }
                .foregroundStyle(Color.Compass.textPrimary)
                .padding(.horizontal, .Compass.base)
                .padding(.vertical, .Compass.sm)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .fill(Color.Compass.surfaceSecondary)
                )
                .compassShadow(.sm)
            }

            // New Game button
            Button(action: onNewGame) {
                HStack(spacing: .Compass.sm) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.Compass.captionStrong)
                    Text(newGameText)
                        .font(.Compass.captionStrong)
                }
                .foregroundStyle(Color.Compass.textOnAccent)
                .padding(.horizontal, .Compass.lg)
                .padding(.vertical, .Compass.md)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .fill(Color.Compass.interactivePrimary)
                )
                .compassShadow(.sm)
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: newGameText)
        }
    }
}

// MARK: - Menu Button Style

struct MenuButtonStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.Compass.captionStrong)
            .foregroundStyle(Color.Compass.textPrimary)
            .padding(.horizontal, .Compass.base)
            .padding(.vertical, .Compass.sm)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .fill(Color.Compass.surfaceSecondary)
            )
            .compassShadow(.sm)
    }
}

extension View {
    func menuButtonStyle() -> some View {
        modifier(MenuButtonStyle())
    }
}

// MARK: - Standard Colors

extension Color {
    static let gameWin = Color.Compass.statusSuccess
    static let gameLoss = Color.Compass.statusError
    static let gameDraw = Color.Compass.textPrimary
}

// MARK: - Preview

#Preview {
    ZStack {
        GameBackground()

        VStack(spacing: .Compass.lg) {
            GameHeader(
                title: "Sample Game",
                titleColor: .Compass.interactivePrimary
            ) {
                ScoreDisplay(label: "YOU", value: 5, color: .Compass.interactivePrimary)
            } rightContent: {
                ScoreDisplay(label: "AI", value: 3, alignment: .trailing)
            }

            TurnIndicator("Your turn", color: .Compass.interactivePrimary)

            GameResultView(text: "You Won!", color: .gameWin)

            Spacer()

            GameBottomControls(
                difficulty: .medium,
                onDifficultyChange: { _ in },
                onNewGame: { }
            )
            .padding(.bottom, .Compass.xxl)
        }
        .padding(.top, .Compass.sm)
    }
}
