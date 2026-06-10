//
//  MinesweeperView.swift
//  SwiftUI2048
//
//  Main view for the Minesweeper game.
//

import SwiftUI

struct MinesweeperView: View {
    @State private var gameLogic = MinesweeperGameLogic()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.Compass.surfacePrimary
                .ignoresSafeArea()

            VStack(spacing: 0) {
                headerView
                    .padding(.top, .Compass.sm)
                    .padding(.bottom, .Compass.md)

                statusLine
                    .padding(.bottom, .Compass.base)

                boardView
                    .padding(.horizontal, .Compass.base)

                Spacer()

                flagModeToggle
                    .padding(.bottom, .Compass.md)

                bottomView
                    .padding(.bottom, .Compass.xxl)
            }
        }
        .sensoryFeedback(.success, trigger: gameLogic.result == .won)
        .sensoryFeedback(.error, trigger: gameLogic.result == .lost)
        .onDisappear {
            gameLogic.pauseTimer()
        }
        .onAppear {
            gameLogic.resumeTimerIfNeeded()
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text("MINES")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.minesRemaining)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.coral)
            }
            .frame(width: 70, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(gameLogic.minesRemaining) mines remaining")

            Spacer()

            Text("Minesweeper")
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .compassShadow(.md)
                .accessibilityAddTraits(.isHeader)

            Spacer()

            VStack(alignment: .trailing, spacing: .Compass.xxs) {
                Text("TIME")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text(formattedTime(gameLogic.elapsedSeconds))
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .monospacedDigit()
                    .accessibilityAddTraits(.updatesFrequently)
            }
            .frame(width: 70, alignment: .trailing)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Time \(formattedTime(gameLogic.elapsedSeconds))")
        }
        .padding(.horizontal, .Compass.base)
    }

    // MARK: - Status

    private var statusLine: some View {
        Group {
            switch gameLogic.result {
            case .playing:
                Label(
                    gameLogic.isFlagMode ? "Flag mode: tap to mark mines" : "Tap to reveal, long-press to flag",
                    systemImage: gameLogic.isFlagMode ? "flag.fill" : "hand.tap"
                )
                .font(.Compass.bodySmall)
                .foregroundStyle(Color.Compass.textSecondary)
            case .won:
                Label("Field cleared in \(formattedTime(gameLogic.elapsedSeconds))!", systemImage: "checkmark.seal.fill")
                    .font(.Compass.cardSubtitle)
                    .foregroundStyle(Color.Compass.statusSuccess)
            case .lost:
                Label("Boom! Try again.", systemImage: "exclamationmark.triangle.fill")
                    .font(.Compass.cardSubtitle)
                    .foregroundStyle(Color.Compass.statusError)
            }
        }
    }

    // MARK: - Board

    private var boardView: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let spacing: CGFloat = 2
            let cell = (side - spacing * CGFloat(gameLogic.cols - 1)) / CGFloat(gameLogic.cols)

            VStack(spacing: spacing) {
                ForEach(0..<gameLogic.rows, id: \.self) { row in
                    HStack(spacing: spacing) {
                        ForEach(0..<gameLogic.cols, id: \.self) { col in
                            cellView(row: row, col: col, size: cell)
                        }
                    }
                }
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func cellView(row: Int, col: Int, size: CGFloat) -> some View {
        let cell = gameLogic.board[row][col]

        return Button(action: {
            tapAction(row: row, col: col)
        }) {
            ZStack {
                RoundedRectangle(cornerRadius: .CompassRadius.xs)
                    .fill(cellBackground(cell))

                if cell.isRevealed {
                    if cell.isMine {
                        Image(systemName: "burst.fill")
                            .font(.system(size: size * 0.5, weight: .bold))
                            .foregroundStyle(Color.Compass.textOnAccent)
                    } else if cell.adjacentMines > 0 {
                        Text("\(cell.adjacentMines)")
                            .font(.system(size: size * 0.5, weight: .bold, design: .rounded))
                            .foregroundStyle(numberColor(cell.adjacentMines))
                    }
                } else if cell.isFlagged {
                    Image(systemName: "flag.fill")
                        .font(.system(size: size * 0.45, weight: .bold))
                        .foregroundStyle(Color.Compass.coral)
                }
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.35).onEnded { _ in
                gameLogic.toggleFlag(row: row, col: col)
            }
        )
        .disabled(gameLogic.result != .playing)
        .accessibilityLabel(cellAccessibilityLabel(cell, row: row, col: col))
    }

    private func tapAction(row: Int, col: Int) {
        if reduceMotion {
            gameLogic.tapCell(row: row, col: col)
        } else {
            withAnimation(.Compass.micro) {
                gameLogic.tapCell(row: row, col: col)
            }
        }
    }

    private func cellBackground(_ cell: MineCell) -> Color {
        if cell.isRevealed {
            return cell.isMine ? Color.Compass.statusError : Color.Compass.surfaceElevated
        }
        return Color.Compass.interactivePrimarySubtle
    }

    private func numberColor(_ count: Int) -> Color {
        switch count {
        case 1:  return Color.Compass.aegean
        case 2:  return Color.Compass.olive
        case 3:  return Color.Compass.coral
        case 4:  return Color.Compass.navy
        case 5:  return Color.Compass.terracotta
        case 6:  return Color.Compass.aegeanLight
        case 7:  return Color.Compass.plum
        default: return Color.Compass.textPrimary
        }
    }

    private func cellAccessibilityLabel(_ cell: MineCell, row: Int, col: Int) -> String {
        let position = "Row \(row + 1), column \(col + 1)"
        if cell.isRevealed {
            if cell.isMine { return "\(position), mine" }
            if cell.adjacentMines > 0 { return "\(position), \(cell.adjacentMines) adjacent mines" }
            return "\(position), clear"
        }
        return cell.isFlagged ? "\(position), flagged" : "\(position), hidden"
    }

    // MARK: - Flag Mode Toggle

    private var flagModeToggle: some View {
        Button(action: {
            gameLogic.isFlagMode.toggle()
        }) {
            HStack(spacing: .Compass.sm) {
                Image(systemName: gameLogic.isFlagMode ? "flag.fill" : "flag")
                    .font(.Compass.bodySmall)
                Text(gameLogic.isFlagMode ? "Flag Mode On" : "Flag Mode Off")
                    .font(.Compass.captionStrong)
            }
            .foregroundStyle(gameLogic.isFlagMode ? Color.Compass.textOnAccent : Color.Compass.textPrimary)
            .padding(.horizontal, .Compass.base)
            .padding(.vertical, .Compass.sm)
            .background(
                Capsule()
                    .fill(gameLogic.isFlagMode ? Color.Compass.coral : Color.Compass.surfaceElevated)
            )
            .overlay(
                Capsule()
                    .stroke(Color.Compass.borderDefault, lineWidth: gameLogic.isFlagMode ? 0 : 1)
            )
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact(weight: .light), trigger: gameLogic.isFlagMode)
        .accessibilityLabel(gameLogic.isFlagMode ? "Turn off flag mode" : "Turn on flag mode")
    }

    // MARK: - Bottom Controls

    private var bottomView: some View {
        GameBottomControls(
            difficulty: gameLogic.difficulty,
            onDifficultyChange: { gameLogic.difficulty = $0 },
            onNewGame: {
                if reduceMotion {
                    gameLogic.newGame()
                } else {
                    withAnimation(.Compass.snappy) {
                        gameLogic.newGame()
                    }
                }
            },
            newGameText: gameLogic.result == .playing ? "Restart" : "Play Again"
        )
    }

    // MARK: - Helpers

    private func formattedTime(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

#Preview {
    MinesweeperView()
}
