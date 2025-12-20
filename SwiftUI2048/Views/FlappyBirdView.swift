//
//  FlappyBirdView.swift
//  SwiftUI2048
//
//  Created by Claude Code on 2024.
//

import SwiftUI

struct FlappyBirdView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.10, green: 0.12, blue: 0.16),
                    Color(red: 0.15, green: 0.17, blue: 0.22)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .edgesIgnoringSafeArea(.all)

            VStack(spacing: 24) {
                Text("Flappy Bird")
                    .font(Font.system(size: 48).weight(.black))
                    .foregroundColor(.white)
                    .shadow(color: Color(red: 0.96, green: 0.65, blue: 0.14, opacity: 0.5), radius: 10, x: 0, y: 0)

                Text("Coming Soon")
                    .font(.title)
                    .foregroundColor(.white.opacity(0.6))
            }
        }
    }
}

#if DEBUG
struct FlappyBirdView_Previews: PreviewProvider {
    static var previews: some View {
        FlappyBirdView()
    }
}
#endif
