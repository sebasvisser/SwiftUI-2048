//
//  MancalaView.swift
//  SwiftUI2048
//
//  Main view for the Mancala (Kalah) board game.
//

// MARK: - Compass Design System Migration TODOs
//
// TODO: [Compass] Replace all hardcoded colors with Color.Compass.* tokens:
//   - Background gradient → Color.Compass.surfacePrimary
//   - .white.opacity(0.5) labels → Color.Compass.textSecondary
//   - .white text → Color.Compass.textPrimary
//   - .white.opacity(0.1) borders/surfaces → Color.Compass.borderDefault / Color.Compass.surfaceElevated
//   - Green win Color(red:0.2,green:0.8,blue:0.4) → Color.Compass.olive
//   - Red loss Color(red:0.9,green:0.3,blue:0.3) → Color.Compass.coral
//
// TODO: [Compass] Replace all hardcoded fonts with Font.Compass.* tokens:
//   - .system(size:28).weight(.black) → Font.Compass.sectionTitle
//   - .system(size:24).weight(.black) → Font.Compass.cardTitle
//   - .system(size:10/12,weight:.bold) → Font.Compass.eyebrow
//   - .system(size:14/16,weight:.bold/semibold) → Font.Compass.body
//   - .system(size:20,weight:.bold) → Font.Compass.cardTitle
//
// TODO: [Compass] Replace hardcoded spacing with CGFloat.Compass.* tokens:
//   - spacing: 8 → .Compass.sm, spacing: 12 → .Compass.md, spacing: 16 → .Compass.base
//   - padding(.top, 8) → .Compass.sm, padding(.bottom, 16) → .Compass.base
//   - padding(.bottom, 32) → 2 * .Compass.base, padding(.horizontal, 16) → .Compass.base
//
// TODO: [Compass] Replace hardcoded corner radii with CGFloat.CompassRadius.* tokens:
//   - cornerRadius: 10 → .CompassRadius.sm
//   - cornerRadius: 16 → .CompassRadius.lg
//   - cornerRadius: 25 → .CompassRadius.xl
//
// TODO: [Compass] Replace shadows with .compassShadow() modifier:
//   - .shadow(color:.black.opacity(0.5), radius:10) → .compassShadow(.lg)
//   - .shadow(color:.black.opacity(0.3), radius:2) → .compassShadow(.sm)
//   - .shadow(color:resultColor.opacity(0.5), radius:8) → .compassShadow(.lg)
//
// TODO: [Compass] Replace animations with Animation.Compass.* tokens:
//   - .spring(response:0.3, dampingFraction:0.6) → Animation.Compass.standard
//   - .spring() → Animation.Compass.standard
//
// TODO: [Compass] Add haptic feedback (.sensoryFeedback):
//   - On pit tap (sowing seeds) → .sensoryFeedback(.impact)
//   - On capture → .sensoryFeedback(.success)
//   - On game win → .sensoryFeedback(.success)
//   - On game loss → .sensoryFeedback(.error)
//   - On extra turn (landing in store) → .sensoryFeedback(.selection)
//
// TODO: [Compass/Theme] Replace wooden board theme with Mediterranean palette:
//   - Board brown gradient Color(red:0.4,green:0.28,blue:0.18) → warm sand/terracotta:
//     Use Color.Compass.terracotta with a lighter warm sand variant
//   - Store pit dark brown Color(red:0.25,green:0.15,blue:0.08) → deep Aegean blue:
//     Use a dark variant of Color.Compass.interactivePrimary
//   - Pit circle Color(red:0.22,green:0.13,blue:0.07) → sun-bleached terracotta hollow
//   - Highlight border Color(red:0.8,green:0.6,blue:0.3) → Color.Compass.gold
//   - Seed colors (brown gradient) → Color.Compass.gold / Color.Compass.terracotta
//     (warm Mediterranean pebble tones instead of wooden beads)
//   - Title shadow Color(red:0.6,green:0.4,blue:0.2) → Color.Compass.terracotta shadow
//

import SwiftUI

struct MancalaView: View {
    @State private var gameLogic = MancalaGameLogic()

    var body: some View {
        ZStack {
            // TODO: [Compass] Replace with Color.Compass.surfacePrimary gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.10, green: 0.12, blue: 0.16),
                    Color(red: 0.15, green: 0.17, blue: 0.22)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, 8)
                    .padding(.bottom, 16)

                // Turn indicator
                turnIndicator
                    .padding(.bottom, 16)

                // Game Board
                gameBoard
                    .padding(.horizontal, 8)

                Spacer()

                // Bottom controls
                bottomView
                    .padding(.bottom, 32)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Player wins
            // TODO: [Compass] spacing: 2 → .Compass.xxs
            VStack(alignment: .leading, spacing: 2) {
                Text("YOUR WINS")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textSecondary
                Text("\(gameLogic.playerWins)")
                    .font(Font.system(size: 24).weight(.black)) // TODO: [Compass] → Font.Compass.cardTitle
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
            }
            .frame(width: 80, alignment: .leading)

            Spacer()

            // Title
            Text("Mancala")
                .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] → Font.Compass.sectionTitle
                .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                .shadow(color: Color(red: 0.6, green: 0.4, blue: 0.2, opacity: 0.5), radius: 10) // TODO: [Compass] → .compassShadow(.lg) with terracotta tint

            Spacer()

            // AI wins
            // TODO: [Compass] spacing: 2 → .Compass.xxs
            VStack(alignment: .trailing, spacing: 2) {
                Text("AI WINS")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textSecondary
                Text("\(gameLogic.aiWins)")
                    .font(Font.system(size: 24).weight(.black)) // TODO: [Compass] → Font.Compass.cardTitle
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
            }
            .frame(width: 80, alignment: .trailing)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Turn Indicator

    private var turnIndicator: some View {
        Group {
            if gameLogic.gameResult == .playing {
                Text(gameLogic.currentPlayer == .player ? "Your turn" : "AI thinking...")
                    .font(.system(size: 16, weight: .semibold)) // TODO: [Compass] → Font.Compass.body
                    .foregroundColor(.white.opacity(0.8)) // TODO: [Compass] → Color.Compass.textPrimary
            } else {
                Text(resultText)
                    .font(.system(size: 20, weight: .bold)) // TODO: [Compass] → Font.Compass.cardTitle
                    .foregroundColor(resultColor)
                    .shadow(color: resultColor.opacity(0.5), radius: 8) // TODO: [Compass] → .compassShadow(.lg)
            }
        }
    }

    private var resultText: String {
        switch gameLogic.gameResult {
        case .won(let player):
            return player == .player ? "You Won!" : "AI Won!"
        case .draw:
            return "It's a Draw!"
        case .playing:
            return ""
        }
    }

    // TODO: [Compass] Replace hardcoded result colors with Compass tokens
    private var resultColor: Color {
        switch gameLogic.gameResult {
        case .won(let player):
            return player == .player
                ? Color(red: 0.2, green: 0.8, blue: 0.4) // TODO: [Compass] → Color.Compass.olive
                : Color(red: 0.9, green: 0.3, blue: 0.3) // TODO: [Compass] → Color.Compass.coral
        case .draw, .playing:
            return .white // TODO: [Compass] → Color.Compass.textPrimary
        }
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        GeometryReader { geometry in
            let boardWidth = geometry.size.width
            let boardHeight = min(geometry.size.height, 200)
            let storeWidth: CGFloat = 50
            let pitAreaWidth = boardWidth - (storeWidth * 2) - 32
            let pitWidth = pitAreaWidth / CGFloat(MancalaGameLogic.pitsPerSide) - 8

            ZStack {
                // Board background (wooden look)
                // TODO: [Compass/Theme] Replace wooden brown with Mediterranean terracotta/warm sand:
                //   Use Color.Compass.terracotta gradient for an Aegean coastal board feel
                RoundedRectangle(cornerRadius: 16) // TODO: [Compass] → .CompassRadius.lg
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.4, green: 0.28, blue: 0.18), // TODO: [Compass] → Color.Compass.terracotta
                                Color(red: 0.35, green: 0.22, blue: 0.12) // TODO: [Compass] → darker terracotta variant
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Color.black.opacity(0.5), radius: 10, x: 0, y: 5) // TODO: [Compass] → .compassShadow(.lg)

                HStack(spacing: 8) {
                    // AI Store (left)
                    storeView(seeds: gameLogic.aiScore, isPlayer: false)
                        .frame(width: storeWidth, height: boardHeight - 32)

                    // Pits area
                    VStack(spacing: 12) {
                        // AI pits (top row, right to left: indices 12, 11, 10, 9, 8, 7)
                        HStack(spacing: 8) {
                            ForEach((0..<MancalaGameLogic.pitsPerSide).reversed(), id: \.self) { i in
                                let pitIndex = MancalaGameLogic.pitsPerSide + 1 + i
                                pitView(
                                    seeds: gameLogic.pits.count > pitIndex ? gameLogic.pits[pitIndex] : 0,
                                    index: pitIndex,
                                    isPlayer: false,
                                    size: pitWidth
                                )
                            }
                        }

                        // Player pits (bottom row, left to right: indices 0, 1, 2, 3, 4, 5)
                        HStack(spacing: 8) {
                            ForEach(0..<MancalaGameLogic.pitsPerSide, id: \.self) { i in
                                pitView(
                                    seeds: gameLogic.pits.count > i ? gameLogic.pits[i] : 0,
                                    index: i,
                                    isPlayer: true,
                                    size: pitWidth
                                )
                            }
                        }
                    }

                    // Player Store (right)
                    storeView(seeds: gameLogic.playerScore, isPlayer: true)
                        .frame(width: storeWidth, height: boardHeight - 32)
                }
                .padding(16)
            }
            .frame(width: boardWidth, height: boardHeight)
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
        .frame(height: 200)
    }

    private func storeView(seeds: Int, isPlayer: Bool) -> some View {
        ZStack {
            // Store pit (elongated)
            // TODO: [Compass/Theme] Replace dark brown with deep Aegean blue: Color.Compass.interactivePrimary (dark variant)
            RoundedRectangle(cornerRadius: 25) // TODO: [Compass] → .CompassRadius.xl
                .fill(Color(red: 0.25, green: 0.15, blue: 0.08)) // TODO: [Compass] → deep Aegean variant
                .overlay(
                    RoundedRectangle(cornerRadius: 25) // TODO: [Compass] → .CompassRadius.xl
                        .stroke(Color.white.opacity(0.1), lineWidth: 1) // TODO: [Compass] → Color.Compass.borderDefault
                )

            VStack(spacing: 4) { // TODO: [Compass] → .Compass.xs
                Text(isPlayer ? "YOU" : "AI")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textSecondary

                Text("\(seeds)")
                    .font(.system(size: 28, weight: .black)) // TODO: [Compass] → Font.Compass.sectionTitle
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
            }
        }
    }

    // TODO: [Compass] Add .sensoryFeedback(.impact) on pit tap (sowing seeds)
    private func pitView(seeds: Int, index: Int, isPlayer: Bool, size: CGFloat) -> some View {
        let canPlay = isPlayer &&
            gameLogic.currentPlayer == .player &&
            gameLogic.gameResult == .playing &&
            seeds > 0

        return Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { // TODO: [Compass] → Animation.Compass.standard
                gameLogic.makeMove(pitIndex: index)
            }
        }) {
            ZStack {
                // Pit background
                // TODO: [Compass/Theme] Replace dark brown pit with sun-bleached terracotta hollow
                Circle()
                    .fill(Color(red: 0.22, green: 0.13, blue: 0.07)) // TODO: [Compass] → darker variant of Color.Compass.terracotta
                    .overlay(
                        Circle()
                            .stroke(
                                canPlay
                                    ? Color(red: 0.8, green: 0.6, blue: 0.3) // TODO: [Compass] → Color.Compass.gold
                                    : Color.white.opacity(0.1), // TODO: [Compass] → Color.Compass.borderDefault
                                lineWidth: canPlay ? 2 : 1
                            )
                    )

                // Seeds representation
                if seeds > 0 {
                    seedsView(count: seeds, size: size)
                }
            }
        }
        .frame(width: size, height: size)
        .buttonStyle(.plain)
        .disabled(!canPlay)
    }

    // TODO: [Compass/Theme] Replace wooden bead seed colors with Mediterranean pebble tones:
    //   Use Color.Compass.gold → Color.Compass.terracotta gradient for warm coastal stones
    private func seedsView(count: Int, size: CGFloat) -> some View {
        ZStack {
            if count <= 6 {
                // Show individual seeds
                ForEach(0..<min(count, 6), id: \.self) { i in
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(red: 0.8, green: 0.6, blue: 0.4), // TODO: [Compass] → Color.Compass.gold
                                    Color(red: 0.5, green: 0.35, blue: 0.2) // TODO: [Compass] → Color.Compass.terracotta
                                ],
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: size * 0.2
                            )
                        )
                        .frame(width: size * 0.25, height: size * 0.25)
                        .offset(seedOffset(index: i, count: count, size: size))
                        .shadow(color: Color.black.opacity(0.3), radius: 2, x: 1, y: 1) // TODO: [Compass] → .compassShadow(.sm)
                }
            } else {
                // Show count
                Text("\(count)")
                    .font(.system(size: size * 0.4, weight: .bold)) // TODO: [Compass] → Font.Compass.body (scaled)
                    .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.4)) // TODO: [Compass] → Color.Compass.gold
            }
        }
    }

    private func seedOffset(index: Int, count: Int, size: CGFloat) -> CGSize {
        let radius = size * 0.25
        let positions: [(CGFloat, CGFloat)] = [
            (0, 0),
            (-radius, -radius * 0.5),
            (radius, -radius * 0.5),
            (-radius * 0.5, radius * 0.5),
            (radius * 0.5, radius * 0.5),
            (0, -radius)
        ]

        if index < positions.count {
            return CGSize(width: positions[index].0, height: positions[index].1)
        }
        return .zero
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        HStack(spacing: 16) { // TODO: [Compass] → .Compass.base
            // Difficulty picker
            Menu {
                ForEach(MancalaDifficulty.allCases, id: \.self) { diff in
                    Button(action: {
                        gameLogic.difficulty = diff
                    }) {
                        HStack {
                            Text(diff.rawValue)
                            if gameLogic.difficulty == diff {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "brain")
                        .font(.system(size: 14, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                    Text(gameLogic.difficulty.rawValue)
                        .font(.system(size: 14, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                }
                .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                .padding(.horizontal, 16) // TODO: [Compass] → .Compass.base
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10) // TODO: [Compass] → .CompassRadius.sm
                        .fill(Color.white.opacity(0.1)) // TODO: [Compass] → Color.Compass.surfaceElevated
                )
            }

            // New Game button
            Button(action: {
                withAnimation(.spring()) { // TODO: [Compass] → Animation.Compass.standard
                    gameLogic.newGame()
                }
            }) {
                HStack(spacing: 8) { // TODO: [Compass] → .Compass.sm
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 16, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                    Text("New")
                        .font(.system(size: 16, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                }
                .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                .padding(.horizontal, 20) // TODO: [Compass] → .Compass.lg
                .padding(.vertical, 12) // TODO: [Compass] → .Compass.md
            }
            .buttonStyle(.glass)
        }
    }
}

#Preview {
    MancalaView()
}
