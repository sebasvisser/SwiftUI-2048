//
//  WordleRowView.swift
//  SwiftUI2048
//
//  A row of 5 tiles in the Wordle game board.
//

import SwiftUI

struct WordleRowView: View {
    let row: WordleRow
    let tileSize: CGFloat
    let shouldShake: Bool
    let isRevealing: Bool
    let cursorPosition: Int?  // nil if not the active row

    @State private var shakeOffset: CGFloat = 0

    init(row: WordleRow, tileSize: CGFloat = 52, shouldShake: Bool = false, isRevealing: Bool = false, cursorPosition: Int? = nil) {
        self.row = row
        self.tileSize = tileSize
        self.shouldShake = shouldShake
        self.isRevealing = isRevealing
        self.cursorPosition = cursorPosition
    }

    var body: some View {
        HStack(spacing: .Compass.sm) {
            ForEach(Array(row.letters.enumerated()), id: \.element.id) { index, letter in
                WordleTileView(
                    letter: letter,
                    size: tileSize,
                    isRevealing: isRevealing,
                    revealDelay: Double(index) * 0.2,
                    isCursor: cursorPosition == index
                )
            }
        }
        .offset(x: shakeOffset)
        .onChange(of: shouldShake) { oldValue, newValue in
            if newValue && !oldValue {
                performShake()
            }
        }
    }

    private func performShake() {
        let shakeDuration = 0.08
        let shakeDistance: CGFloat = 10

        let haptic = UIImpactFeedbackGenerator(style: .medium)
        haptic.impactOccurred()

        withAnimation(.Compass.snappy) {
            shakeOffset = shakeDistance
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + shakeDuration) {
            withAnimation(.Compass.snappy) {
                shakeOffset = -shakeDistance
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + shakeDuration * 2) {
            withAnimation(.Compass.snappy) {
                shakeOffset = shakeDistance * 0.7
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + shakeDuration * 3) {
            withAnimation(.Compass.snappy) {
                shakeOffset = -shakeDistance * 0.7
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + shakeDuration * 4) {
            withAnimation(.Compass.snappy) {
                shakeOffset = 0
            }
        }
    }
}

#if DEBUG
struct WordleRowView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: .Compass.sm) {
            WordleRowView(row: WordleRow())
            WordleRowView(row: {
                var row = WordleRow()
                row.letters[0] = WordleLetter(character: "H", state: .correct)
                row.letters[1] = WordleLetter(character: "E", state: .present)
                row.letters[2] = WordleLetter(character: "L", state: .absent)
                row.letters[3] = WordleLetter(character: "L", state: .absent)
                row.letters[4] = WordleLetter(character: "O", state: .correct)
                return row
            }())
        }
        .padding()
        .background(Color.Compass.surfacePrimary)
        .previewLayout(.sizeThatFits)
    }
}
#endif
