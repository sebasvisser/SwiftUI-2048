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
            Color.black.opacity(0.6)
                .edgesIgnoringSafeArea(.all)

            // Modal card with rounded corners (matching 2048/Wordle style)
            VStack(spacing: 20) {
                // Title
                Text("Game Over")
                    .font(Font.system(size: 36).weight(.black))
                    .foregroundColor(.white)
                    .shadow(color: Color.flappyScoreGlow, radius: 8, x: 0, y: 0)

                // Score display
                VStack(spacing: 6) {
                    Text("SCORE")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
                        .tracking(2)

                    Text("\(score)")
                        .font(Font.system(size: 56).weight(.black))
                        .foregroundColor(.white)
                        .shadow(color: Color.flappyScoreGlow, radius: 8, x: 0, y: 0)
                }

                // High score indicator
                if score >= highScore && score > 0 {
                    Text("NEW HIGH SCORE!")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Color.chibiHighlight)
                        .shadow(color: Color.chibiGlow.opacity(0.5), radius: 6)
                } else {
                    HStack(spacing: 8) {
                        Text("BEST")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white.opacity(0.6))
                        Text("\(highScore)")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                    }
                }

                // Restart button with Liquid Glass style
                Button(action: onRestart) {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 16, weight: .bold))
                        Text("PLAY AGAIN")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.glass)
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 28)
            .frame(width: 280)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color(red: 0.15, green: 0.17, blue: 0.22),
                                Color(red: 0.12, green: 0.14, blue: 0.18)
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.4), radius: 20, x: 0, y: 10)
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
