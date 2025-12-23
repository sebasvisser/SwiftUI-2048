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

            VStack(spacing: 5) {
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
        let maxWidth = (size.width - 4 * 5) / 5  // 5 tiles with 4 gaps of 5pt
        let maxHeight = (size.height - 5 * 5) / 6  // 6 rows with 5 gaps of 5pt

        let calculatedSize = min(maxWidth, maxHeight)
        return min(max(calculatedSize, 50), 70)  // Clamp between 50 and 70
    }
}

#if DEBUG
struct WordleBoardView_Previews: PreviewProvider {
    static var previews: some View {
        WordleBoardView(gameLogic: WordleGameLogic())
            .frame(width: 300, height: 400)
            .background(Color.black)
            .previewLayout(.sizeThatFits)
    }
}
#endif
