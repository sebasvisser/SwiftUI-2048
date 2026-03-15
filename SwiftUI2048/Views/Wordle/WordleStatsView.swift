//
//  WordleStatsView.swift
//  SwiftUI2048
//
//  Statistics display for Wordle game.
//

import SwiftUI

struct WordleStatistics: Codable {
    var gamesPlayed: Int = 0
    var gamesWon: Int = 0
    var currentStreak: Int = 0
    var maxStreak: Int = 0
    var guessDistribution: [Int] = [0, 0, 0, 0, 0, 0]
    var lastPlayedDate: Date?
    var lastCompletedDate: Date?

    var winPercentage: Int {
        guard gamesPlayed > 0 else { return 0 }
        return Int((Double(gamesWon) / Double(gamesPlayed) * 100).rounded())
    }

    var maxGuessCount: Int {
        guessDistribution.max() ?? 1
    }
}

class WordleStatisticsManager {
    static let shared = WordleStatisticsManager()

    private let statsKey = "wordleStatistics"

    private init() {}

    func getStatistics() -> WordleStatistics {
        guard let data = UserDefaults.standard.data(forKey: statsKey),
              let stats = try? JSONDecoder().decode(WordleStatistics.self, from: data) else {
            return WordleStatistics()
        }
        return stats
    }

    func saveStatistics(_ stats: WordleStatistics) {
        if let data = try? JSONEncoder().encode(stats) {
            UserDefaults.standard.set(data, forKey: statsKey)
        }
    }

    func recordGame(won: Bool, attempts: Int?) {
        var stats = getStatistics()
        stats.gamesPlayed += 1

        if won, let attempts = attempts {
            stats.gamesWon += 1
            stats.currentStreak += 1
            stats.maxStreak = max(stats.maxStreak, stats.currentStreak)

            if attempts >= 1 && attempts <= 6 {
                stats.guessDistribution[attempts - 1] += 1
            }
        } else {
            stats.currentStreak = 0
        }

        stats.lastPlayedDate = Date()
        if won {
            stats.lastCompletedDate = Date()
        }

        saveStatistics(stats)
    }

    func resetStatistics() {
        saveStatistics(WordleStatistics())
    }
}

struct WordleStatsView: View {
    @Binding var isPresented: Bool
    let statistics: WordleStatistics
    let gameResult: WordleGameStatus?
    let answer: String?
    let onPlayAgain: () -> Void

    var body: some View {
        ZStack {
            Color.Compass.surfacePrimary.opacity(0.6)
                .edgesIgnoringSafeArea(.all)
                .onTapGesture {
                    isPresented = false
                }

            // Modal card
            VStack(spacing: .Compass.lg) {
                // Header with close button
                HStack {
                    Spacer()
                    Text("STATISTICS")
                        .compassEyebrow()
                    Spacer()
                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(Color.Compass.textTertiary)
                    }
                }

                // Game result (if game just ended)
                if let result = gameResult {
                    gameResultView(result)
                }

                // Stats grid
                HStack(spacing: .Compass.md) {
                    StatBox(value: statistics.gamesPlayed, label: "Played")
                    StatBox(value: statistics.winPercentage, label: "Win %")
                    StatBox(value: statistics.currentStreak, label: "Current\nStreak")
                    StatBox(value: statistics.maxStreak, label: "Max\nStreak")
                }

                // Guess distribution
                VStack(alignment: .leading, spacing: .Compass.sm) {
                    Text("GUESS DISTRIBUTION")
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textSecondary)
                        .tracking(1)

                    if statistics.gamesPlayed > 0 {
                        ForEach(0..<6, id: \.self) { index in
                            GuessDistributionRow(
                                guessNumber: index + 1,
                                count: statistics.guessDistribution[index],
                                maxCount: statistics.maxGuessCount,
                                isCurrentResult: isCurrentGuess(index + 1)
                            )
                        }
                    } else {
                        Text("No data")
                            .font(.Compass.bodySmall)
                            .foregroundStyle(Color.Compass.textTertiary)
                    }
                }

                // Play again button
                if gameResult != nil {
                    Button(action: {
                        let haptic = UIImpactFeedbackGenerator(style: .medium)
                        haptic.impactOccurred()
                        onPlayAgain()
                        isPresented = false
                    }) {
                        HStack(spacing: .Compass.sm) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.Compass.bodySmall)
                            Text("PLAY AGAIN")
                                .font(.Compass.bodySmall)
                        }
                        .foregroundStyle(Color.Compass.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, .Compass.base)
                    }
                    .buttonStyle(.glass)
                }
            }
            .padding(.horizontal, .Compass.xl)
            .padding(.vertical, .Compass.xxl)
            .frame(width: 320)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.xl)
                    .fill(Color.Compass.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: .CompassRadius.xl)
                    .stroke(Color.Compass.borderSubtle, lineWidth: 1)
            )
            .compassShadow(.xl)
        }
        .transition(.opacity)
    }

    @ViewBuilder
    private func gameResultView(_ result: WordleGameStatus) -> some View {
        VStack(spacing: .Compass.sm) {
            switch result {
            case .won(let attempts):
                Text("YOU WON!")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.statusSuccess)
                    .compassShadow(.md)
                Text("Solved in \(attempts) \(attempts == 1 ? "guess" : "guesses")")
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textSecondary)
            case .lost:
                Text("GAME OVER")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.coral)
                    .compassShadow(.md)
                if let answer = answer {
                    Text("The word was: \(answer)")
                        .font(.Compass.bodySmall)
                        .foregroundStyle(Color.Compass.textPrimary)
                }
            case .playing:
                EmptyView()
            }
        }
        .padding()
    }

    private func isCurrentGuess(_ guess: Int) -> Bool {
        if case .won(let attempts) = gameResult {
            return attempts == guess
        }
        return false
    }
}

struct StatBox: View {
    let value: Int
    let label: String

    var body: some View {
        VStack(spacing: .Compass.xs) {
            Text("\(value)")
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)
            Text(label)
                .font(.Compass.eyebrow)
                .foregroundStyle(Color.Compass.textTertiary)
                .multilineTextAlignment(.center)
        }
        .frame(minWidth: 60)
    }
}

struct GuessDistributionRow: View {
    let guessNumber: Int
    let count: Int
    let maxCount: Int
    let isCurrentResult: Bool

    var body: some View {
        HStack(spacing: .Compass.sm) {
            Text("\(guessNumber)")
                .font(.Compass.bodySmall)
                .foregroundStyle(Color.Compass.textPrimary)
                .frame(width: 16)

            GeometryReader { geometry in
                let percentage = maxCount > 0 ? CGFloat(count) / CGFloat(maxCount) : 0
                let minWidth: CGFloat = count > 0 ? 24 : 8

                HStack {
                    Rectangle()
                        .fill(isCurrentResult ? Color.Compass.statusSuccess : Color.Compass.textTertiary)
                        .frame(width: max(minWidth, geometry.size.width * percentage))
                        .cornerRadius(.CompassRadius.xs)
                        .overlay(
                            Text("\(count)")
                                .font(.Compass.caption)
                                .foregroundStyle(Color.Compass.textOnAccent)
                                .padding(.trailing, 6),
                            alignment: .trailing
                        )
                    Spacer()
                }
            }
            .frame(height: 20)
        }
    }
}

#if DEBUG
struct WordleStatsView_Previews: PreviewProvider {
    static var previews: some View {
        WordleStatsView(
            isPresented: .constant(true),
            statistics: WordleStatistics(
                gamesPlayed: 42,
                gamesWon: 38,
                currentStreak: 5,
                maxStreak: 12,
                guessDistribution: [1, 3, 8, 15, 9, 2]
            ),
            gameResult: .won(attempts: 4),
            answer: nil,
            onPlayAgain: {}
        )
    }
}
#endif
