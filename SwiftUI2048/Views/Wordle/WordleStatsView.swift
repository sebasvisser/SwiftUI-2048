//
//  WordleStatsView.swift
//  SwiftUI2048
//
//  Statistics display for Wordle game.
//

// TODO: [Compass Design System] Migration needed:
// - Modal background gradient → Color.Compass.surfaceElevated (adaptive)
// - Modal overlay border Color.white.opacity(0.1) → Color.Compass.borderSubtle
// - Modal shadow → .compassShadow(.xl) navy-based
// - Modal cornerRadius(20) → CGFloat.CompassRadius.xl (28pt)
// - Backdrop Color.black.opacity(0.6) → Color.Compass.surfacePrimary.opacity(0.6)
// - "STATISTICS" header font → Font.Compass.eyebrow (11pt Montserrat) with tracking
// - Close button color .white.opacity(0.4) → Color.Compass.textTertiary
// - Stat value font .system(size:32) → Font.Compass.sectionTitle (28pt Playfair Display)
// - Stat label font .system(size:11) → Font.Compass.eyebrow (11pt Montserrat)
// - Stat label color .gray → Color.Compass.textTertiary
// - "GUESS DISTRIBUTION" label → Font.Compass.eyebrow, Color.Compass.textSecondary
// - Distribution bar colors → Color.Compass.statusSuccess (correct), Color.Compass.textTertiary (absent)
// - Distribution number font → Font.Compass.caption (13pt Lato)
// - Game result "YOU WON!" color → Color.Compass.statusSuccess
// - Game result "GAME OVER" color → Color.Compass.statusWarning or .coral
// - Result detail font .system(size:14) → Font.Compass.bodySmall (15pt Lato)
// - Result detail color .gray → Color.Compass.textSecondary
// - "No data" text → Font.Compass.bodySmall, Color.Compass.textTertiary
// - Button font → Font.Compass.bodySmall (15pt Lato)
// - All .foregroundColor(.white) → Color.Compass.textPrimary
// - Spacing 20 → CGFloat.Compass.lg, 12 → CGFloat.Compass.md, 8 → CGFloat.Compass.sm
// - Padding 24 → CGFloat.Compass.xl, 28 → CGFloat.Compass.xxl
// - Width 320 → responsive or Compass layout token
// - .transition(.opacity) animation → Animation.Compass.standard
// - Add haptic feedback on play again button tap
// - Support light/dark adaptive theming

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
            // TODO: [Compass] → Color.Compass.surfacePrimary.opacity(0.6)
            Color.black.opacity(0.6)
                .edgesIgnoringSafeArea(.all)
                .onTapGesture {
                    isPresented = false
                }

            // Modal card with rounded corners (matching FlappyBird style)
            VStack(spacing: 20) { // TODO: [Compass] → CGFloat.Compass.lg
                // Header with close button
                HStack {
                    Spacer()
                    Text("STATISTICS")
                        .font(.system(size: 16, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow (11pt Montserrat)
                        .foregroundColor(.white)                 // TODO: [Compass] → Color.Compass.textPrimary
                        .tracking(2)
                    Spacer()
                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.white.opacity(0.4)) // TODO: [Compass] → Color.Compass.textTertiary
                    }
                }

                // Game result (if game just ended)
                if let result = gameResult {
                    gameResultView(result)
                }

                // Stats grid
                HStack(spacing: 12) { // TODO: [Compass] → CGFloat.Compass.md
                    StatBox(value: statistics.gamesPlayed, label: "Played")
                    StatBox(value: statistics.winPercentage, label: "Win %")
                    StatBox(value: statistics.currentStreak, label: "Current\nStreak")
                    StatBox(value: statistics.maxStreak, label: "Max\nStreak")
                }

                // Guess distribution
                VStack(alignment: .leading, spacing: 8) { // TODO: [Compass] → CGFloat.Compass.sm
                    Text("GUESS DISTRIBUTION")
                        .font(.system(size: 12, weight: .bold))   // TODO: [Compass] → Font.Compass.eyebrow (11pt Montserrat)
                        .foregroundColor(.white.opacity(0.6))     // TODO: [Compass] → Color.Compass.textSecondary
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
                            .font(.system(size: 14))    // TODO: [Compass] → Font.Compass.bodySmall (15pt Lato)
                            .foregroundColor(.gray)      // TODO: [Compass] → Color.Compass.textTertiary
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
                                .font(.system(size: 16, weight: .bold)) // TODO: [Compass] → Font.Compass.bodySmall (15pt Lato)
                            Text("PLAY AGAIN")
                                .font(.system(size: 16, weight: .bold)) // TODO: [Compass] → Font.Compass.bodySmall (15pt Lato)
                        }
                        .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14) // TODO: [Compass] → CGFloat.Compass.base (16pt) or .md (12pt)
                    }
                    .buttonStyle(.glass)
                }
            }
            .padding(.horizontal, 24) // TODO: [Compass] → CGFloat.Compass.xl
            .padding(.vertical, 28)   // TODO: [Compass] → CGFloat.Compass.xxl (32pt)
            .frame(width: 320)
            .background(
                RoundedRectangle(cornerRadius: 20) // TODO: [Compass] → CGFloat.CompassRadius.xl (28pt)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color(red: 0.15, green: 0.17, blue: 0.22), // TODO: [Compass] → Color.Compass.surfaceElevated
                                Color(red: 0.12, green: 0.14, blue: 0.18)  // TODO: [Compass] → Color.Compass.surfaceElevated
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20) // TODO: [Compass] → CGFloat.CompassRadius.xl (28pt)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1) // TODO: [Compass] → Color.Compass.borderSubtle
            )
            .shadow(color: Color.black.opacity(0.4), radius: 20, x: 0, y: 10) // TODO: [Compass] → .compassShadow(.xl) navy-based
        }
        .transition(.opacity)
    }

    @ViewBuilder
    private func gameResultView(_ result: WordleGameStatus) -> some View {
        VStack(spacing: 8) { // TODO: [Compass] → CGFloat.Compass.sm
            switch result {
            case .won(let attempts):
                Text("YOU WON!")
                    .font(.system(size: 24, weight: .bold))      // TODO: [Compass] → Font.Compass.sectionTitle (28pt Playfair Display)
                    .foregroundColor(Color.wordleCorrectStart)    // TODO: [Compass] → Color.Compass.statusSuccess
                    .shadow(color: Color.wordleCorrectEnd.opacity(0.5), radius: 6, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.md)
                Text("Solved in \(attempts) \(attempts == 1 ? "guess" : "guesses")")
                    .font(.system(size: 14))     // TODO: [Compass] → Font.Compass.bodySmall (15pt Lato)
                    .foregroundColor(.gray)       // TODO: [Compass] → Color.Compass.textSecondary
            case .lost:
                Text("GAME OVER")
                    .font(.system(size: 24, weight: .bold))    // TODO: [Compass] → Font.Compass.sectionTitle (28pt Playfair Display)
                    .foregroundColor(Color.wordlePresentStart)  // TODO: [Compass] → Color.Compass.statusWarning or .coral
                    .shadow(color: Color.wordlePresentEnd.opacity(0.5), radius: 6, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.md)
                if let answer = answer {
                    Text("The word was: \(answer)")
                        .font(.system(size: 14, weight: .semibold)) // TODO: [Compass] → Font.Compass.bodySmall (15pt Lato)
                        .foregroundColor(.white)                     // TODO: [Compass] → Color.Compass.textPrimary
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
        VStack(spacing: 4) { // TODO: [Compass] → CGFloat.Compass.xs
            Text("\(value)")
                .font(.system(size: 32, weight: .bold)) // TODO: [Compass] → Font.Compass.sectionTitle (28pt Playfair Display)
                .foregroundColor(.white)                 // TODO: [Compass] → Color.Compass.textPrimary
            Text(label)
                .font(.system(size: 11))    // TODO: [Compass] → Font.Compass.eyebrow (11pt Montserrat)
                .foregroundColor(.gray)      // TODO: [Compass] → Color.Compass.textTertiary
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
        HStack(spacing: 8) { // TODO: [Compass] → CGFloat.Compass.sm
            Text("\(guessNumber)")
                .font(.system(size: 14, weight: .bold)) // TODO: [Compass] → Font.Compass.bodySmall (15pt Lato)
                .foregroundColor(.white)                  // TODO: [Compass] → Color.Compass.textPrimary
                .frame(width: 16)

            GeometryReader { geometry in
                let percentage = maxCount > 0 ? CGFloat(count) / CGFloat(maxCount) : 0
                let minWidth: CGFloat = count > 0 ? 24 : 8

                HStack {
                    Rectangle()
                        .fill(
                            // TODO: [Compass] correct → Color.Compass.statusSuccess, absent → Color.Compass.textTertiary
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
                        .cornerRadius(4) // TODO: [Compass] → CGFloat.CompassRadius.xs
                        .overlay(
                            Text("\(count)")
                                .font(.system(size: 12, weight: .bold)) // TODO: [Compass] → Font.Compass.caption (13pt Lato)
                                .foregroundColor(.white)                 // TODO: [Compass] → Color.Compass.textPrimary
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
