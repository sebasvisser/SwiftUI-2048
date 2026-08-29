//
//  MainTabView.swift
//  SwiftUI2048
//
//  Root navigation: a Games library + Scores, per Compass navigation rules (3-5 tabs max).
//

import SwiftUI

// MARK: - Game Catalog

enum Game: String, CaseIterable, Identifiable {
    // Declaration order IS the order of the library grid — the grid reads
    // `Game.allCases` directly. The owner's favourites lead; everything after
    // them is the order the games were built in. Append new games at the end.
    case saltAndRust
    case minesweeper
    case tessera
    case hashi
    case numberlink
    case sokoban
    case shoal

    case game2048
    case wordle
    case flappyBird
    case ticTacToe
    case dataWars
    case connectFour
    case reversi
    case mastermind
    case mancala
    case morris
    case quoridor
    case ricochet
    case labyrinth
    case snake
    case thalassa
    case sunstone
    case kingsreach

    var id: String { rawValue }

    var title: String {
        switch self {
        case .game2048:    return "2048"
        case .wordle:      return "Wordle"
        case .flappyBird:  return "Flappy"
        case .ticTacToe:   return "TicTacToe"
        case .dataWars:    return "Data Wars"
        case .connectFour: return "Connect 4"
        case .reversi:     return "Reversi"
        case .mastermind:  return "Mastermind"
        case .mancala:     return "Mancala"
        case .morris:      return "Morris"
        case .quoridor:    return "Quoridor"
        case .ricochet:    return "Ricochet"
        case .labyrinth:   return "Labyrinth"
        case .snake:       return "Snake"
        case .minesweeper: return "Minesweeper"
        case .saltAndRust: return "Salt and Rust"
        case .thalassa:    return "Thalassa"
        case .sunstone:    return "Sunstone"
        case .kingsreach:  return "Kingsreach"
        case .tessera:     return "Tessera"
        case .hashi:       return "Hashi"
        case .numberlink:  return "Numberlink"
        case .sokoban:     return "Sokoban"
        case .shoal:       return "Shoal"
        }
    }

    var tagline: String {
        switch self {
        case .game2048:    return "Merge tiles to 2048"
        case .wordle:      return "Guess the word in six"
        case .flappyBird:  return "Glide between columns"
        case .ticTacToe:   return "Three in a row vs AI"
        case .dataWars:    return "Trade data, beat the market"
        case .connectFour: return "Drop discs, connect four"
        case .reversi:     return "Flip the board your way"
        case .mastermind:  return "Crack the secret code"
        case .mancala:     return "Sow seeds, capture pits"
        case .morris:      return "Mills of nine men"
        case .quoridor:    return "Wall off your rival"
        case .ricochet:    return "Robots that slide"
        case .labyrinth:   return "Shift the maze, find relics"
        case .snake:       return "Eat, grow, don't crash"
        case .minesweeper: return "Clear the field, dodge mines"
        case .saltAndRust: return "Find the water, choose who drinks"
        case .thalassa:    return "Tame the beasts of the archipelago"
        case .sunstone:    return "Bend the elements, open the way"
        case .kingsreach:  return "Take the realm, banner by banner"
        case .tessera:     return "The numbers are the picture"
        case .hashi:       return "Join every island"
        case .numberlink:  return "Join every pair"
        case .sokoban:     return "Push, never pull"
        case .shoal:       return "Ring the shoal, take it all"
        }
    }

    var icon: String {
        switch self {
        case .game2048:    return "square.grid.2x2.fill"
        case .wordle:      return "character.textbox"
        case .flappyBird:  return "bird.fill"
        case .ticTacToe:   return "grid"
        case .dataWars:    return "network"
        case .connectFour: return "circle.grid.3x3.fill"
        case .reversi:     return "circle.lefthalf.filled"
        case .mastermind:  return "lock.fill"
        case .mancala:     return "circle.grid.2x1.fill"
        case .morris:      return "square.on.square"
        case .quoridor:    return "rectangle.split.3x3"
        case .ricochet:    return "arrow.up.left.and.down.right.and.arrow.up.right.and.down.left"
        case .labyrinth:   return "square.grid.3x3.topleft.filled"
        case .snake:       return "point.topleft.down.curvedto.point.bottomright.up.fill"
        case .minesweeper: return "flag.fill"
        case .saltAndRust: return "drop.triangle"
        case .thalassa:    return "tortoise.fill"
        case .sunstone:    return "sun.max.fill"
        case .kingsreach:  return "crown.fill"
        case .tessera:     return "square.grid.3x3.fill"
        case .hashi:       return "point.3.connected.trianglepath.dotted"
        case .numberlink:  return "point.topleft.down.to.point.bottomright.curvepath.fill"
        case .sokoban:     return "shippingbox.fill"
        case .shoal:       return "fish.fill"
        }
    }

    var accent: Color {
        switch self {
        case .game2048:    return Color.Compass.gold
        case .wordle:      return Color.Compass.olive
        case .flappyBird:  return Color.Compass.interactivePrimary
        case .ticTacToe:   return Color.Compass.terracotta
        case .dataWars:    return Color.Compass.interactivePrimary
        case .connectFour: return Color.Compass.interactiveSecondary
        case .reversi:     return Color.Compass.olive
        case .mastermind:  return Color.Compass.coral
        case .mancala:     return Color.Compass.terracotta
        case .morris:      return Color.Compass.gold
        case .quoridor:    return Color.Compass.terracotta
        case .ricochet:    return Color.Compass.coral
        case .labyrinth:   return Color.Compass.interactivePrimary
        case .snake:       return Color.Compass.olive
        case .minesweeper: return Color.Compass.coral
        case .saltAndRust: return Color.Compass.aegean
        case .thalassa:    return Color.Compass.aegeanLight
        case .sunstone:    return Color.Compass.gold
        case .kingsreach:  return Color.Compass.plum
        case .tessera:     return Color.Compass.navyMid
        case .hashi:       return Color.Compass.aegean
        case .numberlink:  return Color.Compass.coral
        case .sokoban:     return Color.Compass.terracotta
        case .shoal:       return Color.Compass.aegeanLight
        }
    }

    @ViewBuilder
    var destination: some View {
        switch self {
        case .game2048:    GameView()
        case .wordle:      WordleView()
        case .flappyBird:  FlappyBirdView()
        case .ticTacToe:   TicTacToeView()
        case .dataWars:    DataWarsView()
        case .connectFour: ConnectFourView()
        case .reversi:     ReversiView()
        case .mastermind:  MastermindView()
        case .mancala:     MancalaView()
        case .morris:      NineMensMorrisView()
        case .quoridor:    QuoridorView()
        case .ricochet:    RicochetRobotsView()
        case .labyrinth:   LabyrinthView()
        case .snake:       SnakeView()
        case .minesweeper: MinesweeperView()
        case .saltAndRust: SaltAndRustView()
        case .thalassa:    ThalassaView()
        case .sunstone:    SunstoneView()
        case .kingsreach:  KingsreachView()
        case .tessera:     TesseraView()
        case .hashi:       HashiView()
        case .numberlink:  NumberlinkView()
        case .sokoban:     SokobanView()
        case .shoal:       ShoalView()
        }
    }
}

// MARK: - Root Tab View

struct MainTabView: View {
    @EnvironmentObject var gameLogic: GameLogic

    var body: some View {
        TabView {
            GameLibraryView()
                .tabItem {
                    Image(systemName: "gamecontroller.fill")
                    Text("Games")
                }

            NavigationStack {
                ScoreboardView()
            }
            .tabItem {
                Image(systemName: "trophy.fill")
                Text("Scores")
            }
        }
        .minimizingTabBarOnScroll()
        .tint(Color.Compass.interactivePrimary)
    }
}

// MARK: - Game Library

struct GameLibraryView: View {
    private let columns = [
        GridItem(.adaptive(minimum: 150), spacing: .Compass.md)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.Compass.surfacePrimary
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: .Compass.xxl) {
                        CompassSectionHeader(
                            eyebrow: "Arcade",
                            title: "Game Library",
                            description: "Twenty-four games, one scoreboard. Pick your next match."
                        )
                        .accessibilityAddTraits(.isHeader)

                        LazyVGrid(columns: columns, spacing: .Compass.md) {
                            ForEach(Array(Game.allCases.enumerated()), id: \.element) { index, game in
                                NavigationLink(value: game) {
                                    GameLibraryCard(game: game)
                                }
                                .buttonStyle(GameCardPressStyle())
                                .accessibilityLabel("Play \(game.title)")
                                .accessibilityHint(game.tagline)
                                .compassReveal(index: index)
                            }
                        }
                    }
                    .padding(.horizontal, .Compass.xl)
                    .padding(.top, .Compass.base)
                    .padding(.bottom, .Compass.xxl)
                }
            }
            .navigationDestination(for: Game.self) { game in
                game.destination
                    .navigationTitle(game.title)
                    .inlineNavigationTitle()
                    .hidingTabBar()
            }
            .hidingNavigationBar()
        }
    }
}

// MARK: - Game Card

struct GameLibraryCard: View {
    let game: Game

    var body: some View {
        VStack(alignment: .leading, spacing: .Compass.md) {
            CompassIconContainer(icon: game.icon, tintColor: game.accent, size: 44)

            VStack(alignment: .leading, spacing: .Compass.xs) {
                Text(game.title)
                    .font(.Compass.cardSubtitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                Text(game.tagline)
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
        .padding(.Compass.base)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.lg)
                .fill(Color.Compass.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: .CompassRadius.lg)
                .stroke(Color.Compass.borderSubtle, lineWidth: 1)
        )
        .compassShadow(.sm)
    }
}

// MARK: - Card Press Feedback

struct GameCardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.Compass.micro, value: configuration.isPressed)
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
