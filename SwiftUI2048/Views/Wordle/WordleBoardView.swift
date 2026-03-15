//
//  WordleBoardView.swift
//  SwiftUI2048
//
//  The complete 6x5 game board for Wordle.
//

// TODO: [Compass Design System] Migration needed:
// - Row spacing 5pt → CGFloat.Compass.xs (4pt) or CGFloat.Compass.sm (8pt)
// - Tile gap 5pt in calculateTileSize → match chosen Compass spacing token
// - Tile size clamp (50-70) → review against Compass spacing scale
// - Add scroll reveal animation for board rows using Animation.Compass.expressive
// - Preview background Color.black → Color.Compass.surfacePrimary

import SwiftUI

struct WordleBoardView: View {
    @ObservedObject var gameLogic: WordleGameLogic

    var body: some View {
        GeometryReader { geometry in
            let tileSize = calculateTileSize(for: geometry.size)

            VStack(spacing: 5) { // TODO: [Compass] → CGFloat.Compass.xs (4pt) or .sm (8pt)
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
        let maxWidth = (size.width - 4 * 5) / 5  // TODO: [Compass] gap → CGFloat.Compass.xs or .sm
        let maxHeight = (size.height - 5 * 5) / 6  // TODO: [Compass] gap → CGFloat.Compass.xs or .sm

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
