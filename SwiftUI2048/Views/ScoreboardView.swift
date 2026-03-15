//
//  ScoreboardView.swift
//  SwiftUI2048
//
//  Unified scoreboard showing stats from all games.
//

// TODO: [Compass Design System] Full visual overhaul needed:
//   - Background → Color.Compass.surfacePrimary (supports light/dark)
//   - Header title → Font.Compass.heroTitle (Playfair Display Bold 34pt)
//   - Header subtitle → Font.Compass.bodySmall + Color.Compass.textSecondary
//   - Section eyebrow labels (e.g. "YOUR GAMES") using .compassEyebrow() modifier
//   - Card spacing 24 → .Compass.xl (24pt) — already matches but use token
//   - Horizontal padding 20 → .Compass.lg (20pt) — already matches but use token
//   - Header top padding 16 → .Compass.base
//   - Add .compassReveal(index:) scroll reveal animation to each card
//   - Add CompassSectionHeader before card groups for progressive disclosure
//   - Replace hardcoded accent colors with Compass brand tokens where appropriate
//   - Consider grouping games into sections (e.g. "Puzzle", "Strategy", "Action")

import SwiftUI

struct ScoreboardView: View {
    @EnvironmentObject var gameLogic: GameLogic

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.10, green: 0.12, blue: 0.16),
                    Color(red: 0.15, green: 0.17, blue: 0.22)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .edgesIgnoringSafeArea(.all)

            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    headerView
                        .padding(.top, 16)

                    // 2048 Card
                    game2048Card

                    // Wordle Card
                    wordleCard

                    // Flappy Bird Card
                    flappyCard

                    // TicTacToe Card
                    ticTacToeCard

                    // DataWars Card
                    dataWarsCard

                    // Connect Four Card
                    connectFourCard

                    // Reversi Card
                    reversiCard

                    // Mastermind Card
                    mastermindCard

                    // Mancala Card
                    mancalaCard

                    // Nine Men's Morris Card
                    morrisCard

                    // Quoridor Card
                    quoridorCard

                    // Ricochet Robots Card
                    ricochetCard

                    // Labyrinth Card
                    labyrinthCard

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
            }
        }
    }

    // MARK: - Header

    // TODO: [Compass] Title → Font.Compass.heroTitle (Playfair Display Bold 34pt)
    // TODO: [Compass] Title color → Color.Compass.textPrimary
    // TODO: [Compass] Shadow → brand.gold-based or .compassShadow(.md)
    // TODO: [Compass] Subtitle → Font.Compass.bodySmall (Lato Regular 15pt)
    // TODO: [Compass] Subtitle color → Color.Compass.textSecondary
    // TODO: [Compass] Spacing 4 → .Compass.xs
    private var headerView: some View {
        VStack(spacing: 4) {
            Text("Scoreboard")
                .font(Font.system(size: 36).weight(.black))
                .foregroundColor(.white)
                .shadow(color: Color(red: 0.83, green: 0.69, blue: 0.22, opacity: 0.5), radius: 10, x: 0, y: 0)

            Text("Your personal bests")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
        }
    }

    // MARK: - 2048 Card

    private var game2048Card: some View {
        GameScoreCard(
            title: "2048",
            icon: "square.grid.2x2.fill",
            accentColor: Color(red: 0.95, green: 0.69, blue: 0.38),
            stats: [
                ("High Score", "\(gameLogic.highScore)"),
                ("Games Played", "\(UserDefaults.standard.integer(forKey: "2048GamesPlayed"))")
            ]
        )
    }

    // MARK: - Wordle Card

    private var wordleCard: some View {
        let stats = WordleStatisticsManager.shared.getStatistics()
        let winRate = stats.gamesPlayed > 0 ? Int((Double(stats.gamesWon) / Double(stats.gamesPlayed)) * 100) : 0

        return GameScoreCard(
            title: "Wordle",
            icon: "character.textbox",
            accentColor: Color(red: 0.42, green: 0.67, blue: 0.35),
            stats: [
                ("Games Won", "\(stats.gamesWon)"),
                ("Win Rate", "\(winRate)%"),
                ("Current Streak", "\(stats.currentStreak)"),
                ("Max Streak", "\(stats.maxStreak)")
            ]
        )
    }

    // MARK: - Flappy Card

    private var flappyCard: some View {
        let highScore = UserDefaults.standard.integer(forKey: "FlappyBirdHighScore")

        return GameScoreCard(
            title: "Flappy",
            icon: "bird.fill",
            accentColor: Color.chibiMain,
            stats: [
                ("High Score", "\(highScore)"),
                ("Best Run", highScore > 10 ? "Expert!" : highScore > 5 ? "Good!" : "Keep trying!")
            ]
        )
    }

    // MARK: - TicTacToe Card

    private var ticTacToeCard: some View {
        let playerWins = UserDefaults.standard.integer(forKey: "TicTacToePlayerScore")
        let aiWins = UserDefaults.standard.integer(forKey: "TicTacToeAIScore")
        let gamesPlayed = TicTacToeGameLogic.gamesPlayed
        let winRate = gamesPlayed > 0 ? Int((Double(playerWins) / Double(gamesPlayed)) * 100) : 0

        return GameScoreCard(
            title: "TicTacToe",
            icon: "grid",
            accentColor: Color(red: 0.53, green: 0.81, blue: 0.92), // Cyan
            stats: [
                ("Your Wins", "\(playerWins)"),
                ("AI Wins", "\(aiWins)"),
                ("Games Played", "\(gamesPlayed)"),
                ("Win Rate", "\(winRate)%")
            ]
        )
    }

    // MARK: - DataWars Card

    private var dataWarsCard: some View {
        let highScore = UserDefaults.standard.integer(forKey: "DataWarsHighScore")
        let gamesPlayed = DataWarsGameLogic.gamesPlayed

        return GameScoreCard(
            title: "Data Wars",
            icon: "network",
            accentColor: Color.dataWarsAccent,
            stats: [
                ("High Score", formatCurrency(highScore)),
                ("Games Played", "\(gamesPlayed)")
            ]
        )
    }

    // MARK: - Reversi Card

    private var reversiCard: some View {
        let playerWins = UserDefaults.standard.integer(forKey: "ReversiPlayerWins")
        let aiWins = UserDefaults.standard.integer(forKey: "ReversiAIWins")
        let gamesPlayed = ReversiGameLogic.gamesPlayed
        let winRate = gamesPlayed > 0 ? Int((Double(playerWins) / Double(gamesPlayed)) * 100) : 0

        return GameScoreCard(
            title: "Reversi",
            icon: "circle.lefthalf.filled",
            accentColor: Color(red: 0.0, green: 0.5, blue: 0.3),
            stats: [
                ("Your Wins", "\(playerWins)"),
                ("AI Wins", "\(aiWins)"),
                ("Games Played", "\(gamesPlayed)"),
                ("Win Rate", "\(winRate)%")
            ]
        )
    }

    // MARK: - Connect Four Card

    private var connectFourCard: some View {
        let playerWins = UserDefaults.standard.integer(forKey: "ConnectFourPlayerWins")
        let aiWins = UserDefaults.standard.integer(forKey: "ConnectFourAIWins")
        let gamesPlayed = ConnectFourGameLogic.gamesPlayed
        let winRate = gamesPlayed > 0 ? Int((Double(playerWins) / Double(gamesPlayed)) * 100) : 0

        return GameScoreCard(
            title: "Connect 4",
            icon: "circle.grid.3x3.fill",
            accentColor: Color(red: 0.12, green: 0.35, blue: 0.69),
            stats: [
                ("Your Wins", "\(playerWins)"),
                ("AI Wins", "\(aiWins)"),
                ("Games Played", "\(gamesPlayed)"),
                ("Win Rate", "\(winRate)%")
            ]
        )
    }

    // MARK: - Mastermind Card

    private var mastermindCard: some View {
        let gamesWon = UserDefaults.standard.integer(forKey: "MastermindGamesWon")
        let gamesPlayed = MastermindGameLogic.gamesPlayed
        let currentStreak = UserDefaults.standard.integer(forKey: "MastermindCurrentStreak")
        let bestStreak = UserDefaults.standard.integer(forKey: "MastermindBestStreak")
        let winRate = gamesPlayed > 0 ? Int((Double(gamesWon) / Double(gamesPlayed)) * 100) : 0

        return GameScoreCard(
            title: "Mastermind",
            icon: "lock.fill",
            accentColor: Color(red: 0.48, green: 0.17, blue: 0.50),
            stats: [
                ("Games Won", "\(gamesWon)"),
                ("Win Rate", "\(winRate)%"),
                ("Current Streak", "\(currentStreak)"),
                ("Best Streak", "\(bestStreak)")
            ]
        )
    }

    // MARK: - Mancala Card

    private var mancalaCard: some View {
        let playerWins = UserDefaults.standard.integer(forKey: "MancalaPlayerWins")
        let aiWins = UserDefaults.standard.integer(forKey: "MancalaAIWins")
        let gamesPlayed = MancalaGameLogic.gamesPlayed
        let winRate = gamesPlayed > 0 ? Int((Double(playerWins) / Double(gamesPlayed)) * 100) : 0

        return GameScoreCard(
            title: "Mancala",
            icon: "circle.grid.2x1.fill",
            accentColor: Color(red: 0.6, green: 0.4, blue: 0.2),
            stats: [
                ("Your Wins", "\(playerWins)"),
                ("AI Wins", "\(aiWins)"),
                ("Games Played", "\(gamesPlayed)"),
                ("Win Rate", "\(winRate)%")
            ]
        )
    }

    // MARK: - Nine Men's Morris Card

    private var morrisCard: some View {
        let playerWins = UserDefaults.standard.integer(forKey: "MorrisPlayerWins")
        let aiWins = UserDefaults.standard.integer(forKey: "MorrisAIWins")
        let gamesPlayed = NineMensMorrisGameLogic.gamesPlayed
        let winRate = gamesPlayed > 0 ? Int((Double(playerWins) / Double(gamesPlayed)) * 100) : 0

        return GameScoreCard(
            title: "Morris",
            icon: "square.on.square",
            accentColor: Color(red: 0.6, green: 0.5, blue: 0.3),
            stats: [
                ("Your Wins", "\(playerWins)"),
                ("AI Wins", "\(aiWins)"),
                ("Games Played", "\(gamesPlayed)"),
                ("Win Rate", "\(winRate)%")
            ]
        )
    }

    // MARK: - Quoridor Card

    private var quoridorCard: some View {
        let playerWins = UserDefaults.standard.integer(forKey: "QuoridorPlayerWins")
        let aiWins = UserDefaults.standard.integer(forKey: "QuoridorAIWins")
        let gamesPlayed = QuoridorGameLogic.gamesPlayed
        let winRate = gamesPlayed > 0 ? Int((Double(playerWins) / Double(gamesPlayed)) * 100) : 0

        return GameScoreCard(
            title: "Quoridor",
            icon: "rectangle.split.3x3",
            accentColor: Color(red: 0.6, green: 0.4, blue: 0.2),
            stats: [
                ("Your Wins", "\(playerWins)"),
                ("AI Wins", "\(aiWins)"),
                ("Games Played", "\(gamesPlayed)"),
                ("Win Rate", "\(winRate)%")
            ]
        )
    }

    // MARK: - Ricochet Robots Card

    private var ricochetCard: some View {
        let puzzlesSolved = RicochetRobotsGameLogic.puzzlesSolved
        let bestScore = UserDefaults.standard.integer(forKey: "RicochetRobotsBestScore")

        return GameScoreCard(
            title: "Ricochet",
            icon: "arrow.up.left.and.down.right.and.arrow.up.right.and.down.left",
            accentColor: Color(red: 0.9, green: 0.2, blue: 0.2),
            stats: [
                ("Puzzles Solved", "\(puzzlesSolved)"),
                ("Best Score", bestScore > 0 ? "\(bestScore) moves" : "-")
            ]
        )
    }

    // MARK: - Labyrinth Card

    private var labyrinthCard: some View {
        let playerWins = UserDefaults.standard.integer(forKey: "LabyrinthPlayerWins")
        let aiWins = UserDefaults.standard.integer(forKey: "LabyrinthAIWins")
        let gamesPlayed = LabyrinthGameLogic.gamesPlayed
        let winRate = gamesPlayed > 0 ? Int((Double(playerWins) / Double(gamesPlayed)) * 100) : 0

        return GameScoreCard(
            title: "Labyrinth",
            icon: "square.grid.3x3.topleft.filled",
            accentColor: Color(red: 0.5, green: 0.3, blue: 0.7),
            stats: [
                ("Your Wins", "\(playerWins)"),
                ("AI Wins", "\(aiWins)"),
                ("Games Played", "\(gamesPlayed)"),
                ("Win Rate", "\(winRate)%")
            ]
        )
    }

    private func formatCurrency(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "$\(value)"
    }
}

// MARK: - Game Score Card Component

// TODO: [Compass] GameScoreCard → Compass card pattern:
//   - Icon → CompassIconContainer(icon:, tintColor:, size: 44) with tinted background
//   - Title font → Font.Compass.cardTitle (Playfair Display SemiBold 22pt)
//   - Title color → Color.Compass.textPrimary
//   - Spacing 16 → .Compass.base, spacing 12 → .Compass.md
//   - Padding 20 → .Compass.lg
//   - CornerRadius 16 → .CompassRadius.lg (20)
//   - Background → Color.Compass.surfaceElevated (white in light, #121D27 in dark)
//   - Border → Color.Compass.borderSubtle instead of accentColor.opacity(0.3)
//   - Add .compassShadow(.sm) for resting state
//   - Add .sensoryFeedback(.selection) on tap if card is interactive
struct GameScoreCard: View {
    let title: String
    let icon: String
    let accentColor: Color
    let stats: [(label: String, value: String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(accentColor)

                Text(title)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)

                Spacer()
            }

            // Stats grid
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                ForEach(Array(stats.enumerated()), id: \.offset) { _, stat in
                    StatItem(label: stat.label, value: stat.value, accentColor: accentColor)
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(accentColor.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Stat Item

// TODO: [Compass] StatItem redesign:
//   - Label → .compassEyebrow() (Montserrat SemiBold 11pt, tracking +1.5, uppercase)
//   - Label color → Color.Compass.textTertiary
//   - Value font → Font.Compass.overviewValue (Playfair Display SemiBold 20pt)
//   - Value color → Color.Compass.textPrimary
//   - Spacing 4 → .Compass.xs
//   - Padding 12 → .Compass.md
//   - CornerRadius 10 → .CompassRadius.md (12)
//   - Background → Color.Compass.surfaceSecondary instead of accentColor.opacity(0.1)
struct StatItem: View {
    let label: String
    let value: String
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
                .textCase(.uppercase)

            Text(value)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(accentColor.opacity(0.1))
        )
    }
}

#if DEBUG
struct ScoreboardView_Previews: PreviewProvider {
    static var previews: some View {
        ScoreboardView()
            .environmentObject(GameLogic())
    }
}
#endif
