//
//  ParallaxBackgroundView.swift
//  SwiftUI2048
//
//  Kawaii parallax scrolling background for depth effect.
//

// TODO: [Compass Design System] Migrate this file to Compass tokens:
// - Replace cloud colors with Mediterranean sky tones (warm white clouds over Aegean blue)
// - Replace mountain colors (purple-ish) with Mediterranean landscape:
//   - mountainFar → distant Aegean blue-grey hills
//   - mountainMid → olive-green Mediterranean hillsides (Color.Compass.olive)
//   - snowCap → sun-bleached white stone peaks or golden-hour highlights (Color.Compass.gold)
// - Replace star colors with warm Mediterranean twilight palette
// - Replace cloudBase/cloudHighlight with warm-toned clouds (sunset pinks, Color.Compass.coral tints)
// - Consider Mediterranean scene: whitewashed village silhouettes, olive groves, Aegean sea horizon
// - Replace hardcoded opacity values with Compass opacity tokens if available
// - Replace shadows with .compassShadow() navy-based variants
// - Replace animations with Animation.Compass.* for parallax scroll smoothness

import SwiftUI

struct ParallaxBackgroundView: View {
    let scrollOffset: CGFloat
    let gameWidth: CGFloat
    let gameHeight: CGFloat

    var body: some View {
        ZStack {
            // Layer 1: Far background - Starfield (slowest, 0.1x speed)
            StarfieldLayer(scrollOffset: scrollOffset * 0.1, gameWidth: gameWidth)

            // Layer 2: Mid-far - Distant clouds (0.2x speed)
            CloudLayer(scrollOffset: scrollOffset * 0.2, gameWidth: gameWidth, yOffset: gameHeight * 0.15, opacity: 0.3, scale: 0.6)

            // Layer 3: Mid - Mountains/hills silhouette (0.4x speed)
            MountainLayer(scrollOffset: scrollOffset * 0.4, gameWidth: gameWidth, gameHeight: gameHeight)

            // Layer 4: Mid-near - Closer clouds (0.6x speed)
            CloudLayer(scrollOffset: scrollOffset * 0.6, gameWidth: gameWidth, yOffset: gameHeight * 0.25, opacity: 0.5, scale: 0.8)
        }
    }
}

// MARK: - Starfield Layer

struct StarfieldLayer: View {
    let scrollOffset: CGFloat
    let gameWidth: CGFloat

    private let stars: [(x: CGFloat, y: CGFloat, size: CGFloat, twinkle: Bool)] = [
        (0.1, 0.1, 2, true), (0.25, 0.15, 3, false), (0.4, 0.08, 2, true),
        (0.55, 0.2, 2.5, false), (0.7, 0.12, 2, true), (0.85, 0.18, 3, false),
        (0.15, 0.3, 2, false), (0.35, 0.25, 2.5, true), (0.5, 0.35, 2, false),
        (0.65, 0.28, 3, true), (0.8, 0.32, 2, false), (0.95, 0.22, 2.5, true),
        (0.08, 0.45, 2, true), (0.22, 0.5, 2, false), (0.45, 0.42, 3, true),
        (0.6, 0.48, 2, false), (0.75, 0.4, 2.5, true), (0.9, 0.52, 2, false)
    ]

    var body: some View {
        GeometryReader { geo in
            let totalWidth = geo.size.width * 2

            ZStack {
                ForEach(0..<stars.count, id: \.self) { i in
                    let star = stars[i]
                    let xPos = (star.x * totalWidth - scrollOffset).truncatingRemainder(dividingBy: totalWidth)
                    let adjustedX = xPos < 0 ? xPos + totalWidth : xPos

                    Circle()
                        .fill(Color.white.opacity(star.twinkle ? 0.8 : 0.5)) // TODO: [Compass] → Color.Compass.gold for warm Mediterranean starlight
                        .frame(width: star.size, height: star.size)
                        .position(x: adjustedX, y: star.y * geo.size.height)
                        .shadow(color: .white.opacity(0.5), radius: star.twinkle ? 3 : 1)
                }
            }
        }
    }
}

// MARK: - Cloud Layer

struct CloudLayer: View {
    let scrollOffset: CGFloat
    let gameWidth: CGFloat
    let yOffset: CGFloat
    let opacity: Double
    let scale: CGFloat

    private let cloudPositions: [(x: CGFloat, width: CGFloat, height: CGFloat)] = [
        (0.0, 80, 30),
        (0.3, 60, 25),
        (0.55, 90, 35),
        (0.8, 70, 28),
        (1.1, 85, 32)
    ]

    var body: some View {
        GeometryReader { geo in
            let totalWidth = geo.size.width * 1.5

            ForEach(0..<cloudPositions.count, id: \.self) { i in
                let cloud = cloudPositions[i]
                let xPos = (cloud.x * totalWidth - scrollOffset).truncatingRemainder(dividingBy: totalWidth)
                let adjustedX = xPos < 0 ? xPos + totalWidth : xPos

                KawaiiCloud(width: cloud.width * scale, height: cloud.height * scale)
                    .position(x: adjustedX, y: yOffset)
                    .opacity(opacity)
            }
        }
    }
}

// MARK: - Kawaii Cloud

struct KawaiiCloud: View {
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack {
            // Fluffy cloud shape using overlapping circles
            HStack(spacing: -width * 0.2) {
                Circle()
                    .fill(Color.cloudBase)
                    .frame(width: width * 0.5, height: height * 0.8)

                Circle()
                    .fill(Color.cloudBase)
                    .frame(width: width * 0.7, height: height)
                    .offset(y: -height * 0.1)

                Circle()
                    .fill(Color.cloudBase)
                    .frame(width: width * 0.5, height: height * 0.8)
            }

            // Highlight
            Ellipse()
                .fill(Color.cloudHighlight) // TODO: [Compass] → warm sunset-tinted cloud highlight
                .frame(width: width * 0.4, height: height * 0.3)
                .offset(x: -width * 0.1, y: -height * 0.2)
        }
    }
}

// MARK: - Mountain Layer

struct MountainLayer: View {
    let scrollOffset: CGFloat
    let gameWidth: CGFloat
    let gameHeight: CGFloat

    private let mountainData: [(x: CGFloat, width: CGFloat, height: CGFloat, color: Color)] = [
        (0.0, 200, 0.35, Color.mountainFar),
        (0.2, 180, 0.28, Color.mountainMid),
        (0.4, 220, 0.4, Color.mountainFar),
        (0.6, 160, 0.25, Color.mountainMid),
        (0.85, 200, 0.32, Color.mountainFar),
        (1.1, 190, 0.3, Color.mountainMid)
    ]

    var body: some View {
        GeometryReader { geo in
            let totalWidth = geo.size.width * 1.5

            ForEach(0..<mountainData.count, id: \.self) { i in
                let mountain = mountainData[i]
                let xPos = (mountain.x * totalWidth - scrollOffset).truncatingRemainder(dividingBy: totalWidth)
                let adjustedX = xPos < 0 ? xPos + totalWidth : xPos
                let mountainHeight = geo.size.height * mountain.height

                KawaiiMountain(width: mountain.width, height: mountainHeight, color: mountain.color)
                    .position(x: adjustedX, y: geo.size.height - mountainHeight / 2)
            }
        }
    }
}

// MARK: - Kawaii Mountain

struct KawaiiMountain: View {
    let width: CGFloat
    let height: CGFloat
    let color: Color

    var body: some View {
        ZStack(alignment: .top) {
            // Mountain shape
            Triangle()
                .fill(
                    LinearGradient(
                        colors: [color, color.opacity(0.7)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: width, height: height)

            // Snow cap (kawaii touch!)
            // TODO: [Compass] Replace snow cap with sun-bleached stone or golden-hour highlight (Color.Compass.gold)
            Triangle()
                .fill(Color.snowCap)
                .frame(width: width * 0.3, height: height * 0.2)
                .offset(y: height * 0.05)
        }
    }
}

// MARK: - Triangle Shape

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Parallax Colors

extension Color {
    // Cloud colors
    // TODO: [Compass] Replace with warm Mediterranean cloud tones (sunset pinks, Color.Compass.coral tints)
    static let cloudBase = Color(red: 0.85, green: 0.88, blue: 0.95)      // TODO: [Compass] → warm white with coral tint
    static let cloudHighlight = Color(red: 0.95, green: 0.97, blue: 1.0)  // TODO: [Compass] → golden-hour cloud highlight

    // Mountain colors (purple-ish for kawaii feel)
    // TODO: [Compass] Replace with Mediterranean landscape — Aegean blue-grey hills, olive-green hillsides
    static let mountainFar = Color(red: 0.35, green: 0.3, blue: 0.5)  // TODO: [Compass] → distant Aegean blue-grey
    static let mountainMid = Color(red: 0.45, green: 0.38, blue: 0.55) // TODO: [Compass] → Color.Compass.olive (Mediterranean hillside)
    static let snowCap = Color(red: 0.95, green: 0.95, blue: 1.0)      // TODO: [Compass] → Color.Compass.gold (sun-bleached stone)
}

#if DEBUG
struct ParallaxBackgroundView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.12, green: 0.14, blue: 0.22), // TODO: [Compass] → Color.Compass.surfacePrimary
                    Color(red: 0.18, green: 0.2, blue: 0.28)  // TODO: [Compass] → Color.Compass.surfaceSecondary
                ]),
                startPoint: .top,
                endPoint: .bottom
            )

            ParallaxBackgroundView(
                scrollOffset: 100,
                gameWidth: 400,
                gameHeight: 600
            )
        }
        .previewLayout(.fixed(width: 400, height: 600))
    }
}
#endif
