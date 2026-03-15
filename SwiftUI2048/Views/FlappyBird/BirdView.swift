//
//  BirdView.swift
//  SwiftUI2048
//
//  A cute chibi character sprite with Mediterranean palette.
//

import SwiftUI

struct BirdView: View {
    let bird: Bird

    var body: some View {
        ZStack {
            // Main body - soft round shape
            ChibiBody()

            // Cute face features
            ChibiFace()

            // Tiny wings
            ChibiWings(velocity: bird.velocity)
        }
        .frame(width: Bird.size, height: Bird.size)
        .rotationEffect(bird.rotation * 0.5) // Reduced rotation for cuter feel
        .compassShadow(.lg)
        .position(x: Bird.xPosition, y: bird.y)
    }
}

// MARK: - Chibi Body

struct ChibiBody: View {
    var body: some View {
        ZStack {
            // Soft gradient body — Aegean blue tones
            Ellipse()
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [
                            Color.chibiHighlight,
                            Color.chibiMain,
                            Color.chibiShadow
                        ]),
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: 50
                    )
                )
                .frame(width: 38, height: 36)

            // Shine highlight on top
            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.5), Color.clear],
                        startPoint: .top,
                        endPoint: .center
                    )
                )
                .frame(width: 28, height: 16)
                .offset(y: -8)
        }
    }
}

// MARK: - Chibi Face

struct ChibiFace: View {
    var body: some View {
        ZStack {
            // Left eye
            ChibiEye()
                .offset(x: -7, y: -2)

            // Right eye
            ChibiEye()
                .offset(x: 7, y: -2)

            // Rosy blush cheeks — terracotta blush
            Circle()
                .fill(Color.chibiBlush.opacity(0.6))
                .frame(width: 8, height: 8)
                .offset(x: -12, y: 4)

            Circle()
                .fill(Color.chibiBlush.opacity(0.6))
                .frame(width: 8, height: 8)
                .offset(x: 12, y: 4)

            // Cute small mouth
            ChibiMouth()
                .offset(y: 8)
        }
    }
}

// MARK: - Chibi Eye (with sparkles!)

struct ChibiEye: View {
    var body: some View {
        ZStack {
            // Eye white
            Ellipse()
                .fill(Color.white)
                .frame(width: 12, height: 14)

            // Eye color (big pupil) — deep navy tones
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [Color.chibiEyeLight, Color.chibiEyeDark],
                        center: .center,
                        startRadius: 0,
                        endRadius: 8
                    )
                )
                .frame(width: 10, height: 12)
                .offset(y: 1)

            // Main sparkle (top-left)
            Circle()
                .fill(Color.white)
                .frame(width: 4, height: 4)
                .offset(x: -2, y: -3)

            // Secondary sparkle (smaller)
            Circle()
                .fill(Color.white.opacity(0.8))
                .frame(width: 2, height: 2)
                .offset(x: 2, y: 2)
        }
    }
}

// MARK: - Chibi Mouth

struct ChibiMouth: View {
    var body: some View {
        // Cute "w" shaped cat mouth
        Path { path in
            path.move(to: CGPoint(x: 0, y: 0))
            path.addQuadCurve(
                to: CGPoint(x: 4, y: 3),
                control: CGPoint(x: 2, y: -1)
            )
            path.addQuadCurve(
                to: CGPoint(x: 8, y: 0),
                control: CGPoint(x: 6, y: -1)
            )
        }
        .stroke(Color.chibiMouth, lineWidth: 1.5)
        .frame(width: 8, height: 4)
        .offset(x: -4)
    }
}

// MARK: - Chibi Wings

struct ChibiWings: View {
    let velocity: CGFloat

    private var flapAngle: Double {
        // Wing flap based on velocity
        velocity < 0 ? -20 : 10
    }

    var body: some View {
        ZStack {
            // Left wing
            ChibiWing()
                .rotationEffect(.degrees(flapAngle), anchor: .trailing)
                .offset(x: -18, y: 2)

            // Right wing
            ChibiWing()
                .scaleEffect(x: -1, y: 1)
                .rotationEffect(.degrees(-flapAngle), anchor: .leading)
                .offset(x: 18, y: 2)
        }
        .animation(.Compass.snappy, value: velocity < 0)
    }
}

struct ChibiWing: View {
    var body: some View {
        Ellipse()
            .fill(
                LinearGradient(
                    colors: [Color.chibiWingLight, Color.chibiWing],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: 10, height: 8)
    }
}

// MARK: - Chibi Color Palette (Mediterranean / Aegean)

extension Color {
    // Main body colors — Aegean blue tones
    static let chibiMain = Color.Compass.interactivePrimary
    static let chibiHighlight = Color(hex: "#6AD8F0") // lighter Aegean tint
    static let chibiShadow = Color(hex: "#0D2D42") // deep navy shadow
    static let chibiGlow = Color.Compass.gold

    // Face features — terracotta blush
    static let chibiBlush = Color.Compass.terracotta
    static let chibiMouth = Color.Compass.textSecondary

    // Eye colors — deep navy
    static let chibiEyeDark = Color(hex: "#0D2D42") // navy900
    static let chibiEyeLight = Color(hex: "#2D6A8F") // navy500 / Aegean tint

    // Wing colors — olive accents
    static let chibiWing = Color.Compass.olive
    static let chibiWingLight = Color(hex: "#92B85A") // olive300 lighter
}

#if DEBUG
struct BirdView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.Compass.surfacePrimary
            VStack(spacing: 40) {
                BirdView(bird: Bird(y: 100, velocity: -5, rotation: .degrees(-15)))
                BirdView(bird: Bird(y: 100, velocity: 0, rotation: .zero))
                BirdView(bird: Bird(y: 100, velocity: 5, rotation: .degrees(15)))
            }
        }
        .previewLayout(.fixed(width: 200, height: 400))
    }
}
#endif
