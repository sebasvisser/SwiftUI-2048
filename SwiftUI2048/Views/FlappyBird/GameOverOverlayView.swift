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
            // Semi-transparent navy overlay
            Color.Compass.surfacePrimary.opacity(0.7)
                .edgesIgnoringSafeArea(.all)

            // Modal card
            VStack(spacing: .Compass.lg) {
                // Title
                Text("Game Over")
                    .font(.Compass.heroTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .compassShadow(.lg)

                // Score display
                VStack(spacing: .Compass.xs) {
                    Text("SCORE")
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textSecondary)
                        .tracking(2)

                    Text("\(score)")
                        .font(.system(size: 56, weight: .bold, design: .serif))
                        .foregroundStyle(Color.Compass.textPrimary)
                        .compassShadow(.lg)
                }

                // High score indicator
                if score >= highScore && score > 0 {
                    Text("NEW HIGH SCORE!")
                        .font(.Compass.captionStrong)
                        .foregroundStyle(Color.Compass.gold)
                        .compassShadow(.md)
                        .onAppear {
                            let generator = UINotificationFeedbackGenerator()
                            generator.notificationOccurred(.success)
                        }
                } else {
                    HStack(spacing: .Compass.sm) {
                        Text("BEST")
                            .font(.Compass.eyebrow)
                            .foregroundStyle(Color.Compass.textSecondary)
                        Text("\(highScore)")
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.textPrimary)
                    }
                }

                // Restart button
                Button(action: {
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                    onRestart()
                }) {
                    HStack(spacing: .Compass.sm) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.Compass.captionStrong)
                        Text("PLAY AGAIN")
                            .font(.Compass.captionStrong)
                    }
                    .foregroundStyle(Color.Compass.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, .Compass.md)
                }
                .buttonStyle(.glass)
            }
            .padding(.horizontal, .Compass.xxl)
            .padding(.vertical, .Compass.xl)
            .frame(width: 280)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.lg)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.Compass.surfaceElevated,
                                Color.Compass.surfacePrimary
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: .CompassRadius.lg)
                    .stroke(Color.Compass.borderSubtle, lineWidth: 1)
            )
            .compassShadow(.xl)
        }
        .transition(.opacity.animation(.Compass.expressive))
        .onAppear {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.error)
        }
    }
}

#if DEBUG
struct GameOverOverlayView_Previews: PreviewProvider {
    static var previews: some View {
        GameOverOverlayView(score: 42, highScore: 100, onRestart: {})
    }
}
#endif
