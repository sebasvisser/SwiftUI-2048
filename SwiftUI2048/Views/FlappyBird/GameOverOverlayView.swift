//
//  GameOverOverlayView.swift
//  SwiftUI2048
//
//  Game over modal with score display and restart button.
//

// TODO: [Compass Design System] Migrate this file to Compass tokens:
// - Replace hardcoded colors with Color.Compass.* (surfacePrimary, textPrimary, textSecondary)
// - Replace system fonts with Font.Compass.* (Playfair Display for "Game Over", Montserrat for labels, Lato for body)
// - Replace hardcoded spacing (20, 6, 8, 32, 28, 14) with CGFloat.Compass.* tokens
// - Replace hardcoded corner radii (16) with CGFloat.CompassRadius.lg
// - Replace shadows with .compassShadow(.xl) navy-based
// - Replace .opacity(0.6) overlay with Color.Compass.surfacePrimary overlay
// - Replace border stroke with Color.Compass border token
// - Replace animations/transitions with Animation.Compass.expressive
// - Add haptic feedback on game over (UINotificationFeedbackGenerator .error)
// - Add haptic feedback on new high score (UINotificationFeedbackGenerator .success)

import SwiftUI

struct GameOverOverlayView: View {
    let score: Int
    let highScore: Int
    let onRestart: () -> Void

    var body: some View {
        ZStack {
            // Semi-transparent background
            Color.black.opacity(0.6) // TODO: [Compass] → Color.Compass.surfacePrimary.opacity(0.7) navy-based overlay
                .edgesIgnoringSafeArea(.all)

            // Modal card with rounded corners (matching 2048/Wordle style)
            VStack(spacing: 20) { // TODO: [Compass] spacing → CGFloat.Compass.lg
                // Title
                Text("Game Over")
                    .font(Font.system(size: 36).weight(.black))  // TODO: [Compass] → Font.Compass.displayMedium (Playfair Display)
                    .foregroundColor(.white)                       // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color.flappyScoreGlow, radius: 8, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.lg)

                // Score display
                VStack(spacing: 6) { // TODO: [Compass] spacing → CGFloat.Compass.xs+xxs
                    Text("SCORE")
                        .font(.system(size: 12, weight: .bold))          // TODO: [Compass] → Font.Compass.labelSmall (Montserrat)
                        .foregroundColor(.white.opacity(0.6))            // TODO: [Compass] → Color.Compass.textSecondary
                        .tracking(2)

                    Text("\(score)")
                        .font(Font.system(size: 56).weight(.black))      // TODO: [Compass] → Font.Compass.displayLarge (Playfair Display)
                        .foregroundColor(.white)                          // TODO: [Compass] → Color.Compass.textPrimary
                        .shadow(color: Color.flappyScoreGlow, radius: 8, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.lg)
                }

                // High score indicator
                if score >= highScore && score > 0 {
                    // TODO: [Compass] Add haptic feedback here (UINotificationFeedbackGenerator .success)
                    Text("NEW HIGH SCORE!")
                        .font(.system(size: 14, weight: .bold))      // TODO: [Compass] → Font.Compass.labelMedium (Montserrat)
                        .foregroundColor(Color.chibiHighlight)        // TODO: [Compass] → Color.Compass.gold
                        .shadow(color: Color.chibiGlow.opacity(0.5), radius: 6) // TODO: [Compass] → .compassShadow(.md)
                } else {
                    HStack(spacing: 8) { // TODO: [Compass] spacing → CGFloat.Compass.sm
                        Text("BEST")
                            .font(.system(size: 12, weight: .bold))  // TODO: [Compass] → Font.Compass.labelSmall (Montserrat)
                            .foregroundColor(.white.opacity(0.6))    // TODO: [Compass] → Color.Compass.textSecondary
                        Text("\(highScore)")
                            .font(.system(size: 18, weight: .bold))  // TODO: [Compass] → Font.Compass.bodyLarge (Lato)
                            .foregroundColor(.white)                  // TODO: [Compass] → Color.Compass.textPrimary
                    }
                }

                // Restart button with Liquid Glass style
                // TODO: [Compass] Add haptic feedback on restart tap (UIImpactFeedbackGenerator .medium)
                Button(action: onRestart) {
                    HStack(spacing: 8) { // TODO: [Compass] spacing → CGFloat.Compass.sm
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 16, weight: .bold))  // TODO: [Compass] → Font.Compass.labelMedium (Montserrat)
                        Text("PLAY AGAIN")
                            .font(.system(size: 16, weight: .bold))  // TODO: [Compass] → Font.Compass.labelMedium (Montserrat)
                    }
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14) // TODO: [Compass] → CGFloat.Compass.md+xxs
                }
                .buttonStyle(.glass) // TODO: [Compass] → .buttonStyle(.compass) or Compass glass variant
            }
            .padding(.horizontal, 32) // TODO: [Compass] → CGFloat.Compass.xl+sm
            .padding(.vertical, 28)   // TODO: [Compass] → CGFloat.Compass.xl+xs
            .frame(width: 280)
            .background(
                RoundedRectangle(cornerRadius: 16) // TODO: [Compass] → CGFloat.CompassRadius.lg
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color(red: 0.15, green: 0.17, blue: 0.22), // TODO: [Compass] → Color.Compass.surfacePrimary
                                Color(red: 0.12, green: 0.14, blue: 0.18)  // TODO: [Compass] → Color.Compass.surfaceSecondary
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16) // TODO: [Compass] → CGFloat.CompassRadius.lg
                    .stroke(Color.white.opacity(0.1), lineWidth: 1) // TODO: [Compass] → Color.Compass border token
            )
            .shadow(color: Color.black.opacity(0.4), radius: 20, x: 0, y: 10) // TODO: [Compass] → .compassShadow(.xl) navy-based
        }
        .transition(.opacity) // TODO: [Compass] → .transition with Animation.Compass.expressive
    }
}

#if DEBUG
struct GameOverOverlayView_Previews: PreviewProvider {
    static var previews: some View {
        GameOverOverlayView(score: 42, highScore: 100, onRestart: {})
    }
}
#endif
