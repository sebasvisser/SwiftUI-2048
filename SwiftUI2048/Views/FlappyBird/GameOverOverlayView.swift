//
//  GameOverOverlayView.swift
//  SwiftUI2048
//
//  Game over modal with score display and restart button.
//

import SwiftUI

struct GameOverOverlayView: View {
    let score: Int
    let highScore: Int
    let onRestart: () -> Void

    var body: some View {
        ZStack {
            // Semi-transparent background
            Color.black.opacity(0.75)
                .edgesIgnoringSafeArea(.all)

            VStack(spacing: 24) {
                // Title
                Text("Game Over")
                    .font(Font.system(size: 42).weight(.black))
                    .foregroundColor(.white)
                    .shadow(color: Color.flappyScoreGlow, radius: 10, x: 0, y: 0)

                // Score display
                VStack(spacing: 8) {
                    Text("SCORE")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
                        .tracking(2)

                    Text("\(score)")
                        .font(Font.system(size: 64).weight(.black))
                        .foregroundColor(.white)
                        .shadow(color: Color.flappyScoreGlow, radius: 10, x: 0, y: 0)
                }

                // High score indicator
                if score >= highScore && score > 0 {
                    Text("NEW HIGH SCORE!")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color.birdGradientStart)
                        .shadow(color: Color.birdGradientStart.opacity(0.5), radius: 6)
                } else {
                    HStack(spacing: 8) {
                        Text("BEST")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white.opacity(0.6))
                        Text("\(highScore)")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)
                    }
                }

                // Restart button with Liquid Glass style
                Button(action: onRestart) {
                    Text("PLAY AGAIN")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 16)
                }
                .buttonStyle(.glass)
            }
            .padding(40)
            .glassEffect(.regular.tint(.black.opacity(0.3)))
        }
        .transition(.opacity)
    }
}

#if DEBUG
struct GameOverOverlayView_Previews: PreviewProvider {
    static var previews: some View {
        GameOverOverlayView(score: 42, highScore: 100, onRestart: {})
    }
}
#endif
