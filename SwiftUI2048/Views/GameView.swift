//
//  GameView.swift
//  SwiftUI2048
//
//  Created by Hongyu on 6/5/19.
//  Copyright © 2019 Cyandev. All rights reserved.
//

// TODO: [Compass] Migrate GameView to Compass Design System
// - Replace dark-only LinearGradient background with Color.Compass.surfacePrimary (light/dark adaptive)
// - Replace all hardcoded Color(red:...) values with Color.Compass.* tokens
// - Replace all .font(.system(...)) calls with Font.Compass.* tokens
// - Replace hardcoded spacing/padding values with CGFloat.Compass.* spacing tokens
// - Replace .spring() animations with Animation.Compass.snappy or .standard
// - Add .sensoryFeedback(.impact, trigger:) on swipe gestures and new game button
// - Add .compassShadow(.md) to title and score elements instead of manual .shadow()

import SwiftUI

extension Edge {
    
    static func from(_ from: GameLogic.Direction) -> Self {
        switch from {
        case .down:
            return .top
        case .up:
            return .bottom
        case .left:
            return .trailing
        case .right:
            return .leading
        }
    }
    
}

struct GameView : View {
    
    @State var ignoreGesture = false
    @EnvironmentObject var gameLogic: GameLogic
    
    fileprivate struct LayoutTraits {
        let bannerOffset: CGSize
        let showsBanner: Bool
        let containerAlignment: Alignment
    }
    
    fileprivate func layoutTraits(`for` proxy: GeometryProxy) -> LayoutTraits {
#if os(macOS)
        let landscape = false
#else
        let landscape = proxy.size.width > proxy.size.height
#endif
        
        return LayoutTraits(
            bannerOffset: landscape
                ? .init(width: 32, height: 0)
                : .init(width: 0, height: 32),
            showsBanner: landscape ? proxy.size.width > 720 : proxy.size.height > 550,
            containerAlignment: landscape ? .leading : .top
        )
    }
    
    var gestureEnabled: Bool {
        // Existed for future usage.
#if os(macOS) || targetEnvironment(macCatalyst)
        return false
#else
        return true
#endif
    }
    
    var gesture: some Gesture {
        let threshold: CGFloat = 44
        let drag = DragGesture()
            .onChanged { v in
                guard !self.ignoreGesture else { return }
                
                guard abs(v.translation.width) > threshold ||
                    abs(v.translation.height) > threshold else {
                    return
                }
                
                withTransaction(Transaction(animation: .spring())) { // TODO: [Compass] → Animation.Compass.expressive
                    self.ignoreGesture = true
                    
                    if v.translation.width > threshold {
                        // Move right
                        self.gameLogic.move(.right)
                    } else if v.translation.width < -threshold {
                        // Move left
                        self.gameLogic.move(.left)
                    } else if v.translation.height > threshold {
                        // Move down
                        self.gameLogic.move(.down)
                    } else if v.translation.height < -threshold {
                        // Move up
                        self.gameLogic.move(.up)
                    }
                }
            }
            .onEnded { _ in
                self.ignoreGesture = false
            }
        return drag
    }
    
    var content: some View {
        GeometryReader { proxy in
            ZStack {
                // Background
                // TODO: [Compass] Replace with Color.Compass.surfacePrimary (adaptive light/dark)
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 0.10, green: 0.12, blue: 0.16), // TODO: [Compass] → Color.Compass.surfacePrimary
                        Color(red: 0.15, green: 0.17, blue: 0.22)  // TODO: [Compass] → remove gradient, use solid adaptive surface
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .edgesIgnoringSafeArea(.all)

                VStack(spacing: 0) {
                    // Header (matching Flappy Bird style)
                    headerView
                        .padding(.top, 8)   // TODO: [Compass] → CGFloat.Compass.sm (8)
                        .padding(.bottom, 8) // TODO: [Compass] → CGFloat.Compass.sm (8)

                    Spacer()

                    BlockGridView(matrix: self.gameLogic.blockMatrix,
                                  blockEnterEdge: .from(self.gameLogic.lastGestureDirection))

                    Spacer()

                    // Reset button
                    // TODO: [Compass] Add .sensoryFeedback(.impact(.medium), trigger: gameLogic.score) for haptic on reset
                    Button(action: {
                        withAnimation(.spring()) { // TODO: [Compass] → Animation.Compass.snappy
                            self.gameLogic.newGame()
                        }
                    }) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(Font.system(size: 24).weight(.bold)) // TODO: [Compass] → Font.Compass.cardTitle (22pt Montserrat)
                            .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                            .frame(width: 50, height: 50)
                    }
                    .buttonStyle(.glass)
                    .padding(.bottom, 24) // TODO: [Compass] → CGFloat.Compass.xl (24)
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .center)
            }
        }
    }

    // MARK: - Header View (Score - Title - High Score)

    private var headerView: some View {
        HStack {
            // Current Score
            VStack(alignment: .leading, spacing: 2) { // TODO: [Compass] spacing → CGFloat.Compass.xxs (2)
                Text("SCORE")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow (11pt Montserrat)
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textTertiary
                Text("\(gameLogic.score)")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] → Font.Compass.sectionTitle (28pt Playfair Display)
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.interactivePrimary
                    .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 8, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.md)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("2048")
                .font(Font.system(size: 48).weight(.black)) // TODO: [Compass] → Font.Compass.display (44pt Playfair Display)
                .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 10, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.lg)

            Spacer()

            // Best Score
            VStack(alignment: .trailing, spacing: 2) { // TODO: [Compass] spacing → CGFloat.Compass.xxs (2)
                Text("BEST")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow (11pt Montserrat)
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textTertiary
                Text("\(gameLogic.highScore)")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] → Font.Compass.sectionTitle (28pt Playfair Display)
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 8, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.md)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, 16) // TODO: [Compass] → CGFloat.Compass.base (16)
    }
    
    var body: some View {
        if gestureEnabled {
            content
                .gesture(gesture, including: .all)
        } else {
            content
        }
    }
    
}

#if DEBUG
struct GameView_Previews : PreviewProvider {
    
    static var previews: some View {
        GameView()
            .environmentObject(GameLogic())
    }
    
}
#endif
