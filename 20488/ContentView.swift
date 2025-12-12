//
//  ContentView.swift
//  20488
//
//  Created by Sebas Visser on 10/25/25.
//

import SwiftUI

struct ContentView: View {
    @State private var score: Int = 0

    var body: some View {
        VStack(spacing: 0) {
            // Title at top
            Text("20488")
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding(.top)
                .padding(.bottom, 8)

            // Main content area (gameboard)
            Spacer()

            VStack {
                Image(systemName: "globe")
                    .imageScale(.large)
                    .foregroundStyle(.tint)
                Text("Hello, world!")
            }
            .padding()

            Spacer()

            // Current score
            Text("\(score)")
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding(.bottom, 8)

            // Instructions at bottom
            Text("Tap to play")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.bottom)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ContentView()
}
