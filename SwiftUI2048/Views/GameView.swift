//
//  GameView.swift
//  SwiftUI2048
//
//  Created by Hongyu on 6/5/19.
//  Copyright © 2019 Cyandev. All rights reserved.
//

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

    var gestureEnabled: Bool {
        // Mac targets are driven by the keyboard instead.
#if os(macOS) || targetEnvironment(macCatalyst)
        return false
#else
        return true
#endif
    }

    var gesture: some Gesture {
        let threshold: CGFloat = 44
        return DragGesture()
            .onChanged { v in
                guard !self.ignoreGesture else { return }

                let w = v.translation.width
                let h = v.translation.height
                guard abs(w) > threshold || abs(h) > threshold else {
                    return
                }

                // Dispatch on the dominant axis so diagonal drags do what the
                // player meant instead of always resolving horizontally.
                let direction: GameLogic.Direction
                if abs(w) > abs(h) {
                    direction = w > 0 ? .right : .left
                } else {
                    direction = h > 0 ? .down : .up
                }

                withTransaction(Transaction(animation: .Compass.expressive)) {
                    self.ignoreGesture = true
                    self.gameLogic.move(direction)
                }
            }
            .onEnded { _ in
                self.ignoreGesture = false
            }
    }

    var content: some View {
        GeometryReader { proxy in
            ZStack {
                // Background
                Color.Compass.surfacePrimary
                    .edgesIgnoringSafeArea(.all)

                VStack(spacing: 0) {
                    // Header (matching Flappy Bird style)
                    headerView
                        .padding(.top, .Compass.sm)
                        .padding(.bottom, .Compass.sm)

                    Spacer()

                    BlockGridView(matrix: self.gameLogic.blockMatrix,
                                  blockEnterEdge: .from(self.gameLogic.lastGestureDirection))

                    Spacer()

                    // Reset button
                    Button(action: {
                        withAnimation(.Compass.snappy) {
                            self.gameLogic.newGame()
                        }
                    }) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.Compass.cardTitle)
                            .foregroundStyle(Color.Compass.textPrimary)
                            .frame(width: 50, height: 50)
                    }
                    .buttonStyle(.glass)
                    .padding(.bottom, .Compass.xl)
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .center)

                if gameLogic.state != .playing {
                    gameStateOverlay
                }
            }
        }
    }

    // MARK: - Game Over / Win Overlay

    private var gameStateOverlay: some View {
        ZStack {
            Color.Compass.surfacePrimary.opacity(0.85)
                .edgesIgnoringSafeArea(.all)

            VStack(spacing: .Compass.lg) {
                Text(gameLogic.state == .won ? "You Win!" : "Game Over")
                    .font(.Compass.heroTitle)
                    .foregroundStyle(Color.Compass.textPrimary)

                VStack(spacing: .Compass.xxs) {
                    Text("SCORE")
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textTertiary)
                    Text("\(gameLogic.score)")
                        .font(.Compass.sectionTitle)
                        .foregroundStyle(Color.Compass.interactivePrimary)
                }

                if gameLogic.score >= gameLogic.highScore && gameLogic.score > 0 {
                    Text("NEW HIGH SCORE!")
                        .font(.Compass.captionStrong)
                        .foregroundStyle(Color.Compass.statusWarning)
                }

                VStack(spacing: .Compass.sm) {
                    if gameLogic.state == .won {
                        Button(action: {
                            withAnimation(.Compass.snappy) {
                                self.gameLogic.keepPlaying()
                            }
                        }) {
                            Text("KEEP GOING")
                                .font(.Compass.captionStrong)
                                .foregroundStyle(Color.Compass.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, .Compass.md)
                        }
                        .buttonStyle(.glass)
                    }

                    Button(action: {
                        withAnimation(.Compass.snappy) {
                            self.gameLogic.newGame()
                        }
                    }) {
                        HStack(spacing: .Compass.sm) {
                            Image(systemName: "arrow.counterclockwise")
                            Text("PLAY AGAIN")
                        }
                        .font(.Compass.captionStrong)
                        .foregroundStyle(Color.Compass.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, .Compass.md)
                    }
                    .buttonStyle(.glass)
                }
            }
            .padding(.horizontal, .Compass.xxl)
            .padding(.vertical, .Compass.xl)
            .frame(width: 280)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.lg)
                    .fill(Color.Compass.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: .CompassRadius.lg)
                    .stroke(Color.Compass.borderSubtle, lineWidth: 1)
            )
            .compassShadow(.lg)
        }
        .transition(.opacity)
    }

    // MARK: - Header View (Score - Title - High Score)

    private var headerView: some View {
        HStack {
            // Current Score
            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text("SCORE")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textTertiary)
                Text("\(gameLogic.score)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.interactivePrimary)
                    .compassShadow(.md)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("2048")
                .font(.Compass.display)
                .foregroundStyle(Color.Compass.textPrimary)
                .compassShadow(.lg)

            Spacer()

            // Best Score
            VStack(alignment: .trailing, spacing: .Compass.xxs) {
                Text("BEST")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textTertiary)
                Text("\(gameLogic.highScore)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .compassShadow(.md)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, .Compass.base)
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
