//
//  MainTabView.swift
//  SwiftUI2048
//
//  Created by Claude Code on 2024.
//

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
