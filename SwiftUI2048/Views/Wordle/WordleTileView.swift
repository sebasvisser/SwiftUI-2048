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
                withAnimation(.Compass.expressive.delay(revealDelay)) {
                    isFlipped = true
                }
                // Switch to back side at midpoint; add haptic
                DispatchQueue.main.asyncAfter(deadline: .now() + revealDelay + 0.125) {
                    let haptic = UIImpactFeedbackGenerator(style: .light)
                    haptic.impactOccurred()
                    withAnimation(.Compass.expressive) {
                        showBack = true
                    }
                }
            }
        }
    }

    private var tileFront: some View {
        let tileColor = Color.compassColorForLetterState(letter.state == .pending ? .pending : .empty)
        return ZStack {
            RoundedRectangle(cornerRadius: .CompassRadius.sm)
                .fill(tileColor)

            // Show cursor border for active position, or regular border for empty tiles
            if isCursor && letter.state == .empty {
                RoundedRectangle(cornerRadius: .CompassRadius.sm)
                    .stroke(Color.Compass.interactivePrimary, lineWidth: 3)
            } else if letter.state == .empty {
                RoundedRectangle(cornerRadius: .CompassRadius.sm)
                    .stroke(Color.borderForLetterState(letter.state), lineWidth: 2)
            }

            if let char = letter.character {
                Text(String(char))
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textOnAccent)
                    .compassShadow(.sm)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: .CompassRadius.sm))
        .scaleEffect(letter.character != nil && letter.state == .pending ? 1.05 : 1.0)
        .animation(.Compass.micro, value: letter.character)
    }

    private var tileBack: some View {
        let tileColor = Color.compassColorForLetterState(letter.state)
        return ZStack {
            RoundedRectangle(cornerRadius: .CompassRadius.sm)
                .fill(tileColor)

            if let char = letter.character {
                Text(String(char))
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textOnAccent)
                    .compassShadow(.sm)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: .CompassRadius.sm))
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
        let tileColor = Color.compassColorForLetterState(letter.state)
        return ZStack {
            RoundedRectangle(cornerRadius: .CompassRadius.sm)
                .fill(tileColor)

            if letter.state == .empty {
                RoundedRectangle(cornerRadius: .CompassRadius.sm)
                    .stroke(Color.borderForLetterState(letter.state), lineWidth: 2)
            }

            if let char = letter.character {
                Text(String(char))
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textOnAccent)
                    .compassShadow(.sm)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: .CompassRadius.sm))
    }
}

#if DEBUG
struct WordleTileView_Previews: PreviewProvider {
    static var previews: some View {
        HStack(spacing: .Compass.sm) {
            SimpleWordleTileView(letter: WordleLetter())
            SimpleWordleTileView(letter: WordleLetter(character: "A", state: .pending))
            SimpleWordleTileView(letter: WordleLetter(character: "B", state: .correct))
            SimpleWordleTileView(letter: WordleLetter(character: "C", state: .present))
            SimpleWordleTileView(letter: WordleLetter(character: "D", state: .absent))
        }
        .padding()
        .background(Color.Compass.surfacePrimary)
        .previewLayout(.sizeThatFits)
    }
}
#endif
