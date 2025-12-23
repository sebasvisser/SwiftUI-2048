//
//  WordleTileView.swift
//  SwiftUI2048
//
//  A single tile in the Wordle game board.
//

import SwiftUI

struct WordleTileView: View {
    let letter: WordleLetter
    let size: CGFloat
    let isRevealing: Bool
    let revealDelay: Double
    let isCursor: Bool

    @State private var isFlipped = false
    @State private var showBack = false

    init(letter: WordleLetter, size: CGFloat = 52, isRevealing: Bool = false, revealDelay: Double = 0, isCursor: Bool = false) {
        self.letter = letter
        self.size = size
        self.isRevealing = isRevealing
        self.revealDelay = revealDelay
        self.isCursor = isCursor
    }

    var body: some View {
        ZStack {
            // Front side (pending state)
            tileFront
                .opacity(showBack ? 0 : 1)
                .scaleEffect(y: isFlipped ? 0.01 : 1)

            // Back side (revealed state)
            tileBack
                .opacity(showBack ? 1 : 0)
                .scaleEffect(y: showBack ? 1 : 0.01)
        }
        .frame(width: size, height: size)
        .onChange(of: isRevealing) { oldValue, newValue in
            if newValue && !oldValue && letter.state != .empty && letter.state != .pending {
                // Start flip animation with delay
                withAnimation(.easeInOut(duration: 0.25).delay(revealDelay)) {
                    isFlipped = true
                }
                // Switch to back side at midpoint
                DispatchQueue.main.asyncAfter(deadline: .now() + revealDelay + 0.125) {
                    withAnimation(.easeInOut(duration: 0.125)) {
                        showBack = true
                    }
                }
            }
        }
    }

    private var tileFront: some View {
        let gradientColors = Color.gradientForLetterState(letter.state == .pending ? .pending : .empty)
        return ZStack {
            LinearGradient(
                gradient: Gradient(colors: [gradientColors.0, gradientColors.1]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Show cursor border for active position, or regular border for empty tiles
            if isCursor && letter.state == .empty {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.wordlePendingStart, lineWidth: 3)
            } else if letter.state == .empty {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(borderColor, lineWidth: 2)
            }

            if let char = letter.character {
                Text(String(char))
                    .font(.system(size: size * 0.55, weight: .bold))
                    .foregroundColor(.white)
                    .shadow(color: Color.black.opacity(0.3), radius: 1, x: 0, y: 1)
            }
        }
        .cornerRadius(6)
        .scaleEffect(letter.character != nil && letter.state == .pending ? 1.05 : 1.0)
        .animation(.spring(response: 0.15, dampingFraction: 0.6), value: letter.character)
    }

    private var tileBack: some View {
        let gradientColors = Color.gradientForLetterState(letter.state)
        return ZStack {
            LinearGradient(
                gradient: Gradient(colors: [gradientColors.0, gradientColors.1]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if let char = letter.character {
                Text(String(char))
                    .font(.system(size: size * 0.55, weight: .bold))
                    .foregroundColor(.white)
                    .shadow(color: Color.black.opacity(0.3), radius: 1, x: 0, y: 1)
            }
        }
        .cornerRadius(6)
    }

    private var borderColor: Color {
        Color.borderForLetterState(letter.state)
    }

}

// MARK: - Simple Tile (No Animation)

struct SimpleWordleTileView: View {
    let letter: WordleLetter
    let size: CGFloat

    init(letter: WordleLetter, size: CGFloat = 52) {
        self.letter = letter
        self.size = size
    }

    var body: some View {
        let gradientColors = Color.gradientForLetterState(letter.state)
        return ZStack {
            LinearGradient(
                gradient: Gradient(colors: [gradientColors.0, gradientColors.1]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if letter.state == .empty {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.borderForLetterState(letter.state), lineWidth: 2)
            }

            if let char = letter.character {
                Text(String(char))
                    .font(.system(size: size * 0.55, weight: .bold))
                    .foregroundColor(.white)
                    .shadow(color: Color.black.opacity(0.3), radius: 1, x: 0, y: 1)
            }
        }
        .frame(width: size, height: size)
        .cornerRadius(6)
    }
}

#if DEBUG
struct WordleTileView_Previews: PreviewProvider {
    static var previews: some View {
        HStack(spacing: 5) {
            SimpleWordleTileView(letter: WordleLetter())
            SimpleWordleTileView(letter: WordleLetter(character: "A", state: .pending))
            SimpleWordleTileView(letter: WordleLetter(character: "B", state: .correct))
            SimpleWordleTileView(letter: WordleLetter(character: "C", state: .present))
            SimpleWordleTileView(letter: WordleLetter(character: "D", state: .absent))
        }
        .padding()
        .background(Color.black)
        .previewLayout(.sizeThatFits)
    }
}
#endif
