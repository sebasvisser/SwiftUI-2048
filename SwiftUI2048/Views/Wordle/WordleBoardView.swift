//
//  WordleBoardView.swift
//  SwiftUI2048
//
//  The complete 6x5 game board for Wordle.
//

import SwiftUI

struct WordleBoardView: View {
    @ObservedObject var gameLogic: WordleGameLogic

    var body: some View {
        GeometryReader { geometry in
            let tileSize = calculateTileSize(for: geometry.size)

            VStack(spacing: .Compass.sm) {
                ForEach(Array(gameLogic.board.enumerated()), id: \.element.id) { index, row in
                    WordleRowView(
                        row: row,
                        tileSize: tileSize,
                        shouldShake: gameLogic.shakeCurrentRow && index == gameLogic.currentRow,
                        isRevealing: gameLogic.revealingRow == index,
                        cursorPosition: index == gameLogic.currentRow && gameLogic.gameStatus == .playing ? gameLogic.currentCol : nil
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func calculateTileSize(for size: CGSize) -> CGFloat {
        let gap: CGFloat = .Compass.sm
        let maxWidth = (size.width - 4 * gap) / 5
        let maxHeight = (size.height - 5 * gap) / 6

        let calculatedSize = min(maxWidth, maxHeight)
        return min(max(calculatedSize, 50), 70)  // Clamp between 50 and 70
    }
}

#if DEBUG
struct WordleBoardView_Previews: PreviewProvider {
    static var previews: some View {
        WordleBoardView(gameLogic: WordleGameLogic())
            .frame(width: 300, height: 400)
            .background(Color.Compass.surfacePrimary)
            .previewLayout(.sizeThatFits)
    }
}
#endif
