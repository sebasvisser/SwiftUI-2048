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

                // Restart button (matching Wordle/2048 style)
                Button(action: onRestart) {
                    Text("PLAY AGAIN")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color(red: 0.50, green: 0.98, blue: 0.00),
                                    Color(red: 0.00, green: 0.80, blue: 0.00)
                                ]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .cornerRadius(8)
                        .shadow(color: Color(red: 0.00, green: 0.80, blue: 0.00, opacity: 0.5), radius: 8)
                }
            }
            .padding(40)
            .background(
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 0.15, green: 0.17, blue: 0.22),
                        Color(red: 0.10, green: 0.12, blue: 0.16)
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.5), radius: 20)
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
