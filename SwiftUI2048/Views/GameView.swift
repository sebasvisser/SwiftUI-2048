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

                withTransaction(Transaction(animation: .Compass.expressive)) {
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
            }
        }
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
