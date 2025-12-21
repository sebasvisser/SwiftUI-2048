//
//  BirdView.swift
//  SwiftUI2048
//
//  The bird sprite with gradient styling.
//

import SwiftUI

struct BirdView: View {
    let bird: Bird

    var body: some View {
        ZStack {
            // Gradient body (matching 2048 tile style)
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.birdGradientStart,
                    Color.birdGradientEnd
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(width: Bird.size, height: Bird.size)
            .clipShape(Circle())

            // Eye (white background)
            Circle()
                .fill(Color.white)
                .frame(width: 14, height: 14)
                .offset(x: 8, y: -5)

            // Eye (pupil)
            Circle()
                .fill(Color.black)
                .frame(width: 7, height: 7)
                .offset(x: 10, y: -5)

            // Beak
            Triangle()
                .fill(Color(red: 1.0, green: 0.4, blue: 0.0))
                .frame(width: 14, height: 10)
                .offset(x: 20, y: 3)
        }
        .rotationEffect(bird.rotation)
        .shadow(color: Color.birdGradientStart.opacity(0.6), radius: 10, x: 0, y: 0)
        .position(x: Bird.xPosition, y: bird.y)
    }
}

// MARK: - Triangle Shape

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

#if DEBUG
struct BirdView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.black
            BirdView(bird: Bird(y: 200, velocity: 0, rotation: .zero))
        }
        .previewLayout(.fixed(width: 300, height: 400))
    }
}
#endif
