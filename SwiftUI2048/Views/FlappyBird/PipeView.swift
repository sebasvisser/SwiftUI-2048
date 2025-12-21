//
//  PipeView.swift
//  SwiftUI2048
//
//  Pipe obstacle components with gradient styling.
//

import SwiftUI

// MARK: - Single Pipe

struct PipeView: View {
    let height: CGFloat
    let isTop: Bool

    var body: some View {
        ZStack(alignment: isTop ? .bottom : .top) {
            // Main pipe body with gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.pipeGradientStart,
                    Color.pipeGradientEnd
                ]),
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: Pipe.width, height: height)

            // Pipe cap (wider section at opening)
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.pipeGradientEnd,
                    Color.pipeGradientStart
                ]),
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: Pipe.width + 12, height: 28)
            .cornerRadius(4)
        }
        .shadow(color: Color.pipeGradientEnd.opacity(0.5), radius: 8, x: 0, y: 0)
    }
}

// MARK: - Pipe Pair (Top + Bottom)

struct PipePairView: View {
    let pipe: Pipe
    let gameHeight: CGFloat

    private var topPipeHeight: CGFloat {
        max(0, pipe.gapCenterY - pipe.gapSize / 2)
    }

    private var bottomPipeHeight: CGFloat {
        max(0, gameHeight - (pipe.gapCenterY + pipe.gapSize / 2))
    }

    var body: some View {
        ZStack(alignment: .top) {
            // Top pipe
            VStack(spacing: 0) {
                PipeView(height: topPipeHeight, isTop: true)
                Spacer()
            }

            // Bottom pipe
            VStack(spacing: 0) {
                Spacer()
                PipeView(height: bottomPipeHeight, isTop: false)
            }
        }
        .frame(width: Pipe.width + 12, height: gameHeight)
        .position(x: pipe.x + Pipe.width / 2, y: gameHeight / 2)
    }
}

#if DEBUG
struct PipeView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.black
            PipePairView(
                pipe: Pipe(x: 150, gapCenterY: 200),
                gameHeight: 400
            )
        }
        .previewLayout(.fixed(width: 300, height: 400))
    }
}
#endif
