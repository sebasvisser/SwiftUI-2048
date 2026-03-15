//
//  PipeView.swift
//  SwiftUI2048
//
//  Mediterranean terracotta column pipe obstacles.
//

import SwiftUI

// MARK: - Single Pipe (Terracotta Column Style)

struct PipeView: View {
    let height: CGFloat
    let isTop: Bool

    var body: some View {
        ZStack(alignment: isTop ? .bottom : .top) {
            // Main pipe body — terracotta column gradient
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

                // Column stripes
                CandyStripes(isTop: isTop, height: height)
            }
            .frame(width: Pipe.width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: .CompassRadius.sm))

            // Pipe cap with face!
            PipeCap(isTop: isTop)
        }
        .compassShadow(.md)
    }
}

// MARK: - Column Stripes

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
            // Cap background — sun-bleached stone / gold cap
            RoundedRectangle(cornerRadius: .CompassRadius.sm)
                .fill(
                    LinearGradient(
                        colors: [Color.pipeCapLight, Color.pipeCap, Color.pipeCapDark],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: Pipe.width + 14, height: 32)

            // Shine
            RoundedRectangle(cornerRadius: .CompassRadius.sm)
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

// MARK: - Pipe Cap Face

struct PipeCapFace: View {
    var body: some View {
        HStack(spacing: .Compass.base) {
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
            .foregroundStyle(Color.Compass.gold)
    }
}

// MARK: - Terracotta Column Colors (Compass Design System)

extension Color {
    // Terracotta column pipes
    static let pipeCandy1 = Color.Compass.terracotta
    static let pipeCandy2 = Color(hex: "#A04820") // darker terracotta shade
    static let pipeShadow = Color(hex: "#0D2D42") // navy-based shadow

    // Cap colors — warm gold / sandstone
    static let pipeCap = Color.Compass.gold
    static let pipeCapLight = Color(hex: "#FAD87A") // warm gold highlight
    static let pipeCapDark = Color(hex: "#C45B28") // deep terracotta shadow

    // Face color — olive
    static let pipeFace = Color.Compass.olive
}

#if DEBUG
struct PipeView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.Compass.surfacePrimary
            PipePairView(
                pipe: Pipe(x: 100, gapCenterY: 200),
                gameHeight: 400
            )
        }
        .previewLayout(.fixed(width: 250, height: 400))
    }
}
#endif
