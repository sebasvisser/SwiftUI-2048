//
//  ScoreboardView.swift
//  SwiftUI2048
//
//  Unified scoreboard showing stats from all games, using Compass Design System.
//

import SwiftUI

struct ScoreboardView: View {
    @EnvironmentObject var gameLogic: GameLogic

    var body: some View {
        ZStack {
            Color.Compass.surfacePrimary
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: .Compass.xl) {
                    headerView
                        .padding(.top, .Compass.base)

                    game2048Card.compassReveal(index: 0)
                    wordleCard.compassReveal(index: 1)
                    flappyCard.compassReveal(index: 2)
                    ticTacToeCard.compassReveal(index: 3)
                    dataWarsCard.compassReveal(index: 4)
                    connectFourCard.compassReveal(index: 5)
                    reversiCard.compassReveal(index: 6)
                    mastermindCard.compassReveal(index: 7)
                    mancalaCard.compassReveal(index: 8)
                    morrisCard.compassReveal(index: 9)
                    quoridorCard.compassReveal(index: 10)
                    ricochetCard.compassReveal(index: 11)
                    labyrinthCard.compassReveal(index: 12)
                    snakeCard.compassReveal(index: 13)
                    minesweeperCard.compassReveal(index: 14)
                    saltAndRustCard.compassReveal(index: 15)
                    thalassaCard.compassReveal(index: 16)
                    sunstoneCard.compassReveal(index: 17)
                    kingsreachCard.compassReveal(index: 18)
                    tesseraCard.compassReveal(index: 19)
                    hashiCard.compassReveal(index: 20)
                    numberlinkCard.compassReveal(index: 21)
                    sokobanCard.compassReveal(index: 22)
                    shoalCard.compassReveal(index: 23)

                    Spacer(minLength: .Compass.xxxl)
                }
                .padding(.horizontal, .Compass.lg)
            }
        }
    }

    // MARK: - Header

    private var headerView: some View {
        VStack(spacing: .Compass.xs) {
            Text("Scoreboard")
                .font(.Compass.heroTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .compassShadow(.md)

            Text("Your personal bests")
                .font(.Compass.bodySmall)
                .foregroundStyle(Color.Compass.textSecondary)
        }
    }

    // MARK: - 2048 Card

    private var game2048Card: some View {
        GameScoreCard(
            title: "2048",
            icon: "square.grid.2x2.fill",
            accentColor: Color.Compass.gold,
            stats: [
                ("High Score", "\(gameLogic.highScore)"),
                ("Games Played", "\(gameLogic.gamesPlayed)")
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
            accentColor: Color.Compass.olive,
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
            accentColor: Color.Compass.interactivePrimary,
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
            accentColor: Color.Compass.terracotta,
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
            accentColor: Color.Compass.interactivePrimary,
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
            accentColor: Color.Compass.olive,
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
            accentColor: Color.Compass.interactiveSecondary,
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
            accentColor: Color.Compass.coral,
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
            accentColor: Color.Compass.terracotta,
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
            accentColor: Color.Compass.gold,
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
            accentColor: Color.Compass.terracotta,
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
            accentColor: Color.Compass.coral,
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
            accentColor: Color.Compass.interactivePrimary,
            stats: [
                ("Your Wins", "\(playerWins)"),
                ("AI Wins", "\(aiWins)"),
                ("Games Played", "\(gamesPlayed)"),
                ("Win Rate", "\(winRate)%")
            ]
        )
    }

    // MARK: - Snake Card

    private var snakeCard: some View {
        let highScore = UserDefaults.standard.integer(forKey: "SnakeHighScore")
        let gamesPlayed = SnakeGameLogic.gamesPlayed

        return GameScoreCard(
            title: "Snake",
            icon: "point.topleft.down.curvedto.point.bottomright.up.fill",
            accentColor: Color.Compass.olive,
            stats: [
                ("High Score", "\(highScore)"),
                ("Games Played", "\(gamesPlayed)")
            ]
        )
    }

    // MARK: - Salt and Rust Card

    private var saltAndRustCard: some View {
        GameScoreCard(
            title: "Salt and Rust",
            icon: "drop.triangle",
            accentColor: Color.Compass.aegean,
            stats: [
                ("Runs Begun", "\(SRGameLogic.gamesPlayed)"),
                ("Endings Seen", "\(SRGameLogic.endingsSeen)")
            ]
        )
    }

    // MARK: - Thalassa Card

    private var thalassaCard: some View {
        GameScoreCard(
            title: "Thalassa",
            icon: "tortoise.fill",
            accentColor: Color.Compass.aegeanLight,
            stats: [
                ("Caught", "\(PKGameLogic.creaturesCaught) / 24"),
                ("Battles Won", "\(PKGameLogic.battlesWon)"),
                ("Runs Begun", "\(PKGameLogic.gamesPlayed)")
            ]
        )
    }

    // MARK: - Sunstone Card

    private var sunstoneCard: some View {
        GameScoreCard(
            title: "Sunstone",
            icon: "sun.max.fill",
            accentColor: Color.Compass.gold,
            stats: [
                ("Abilities", "\(GSGameLogic.abilitiesFound) / 4"),
                ("Puzzles Solved", "\(GSGameLogic.puzzlesSolved)"),
                ("Runs Begun", "\(GSGameLogic.gamesPlayed)")
            ]
        )
    }

    // MARK: - Kingsreach Card

    private var kingsreachCard: some View {
        GameScoreCard(
            title: "Kingsreach",
            icon: "crown.fill",
            accentColor: Color.Compass.plum,
            stats: [
                ("Best Realm", "\(KRGameLogic.highScore)"),
                ("Realms Begun", "\(KRGameLogic.gamesPlayed)")
            ]
        )
    }

    // MARK: - Tessera Card

    private var tesseraCard: some View {
        GameScoreCard(
            title: "Tessera",
            icon: "square.grid.3x3.fill",
            accentColor: Color.Compass.navyMid,
            stats: [
                ("Pictures Found", "\(TEGameLogic.highScore) / \(TECatalog.shared.puzzles.count)"),
                ("Puzzles Begun", "\(TEGameLogic.gamesPlayed)")
            ]
        )
    }

    // MARK: - Hashi Card

    private var hashiCard: some View {
        GameScoreCard(
            title: "Hashi",
            icon: "point.3.connected.trianglepath.dotted",
            accentColor: Color.Compass.aegean,
            stats: [
                ("Puzzles Solved", "\(HWGameLogic.highScore)"),
                ("Puzzles Begun", "\(HWGameLogic.gamesPlayed)")
            ]
        )
    }

    // MARK: - Numberlink Card

    private var numberlinkCard: some View {
        GameScoreCard(
            title: "Numberlink",
            icon: "point.topleft.down.to.point.bottomright.curvepath.fill",
            accentColor: Color.Compass.coral,
            stats: [
                ("Boards Solved", "\(NLGameLogic.highScore) / \(NLCatalog.shared.puzzles.count)"),
                ("Boards Begun", "\(NLGameLogic.gamesPlayed)")
            ]
        )
    }

    // MARK: - Sokoban Card

    private var sokobanCard: some View {
        GameScoreCard(
            title: "Sokoban",
            icon: "shippingbox.fill",
            accentColor: Color.Compass.terracotta,
            stats: [
                ("Levels Cleared", "\(SKGameLogic.highScore) / \(SKCatalog.shared.levels.count)"),
                ("Levels Begun", "\(SKGameLogic.gamesPlayed)")
            ]
        )
    }

    // MARK: - Shoal Card

    private var shoalCard: some View {
        GameScoreCard(
            title: "Shoal",
            icon: "fish.fill",
            accentColor: Color.Compass.aegeanLight,
            stats: [
                ("Levels Cleared", "\(SLGameLogic.highScore) / \(SLCatalog.shared.levels.count)"),
                ("Levels Begun", "\(SLGameLogic.gamesPlayed)")
            ]
        )
    }

    // MARK: - Minesweeper Card

    private var minesweeperCard: some View {
        let gamesWon = MinesweeperGameLogic.gamesWon
        let gamesPlayed = MinesweeperGameLogic.gamesPlayed
        let bestTimeEasy = UserDefaults.standard.integer(forKey: "MinesweeperBestTimeEasy")
        let winRate = gamesPlayed > 0 ? Int((Double(gamesWon) / Double(gamesPlayed)) * 100) : 0

        return GameScoreCard(
            title: "Minesweeper",
            icon: "flag.fill",
            accentColor: Color.Compass.coral,
            stats: [
                ("Games Won", "\(gamesWon)"),
                ("Win Rate", "\(winRate)%"),
                ("Games Played", "\(gamesPlayed)"),
                ("Best Time", bestTimeEasy > 0 ? String(format: "%d:%02d", bestTimeEasy / 60, bestTimeEasy % 60) : "-")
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

struct GameScoreCard: View {
    let title: String
    let icon: String
    let accentColor: Color
    let stats: [(label: String, value: String)]

    var body: some View {
        VStack(alignment: .leading, spacing: .Compass.base) {
            HStack(spacing: .Compass.md) {
                CompassIconContainer(icon: icon, tintColor: accentColor)

                Text(title)
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)

                Spacer()
            }

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: .Compass.md) {
                ForEach(Array(stats.enumerated()), id: \.offset) { _, stat in
                    StatItem(label: stat.label, value: stat.value, accentColor: accentColor)
                }
            }
        }
        .padding(.Compass.lg)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.lg)
                .fill(Color.Compass.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: .CompassRadius.lg)
                .stroke(Color.Compass.borderSubtle, lineWidth: 1)
        )
        .compassShadow(.sm)
    }
}

// MARK: - Stat Item

struct StatItem: View {
    let label: String
    let value: String
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: .Compass.xs) {
            Text(label)
                .font(.Compass.eyebrow)
                .tracking(1.5)
                .textCase(.uppercase)
                .foregroundStyle(Color.Compass.textTertiary)

            Text(value)
                .font(.Compass.overviewValue)
                .foregroundStyle(Color.Compass.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.Compass.md)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceSecondary)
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
