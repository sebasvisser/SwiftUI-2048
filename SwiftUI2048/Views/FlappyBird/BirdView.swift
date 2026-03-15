//
//  BirdView.swift
//  SwiftUI2048
//
//  A super cute chibi character sprite!
//

// TODO: [Compass Design System] Migrate this file to Compass tokens:
// - Replace all chibi color constants with Color.Compass.* Mediterranean palette alternatives:
//   - chibiMain (mint/teal) → Aegean blue (Color.Compass.interactivePrimary) or warm gold (Color.Compass.gold)
//   - chibiHighlight → lighter Aegean tint or sun-kissed gold highlight
//   - chibiShadow → deeper navy/Aegean shadow
//   - chibiGlow → warm Mediterranean glow (Color.Compass.gold with opacity)
//   - chibiBlush → terracotta blush (Color.Compass.terracotta)
//   - chibiEyeDark/Light → deep navy eyes (Color.Compass.surfacePrimary tones)
//   - chibiWing/WingLight → olive or coral wing accents (Color.Compass.olive / Color.Compass.coral)
// - Replace hardcoded sizes with CGFloat.Compass.* spacing tokens where applicable
// - Replace .shadow() calls with .compassShadow(.md) navy-based shadows
// - Add Animation.Compass.snappy for wing flap transitions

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
        .shadow(color: Color.chibiGlow.opacity(0.6), radius: 12, x: 0, y: 4) // TODO: [Compass] → .compassShadow(.lg) navy-based
        .position(x: Bird.xPosition, y: bird.y)
    }
}

// MARK: - Chibi Body

struct ChibiBody: View {
    var body: some View {
        ZStack {
            // Soft gradient body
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

            // Rosy blush cheeks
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

            // Eye color (big pupil)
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

// MARK: - Chibi Color Palette

extension Color {
    // Main body colors - Soft mint/teal
    // TODO: [Compass] Replace with Mediterranean palette — consider warm gold (Color.Compass.gold) or Aegean blue (Color.Compass.interactivePrimary)
    static let chibiMain = Color(red: 0.6, green: 0.9, blue: 0.85)       // TODO: [Compass] → Aegean blue or warm gold base
    static let chibiHighlight = Color(red: 0.75, green: 0.98, blue: 0.95) // TODO: [Compass] → lighter Aegean/sun-kissed highlight
    static let chibiShadow = Color(red: 0.4, green: 0.75, blue: 0.7)     // TODO: [Compass] → deep navy shadow tone
    static let chibiGlow = Color(red: 0.5, green: 0.9, blue: 0.85)       // TODO: [Compass] → Color.Compass.gold glow

    // Face features
    static let chibiBlush = Color(red: 1.0, green: 0.6, blue: 0.65)  // TODO: [Compass] → Color.Compass.terracotta blush
    static let chibiMouth = Color(red: 0.4, green: 0.35, blue: 0.35) // TODO: [Compass] → Color.Compass.textPrimary muted

    // Eye colors - Deep purple/blue
    static let chibiEyeDark = Color(red: 0.2, green: 0.15, blue: 0.4)  // TODO: [Compass] → deep navy (Color.Compass.surfacePrimary)
    static let chibiEyeLight = Color(red: 0.4, green: 0.3, blue: 0.6)  // TODO: [Compass] → Aegean blue tint

    // Wing colors
    static let chibiWing = Color(red: 0.5, green: 0.8, blue: 0.75)       // TODO: [Compass] → Color.Compass.olive or Color.Compass.coral
    static let chibiWingLight = Color(red: 0.65, green: 0.92, blue: 0.88) // TODO: [Compass] → lighter olive/coral accent
}

#if DEBUG
struct BirdView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color(red: 0.1, green: 0.12, blue: 0.16) // TODO: [Compass] → Color.Compass.surfacePrimary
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
