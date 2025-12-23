//
//  StandardGameComponents.swift
//  SwiftUI2048
//
//  Standardized UI components for all games.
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
