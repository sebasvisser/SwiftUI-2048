//
//  MainTabView.swift
//  SwiftUI2048
//
//  Created by Claude Code on 2024.
//

// TODO: [Compass Design System] Tab navigation overhaul:
//   - Replace .tint(.white) → .tint(Color.Compass.interactivePrimary) (Aegean blue)
//   - Consider using .thinMaterial for tab bar background
//   - Tab bar icons: use outline variant SF Symbols (line-style, 1.5-2pt stroke)
//   - Consider grouping 14 tabs into a custom navigation (bottom tab + sidebar)
//     since iOS shows "More" with 6+ tabs — this is a poor UX for 14 games
//   - Alternative: Use a grid-based home screen (CompassSectionHeader per category)
//     with cards that navigate to each game, replacing the tab paradigm entirely
//   - If keeping tabs: use Compass icon containers for selected state

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var gameLogic: GameLogic

    var body: some View {
        TabView {
            ScoreboardView()
                .tabItem {
                    Image(systemName: "trophy.fill")
                    Text("Scores")
                }

            GameView()
                .tabItem {
                    Image(systemName: "square.grid.2x2.fill")
                    Text("2048")
                }

            WordleView()
                .tabItem {
                    Image(systemName: "character.textbox")
                    Text("Wordle")
                }

            FlappyBirdView()
                .tabItem {
                    Image(systemName: "bird.fill")
                    Text("Flappy")
                }

            TicTacToeView()
                .tabItem {
                    Image(systemName: "grid")
                    Text("TicTacToe")
                }

            DataWarsView()
                .tabItem {
                    Image(systemName: "network")
                    Text("DataWars")
                }

            ConnectFourView()
                .tabItem {
                    Image(systemName: "circle.grid.3x3.fill")
                    Text("Connect4")
                }

            ReversiView()
                .tabItem {
                    Image(systemName: "circle.lefthalf.filled")
                    Text("Reversi")
                }

            MastermindView()
                .tabItem {
                    Image(systemName: "lock.fill")
                    Text("Mastermind")
                }

            MancalaView()
                .tabItem {
                    Image(systemName: "circle.grid.2x1.fill")
                    Text("Mancala")
                }

            NineMensMorrisView()
                .tabItem {
                    Image(systemName: "square.on.square")
                    Text("Morris")
                }

            QuoridorView()
                .tabItem {
                    Image(systemName: "rectangle.split.3x3")
                    Text("Quoridor")
                }

            RicochetRobotsView()
                .tabItem {
                    Image(systemName: "arrow.up.left.and.down.right.and.arrow.up.right.and.down.left")
                    Text("Ricochet")
                }

            LabyrinthView()
                .tabItem {
                    Image(systemName: "square.grid.3x3.topleft.filled")
                    Text("Labyrinth")
                }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tint(.white)
    }
}

#if DEBUG
struct MainTabView_Previews: PreviewProvider {
    static var previews: some View {
        MainTabView()
            .environmentObject(GameLogic())
    }
}
#endif
