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
            // Semi-transparent background
            Color.black.opacity(0.6)
                .edgesIgnoringSafeArea(.all)
                .onTapGesture {
                    isPresented = false
                }

            // Modal card with rounded corners (matching FlappyBird style)
            VStack(spacing: 20) {
                // Header with close button
                HStack {
                    Spacer()
                    Text("STATISTICS")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .tracking(2)
                    Spacer()
                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.white.opacity(0.4))
                    }
                }

                // Game result (if game just ended)
                if let result = gameResult {
                    gameResultView(result)
                }

                // Stats grid
                HStack(spacing: 12) {
                    StatBox(value: statistics.gamesPlayed, label: "Played")
                    StatBox(value: statistics.winPercentage, label: "Win %")
                    StatBox(value: statistics.currentStreak, label: "Current\nStreak")
                    StatBox(value: statistics.maxStreak, label: "Max\nStreak")
                }

                // Guess distribution
                VStack(alignment: .leading, spacing: 8) {
                    Text("GUESS DISTRIBUTION")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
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
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                    }
                }

                // Play again button
                if gameResult != nil {
                    Button(action: {
                        onPlayAgain()
                        isPresented = false
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 16, weight: .bold))
                            Text("PLAY AGAIN")
                                .font(.system(size: 16, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                    }
                    .buttonStyle(.glass)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 28)
            .frame(width: 320)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color(red: 0.15, green: 0.17, blue: 0.22),
                                Color(red: 0.12, green: 0.14, blue: 0.18)
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.4), radius: 20, x: 0, y: 10)
        }
        .transition(.opacity)
    }

    @ViewBuilder
    private func gameResultView(_ result: WordleGameStatus) -> some View {
        VStack(spacing: 8) {
            switch result {
            case .won(let attempts):
                Text("YOU WON!")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Color.wordleCorrectStart)
                    .shadow(color: Color.wordleCorrectEnd.opacity(0.5), radius: 6, x: 0, y: 0)
                Text("Solved in \(attempts) \(attempts == 1 ? "guess" : "guesses")")
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
            case .lost:
                Text("GAME OVER")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Color.wordlePresentStart)
                    .shadow(color: Color.wordlePresentEnd.opacity(0.5), radius: 6, x: 0, y: 0)
                if let answer = answer {
                    Text("The word was: \(answer)")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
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
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.gray)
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
        HStack(spacing: 8) {
            Text("\(guessNumber)")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 16)

            GeometryReader { geometry in
                let percentage = maxCount > 0 ? CGFloat(count) / CGFloat(maxCount) : 0
                let minWidth: CGFloat = count > 0 ? 24 : 8

                HStack {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                gradient: Gradient(colors: isCurrentResult
                                    ? [Color.wordleCorrectStart, Color.wordleCorrectEnd]
                                    : [Color.wordleAbsentStart, Color.wordleAbsentEnd]
                                ),
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(minWidth, geometry.size.width * percentage))
                        .cornerRadius(4)
                        .overlay(
                            Text("\(count)")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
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
