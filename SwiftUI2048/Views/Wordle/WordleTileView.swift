//
//  WordleTileView.swift
//  SwiftUI2048
//
//  A single tile in the Wordle game board.
//

// TODO: [Compass Design System] Migration needed:
// - Tile gradients → Color.Compass.* tokens (see WordleModels.swift for color mapping)
// - cornerRadius(6) → CGFloat.CompassRadius.xs (4pt) or .sm (8pt)
// - Letter font .system(size: size*0.55, weight: .bold) → Font.Compass.cardTitle (22pt Playfair Display) or scaled
// - .foregroundColor(.white) → Color.Compass.textPrimary
// - Text shadow Color.black.opacity(0.3) → .compassShadow(.sm) navy-based
// - Cursor border Color.wordlePendingStart → Color.Compass.interactivePrimary
// - Border color .wordleTileBorder → Color.Compass.borderSubtle
// - Flip animation .easeInOut → Animation.Compass.expressive
// - Pop animation .spring(response:0.15) → Animation.Compass.micro
// - Add haptic feedback (UIImpactFeedbackGenerator .light) on tile flip reveal
// - Preview background Color.black → Color.Compass.surfacePrimary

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
                withAnimation(.easeInOut(duration: 0.25).delay(revealDelay)) { // TODO: [Compass] → Animation.Compass.expressive
                    isFlipped = true
                }
                // Switch to back side at midpoint
                DispatchQueue.main.asyncAfter(deadline: .now() + revealDelay + 0.125) {
                    withAnimation(.easeInOut(duration: 0.125)) { // TODO: [Compass] → Animation.Compass.expressive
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
                RoundedRectangle(cornerRadius: 6) // TODO: [Compass] → CGFloat.CompassRadius.xs or .sm
                    .stroke(Color.wordlePendingStart, lineWidth: 3) // TODO: [Compass] → Color.Compass.interactivePrimary
            } else if letter.state == .empty {
                RoundedRectangle(cornerRadius: 6) // TODO: [Compass] → CGFloat.CompassRadius.xs or .sm
                    .stroke(borderColor, lineWidth: 2) // TODO: [Compass] borderColor → Color.Compass.borderSubtle
            }

            if let char = letter.character {
                Text(String(char))
                    .font(.system(size: size * 0.55, weight: .bold)) // TODO: [Compass] → Font.Compass.cardTitle (22pt Playfair Display) or proportional
                    .foregroundColor(.white)                          // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color.black.opacity(0.3), radius: 1, x: 0, y: 1) // TODO: [Compass] → .compassShadow(.sm) navy-based
            }
        }
        .cornerRadius(6) // TODO: [Compass] → CGFloat.CompassRadius.xs or .sm
        .scaleEffect(letter.character != nil && letter.state == .pending ? 1.05 : 1.0)
        .animation(.spring(response: 0.15, dampingFraction: 0.6), value: letter.character) // TODO: [Compass] → Animation.Compass.micro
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
                    .font(.system(size: size * 0.55, weight: .bold)) // TODO: [Compass] → Font.Compass.cardTitle or proportional
                    .foregroundColor(.white)                          // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color.black.opacity(0.3), radius: 1, x: 0, y: 1) // TODO: [Compass] → .compassShadow(.sm)
            }
        }
        .cornerRadius(6) // TODO: [Compass] → CGFloat.CompassRadius.xs or .sm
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
                RoundedRectangle(cornerRadius: 6) // TODO: [Compass] → CGFloat.CompassRadius.xs or .sm
                    .stroke(Color.borderForLetterState(letter.state), lineWidth: 2) // TODO: [Compass] → Color.Compass.borderSubtle
            }

            if let char = letter.character {
                Text(String(char))
                    .font(.system(size: size * 0.55, weight: .bold)) // TODO: [Compass] → Font.Compass.cardTitle or proportional
                    .foregroundColor(.white)                          // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color.black.opacity(0.3), radius: 1, x: 0, y: 1) // TODO: [Compass] → .compassShadow(.sm)
            }
        }
        .frame(width: size, height: size)
        .cornerRadius(6) // TODO: [Compass] → CGFloat.CompassRadius.xs or .sm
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
