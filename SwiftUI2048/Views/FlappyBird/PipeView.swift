//
//  PipeView.swift
//  SwiftUI2048
//
//  Kawaii candy-style pipe obstacles!
//

// TODO: [Compass Design System] Migrate this file to Compass tokens:
// - Replace candy pink pipe colors with Mediterranean palette alternatives:
//   - pipeCandy1/2 → terracotta columns (Color.Compass.terracotta) or Aegean blue pillars
//   - pipeCap colors → sun-bleached stone caps (warm sandstone / Color.Compass.gold)
//   - pipeFace → navy or olive face details
//   - pipeShadow → navy-based shadow (Color.Compass.surfacePrimary)
// - Replace hardcoded corner radii (8) with CGFloat.CompassRadius.sm
// - Replace .shadow() calls with .compassShadow(.md) navy-based
// - Replace hardcoded spacing (16, 14, etc.) with CGFloat.Compass.* tokens
// - Consider Mediterranean column/pillar aesthetic for pipe shape

import SwiftUI

// MARK: - Single Pipe (Candy Style)

struct PipeView: View {
    let height: CGFloat
    let isTop: Bool

    var body: some View {
        ZStack(alignment: isTop ? .bottom : .top) {
            // Main pipe body - candy gradient
            ZStack {
                // Base gradient
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color.pipeCandy1,
                        Color.pipeCandy2,
                        Color.pipeCandy1
                    ]),
                    startPoint: .leading,
                    endPoint: .trailing
                )

                // Shine stripe
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.0),
                        Color.white.opacity(0.3),
                        Color.white.opacity(0.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 12)
                .offset(x: -15)

                // Candy stripes
                CandyStripes(isTop: isTop, height: height)
            }
            .frame(width: Pipe.width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 8)) // TODO: [Compass] → CGFloat.CompassRadius.sm

            // Pipe cap with face!
            PipeCap(isTop: isTop)
        }
        .shadow(color: Color.pipeShadow.opacity(0.4), radius: 8, x: 2, y: 4) // TODO: [Compass] → .compassShadow(.md) navy-based
    }
}

// MARK: - Candy Stripes

struct CandyStripes: View {
    let isTop: Bool
    let height: CGFloat

    var body: some View {
        GeometryReader { geo in
            let stripeHeight: CGFloat = 20
            let stripeCount = Int(height / stripeHeight) + 1

            VStack(spacing: 0) {
                ForEach(0..<stripeCount, id: \.self) { i in
                    if i % 2 == 0 {
                        Color.clear
                            .frame(height: stripeHeight)
                    } else {
                        Color.white.opacity(0.15)
                            .frame(height: stripeHeight)
                    }
                }
            }
        }
    }
}

// MARK: - Pipe Cap (with cute face!)

struct PipeCap: View {
    let isTop: Bool

    var body: some View {
        ZStack {
            // Cap background
            RoundedRectangle(cornerRadius: 8) // TODO: [Compass] → CGFloat.CompassRadius.sm
                .fill(
                    LinearGradient(
                        colors: [Color.pipeCapLight, Color.pipeCap, Color.pipeCapDark],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: Pipe.width + 14, height: 32)

            // Shine
            RoundedRectangle(cornerRadius: 6) // TODO: [Compass] → CGFloat.CompassRadius.sm
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.4), Color.clear],
                        startPoint: .top,
                        endPoint: .center
                    )
                )
                .frame(width: Pipe.width + 10, height: 16)
                .offset(y: -6)

            // Cute face on cap!
            if !isTop {
                PipeCapFace()
                    .offset(y: 2)
            }
        }
    }
}

// MARK: - Pipe Cap Face (kawaii!)

struct PipeCapFace: View {
    var body: some View {
        HStack(spacing: 16) { // TODO: [Compass] spacing → CGFloat.Compass.base
            // Left eye (closed/happy)
            CapEye()

            // Right eye
            CapEye()
        }
        .offset(y: -4)
    }
}

struct CapEye: View {
    var body: some View {
        // Simple curved closed eye (^_^)
        Path { path in
            path.move(to: CGPoint(x: 0, y: 4))
            path.addQuadCurve(
                to: CGPoint(x: 8, y: 4),
                control: CGPoint(x: 4, y: 0)
            )
        }
        .stroke(Color.pipeFace, lineWidth: 2)
        .frame(width: 8, height: 5)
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

            // Sparkle decorations
            PipeSparkles(pipe: pipe, gameHeight: gameHeight)
        }
        .frame(width: Pipe.width + 14, height: gameHeight)
        .position(x: pipe.x + Pipe.width / 2, y: gameHeight / 2)
    }
}

// MARK: - Decorative Sparkles

struct PipeSparkles: View {
    let pipe: Pipe
    let gameHeight: CGFloat

    var body: some View {
        let gapY = pipe.gapCenterY

        ZStack {
            // Small sparkles around the gap
            Sparkle(size: 6)
                .offset(x: -35, y: gapY - gameHeight/2 - 20)

            Sparkle(size: 4)
                .offset(x: 35, y: gapY - gameHeight/2 + 25)

            Sparkle(size: 5)
                .offset(x: -30, y: gapY - gameHeight/2 + 15)
        }
        .opacity(0.6)
    }
}

struct Sparkle: View {
    let size: CGFloat

    var body: some View {
        Image(systemName: "sparkle")
            .font(.system(size: size))
            .foregroundColor(.white)
    }
}

// MARK: - Candy Pipe Colors

extension Color {
    // Candy pink/magenta pipes
    // TODO: [Compass] Replace with Mediterranean column colors — terracotta (Color.Compass.terracotta) or Aegean stone
    static let pipeCandy1 = Color(red: 0.95, green: 0.45, blue: 0.65) // TODO: [Compass] → Color.Compass.terracotta or warm sandstone
    static let pipeCandy2 = Color(red: 0.85, green: 0.35, blue: 0.55) // TODO: [Compass] → darker terracotta shade
    static let pipeShadow = Color(red: 0.6, green: 0.2, blue: 0.4)    // TODO: [Compass] → navy-based shadow

    // Cap colors (slightly different shade)
    // TODO: [Compass] Consider sun-bleached stone cap aesthetic
    static let pipeCap = Color(red: 0.9, green: 0.4, blue: 0.6)       // TODO: [Compass] → Color.Compass.gold or sandstone
    static let pipeCapLight = Color(red: 1.0, green: 0.6, blue: 0.75) // TODO: [Compass] → warm gold highlight
    static let pipeCapDark = Color(red: 0.75, green: 0.3, blue: 0.5)  // TODO: [Compass] → deep terracotta/stone shadow

    // Face color
    static let pipeFace = Color(red: 0.5, green: 0.2, blue: 0.35) // TODO: [Compass] → Color.Compass.olive or navy
}

#if DEBUG
struct PipeView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color(red: 0.1, green: 0.12, blue: 0.16) // TODO: [Compass] → Color.Compass.surfacePrimary
            PipePairView(
                pipe: Pipe(x: 100, gapCenterY: 200),
                gameHeight: 400
            )
        }
        .previewLayout(.fixed(width: 250, height: 400))
    }
}
#endif
