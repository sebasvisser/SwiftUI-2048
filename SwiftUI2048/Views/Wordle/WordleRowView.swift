//
//  WordleRowView.swift
//  SwiftUI2048
//
//  A row of 5 tiles in the Wordle game board.
//

import SwiftUI
import Combine

struct WordleRowView: View {
    let row: WordleRow
    let tileSize: CGFloat
    let shouldShake: Bool
    let isRevealing: Bool

    @State private var shakeOffset: CGFloat = 0
    @State private var lastShakeValue: Bool = false

    init(row: WordleRow, tileSize: CGFloat = 52, shouldShake: Bool = false, isRevealing: Bool = false) {
        self.row = row
        self.tileSize = tileSize
        self.shouldShake = shouldShake
        self.isRevealing = isRevealing
    }

    var body: some View {
        HStack(spacing: 5) {
            ForEach(Array(row.letters.enumerated()), id: \.element.id) { index, letter in
                WordleTileView(
                    letter: letter,
                    size: tileSize,
                    isRevealing: isRevealing,
                    revealDelay: Double(index) * 0.2
                )
            }
        }
        .offset(x: shakeOffset)
        .onAppear {
            lastShakeValue = shouldShake
        }
        .onReceive(Just(shouldShake)) { newValue in
            if newValue && !lastShakeValue {
                performShake()
            }
            lastShakeValue = newValue
        }
    }

    private func performShake() {
        let shakeDuration = 0.08
        let shakeDistance: CGFloat = 10

        withAnimation(.linear(duration: shakeDuration)) {
            shakeOffset = shakeDistance
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + shakeDuration) {
            withAnimation(.linear(duration: shakeDuration)) {
                shakeOffset = -shakeDistance
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + shakeDuration * 2) {
            withAnimation(.linear(duration: shakeDuration)) {
                shakeOffset = shakeDistance * 0.7
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + shakeDuration * 3) {
            withAnimation(.linear(duration: shakeDuration)) {
                shakeOffset = -shakeDistance * 0.7
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + shakeDuration * 4) {
            withAnimation(.linear(duration: shakeDuration)) {
                shakeOffset = 0
            }
        }
    }
}

#if DEBUG
struct WordleRowView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 5) {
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
        .background(Color.black)
        .previewLayout(.sizeThatFits)
    }
}
#endif
