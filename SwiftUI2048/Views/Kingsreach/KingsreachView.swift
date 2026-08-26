//
//  KingsreachView.swift
//  SwiftUI2048
//
//  Kingsreach — a realm to take, on a phone.
//
//  The screen is three bands: the purse along the top, the map filling the
//  middle, and the selected hero with the day's controls along the bottom. That
//  layout is the reason the map gesture is tap-to-preview then tap-to-confirm —
//  a thumb reaching the bottom band must never commit a march by accident.
//

import SwiftUI

struct KingsreachView: View {

    @State private var game: KRGameLogic?
    @State private var camera = CGPoint(x: 6, y: 30)
    @State private var showingHeroSheet = false
    @State private var chosenFaction = "meridian"
    @State private var chosenEnemy = "gravemoor"

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if let game {
                board(game)
            } else {
                setup
            }
        }
        .background(Color.Compass.surfacePrimary)
        .navigationTitle("Kingsreach")
        .inlineNavigationTitle()
        .onDisappear { game?.pause() }
    }

    // MARK: - Setup

    private var setup: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CGFloat.Compass.lg) {
                Text("Take the realm")
                    .font(.Compass.heroTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                Text("Walk your hero out, take the mines, build the town that "
                     + "pays for the army, and put the other banner down. "
                     + "Every march is a tap to plan and a tap to commit.")
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.textSecondary)

                factionPicker(title: "Your banner", selection: $chosenFaction,
                              exclude: chosenEnemy)
                factionPicker(title: "Your rival", selection: $chosenEnemy,
                              exclude: chosenFaction)

                Button {
                    let logic = KRGameLogic(playerFaction: chosenFaction,
                                            enemyFaction: chosenEnemy)
                    if let hero = logic.humanHeroes.first {
                        camera = CGPoint(x: CGFloat(hero.position.x), y: CGFloat(hero.position.y))
                    }
                    game = logic
                } label: {
                    Text("Begin")
                        .font(.Compass.cardTitle)
                        .foregroundStyle(Color.Compass.textOnGold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, CGFloat.Compass.md)
                        .background(
                            RoundedRectangle(cornerRadius: CGFloat.CompassRadius.md)
                                .fill(Color.Compass.gold)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Begin a new realm")

                if KRGameLogic.highScore > 0 {
                    Label("Best realm: \(KRGameLogic.highScore)", systemImage: "trophy.fill")
                        .font(.Compass.caption)
                        .foregroundStyle(Color.Compass.textTertiary)
                }
            }
            .padding(CGFloat.Compass.base)
        }
    }

    private func factionPicker(title: String,
                               selection: Binding<String>,
                               exclude: String) -> some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            Text(title)
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            ForEach(KRCatalog.shared.factions) { faction in
                let isChosen = selection.wrappedValue == faction.id
                Button {
                    selection.wrappedValue = faction.id
                } label: {
                    HStack(spacing: CGFloat.Compass.md) {
                        // Selection is shown by a glyph as well as a border.
                        Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isChosen ? Color.Compass.textLink
                                                      : Color.Compass.textTertiary)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(faction.name)
                                .font(.Compass.cardSubtitle)
                                .foregroundStyle(Color.Compass.textPrimary)
                            Text(faction.blurb)
                                .font(.Compass.label)
                                .foregroundStyle(Color.Compass.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(CGFloat.Compass.md)
                    .background(
                        RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                            .fill(Color.Compass.surfaceElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                            .strokeBorder(isChosen ? Color.Compass.borderFocus : .clear,
                                          lineWidth: 2)
                    )
                }
                .buttonStyle(.plain)
                .disabled(faction.id == exclude)
                .opacity(faction.id == exclude ? 0.4 : 1)
                .accessibilityLabel("\(faction.name). \(faction.blurb)")
                .accessibilityAddTraits(isChosen ? [.isSelected] : [])
            }
        }
    }

    // MARK: - Board

    private func board(_ game: KRGameLogic) -> some View {
        VStack(spacing: 0) {
            purseBar(game)
            KRMapView(game: game, camera: $camera)
                .frame(maxHeight: .infinity)
            noticeBar(game)
            heroBar(game)
        }
        .hidingTabBar()
        .sheet(isPresented: Binding(
            get: { game.openTownID != nil },
            set: { if !$0 { game.openTownID = nil } }
        )) {
            if let townID = game.openTownID {
                KRTownView(game: game, townID: townID)
            }
        }
        .sheet(isPresented: $showingHeroSheet) {
            if let hero = game.selectedHero {
                KRHeroView(hero: hero, game: game)
            }
        }
        .fullScreenCoverCompat(isPresented: Binding(
            get: { game.pendingBattle != nil },
            set: { _ in }
        )) {
            if let battle = game.pendingBattle {
                KRBattleView(battle: battle,
                             onFinish: { game.finishBattle() },
                             onAutoResolve: { game.autoResolvePendingBattle() })
            }
        }
        .overlay { if game.gameOver { endOverlay(game) } }
    }

    // MARK: - Purse

    private func purseBar(_ game: KRGameLogic) -> some View {
        let purse = game.humanPlayer.purse
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: CGFloat.Compass.md) {
                // Abbreviated so the seven resources are not pushed off the
                // edge; VoiceOver still hears the full date.
                Label("W\(game.state.week) D\(game.state.dayOfWeek)", systemImage: "calendar")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .accessibilityLabel(game.state.dateDescription)

                ForEach(KRResource.allCases) { resource in
                    Label("\(purse[resource])", systemImage: resource.icon)
                        .font(.Compass.caption)
                        .foregroundStyle(Color.Compass.textSecondary)
                        .accessibilityLabel("\(purse[resource]) \(resource.displayName)")
                }
            }
            .padding(.horizontal, CGFloat.Compass.base)
            .padding(.vertical, CGFloat.Compass.sm)
        }
        .background(Color.Compass.surfaceElevated)
    }

    // MARK: - Notices

    @ViewBuilder
    private func noticeBar(_ game: KRGameLogic) -> some View {
        if let notice = game.latestNotice {
            Label(notice.text, systemImage: notice.icon)
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, CGFloat.Compass.base)
                .padding(.vertical, CGFloat.Compass.sm)
                .background(Color.Compass.surfaceSecondary)
                .accessibilityLabel(notice.text)
                .accessibilityAddTraits(.updatesFrequently)
                .id(notice.id)
                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                .animation(reduceMotion ? nil : .Compass.snappy, value: notice.id)
        }
    }

    // MARK: - Hero band

    private func heroBar(_ game: KRGameLogic) -> some View {
        VStack(spacing: CGFloat.Compass.sm) {
            if let hero = game.selectedHero {
                Button {
                    showingHeroSheet = true
                } label: {
                    HStack(spacing: CGFloat.Compass.md) {
                        Image(systemName: hero.icon)
                            .font(.system(size: 22))
                            .foregroundStyle(Color.Compass.textOnAccent)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(Color.Compass.interactivePrimary))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(hero.name) the \(hero.title)")
                                .font(.Compass.cardSubtitle)
                                .foregroundStyle(Color.Compass.textPrimary)
                            Text("Level \(hero.level) · \(hero.movement / 100) tiles left · "
                                 + "\(hero.army.creatureCount) troops")
                                .font(.Compass.label)
                                .foregroundStyle(Color.Compass.textSecondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.up")
                            .foregroundStyle(Color.Compass.textTertiary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(hero.name), level \(hero.level), "
                                    + "\(hero.movement / 100) tiles of movement left")
                .accessibilityHint("Opens the hero sheet")
            } else {
                Text("No hero. Your towns still stand.")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textTertiary)
            }

            HStack(spacing: CGFloat.Compass.sm) {
                action("Next hero", icon: "arrow.triangle.2.circlepath",
                       enabled: game.humanHeroes.count > 1) { game.cycleHero() }
                action("Town", icon: "building.columns.fill",
                       enabled: !game.humanTowns.isEmpty) {
                    game.openTownID = nearestTown(game)?.id
                }
                action("End day", icon: "moon.fill", prominent: true,
                       enabled: !game.isWalking && !game.isEnemyThinking) {
                    game.endTurn()
                }
            }

            if game.isEnemyThinking {
                Label("Your rival is moving…", systemImage: "hourglass")
                    .font(.Compass.label)
                    .foregroundStyle(Color.Compass.textTertiary)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .padding(CGFloat.Compass.base)
        .background(Color.Compass.surfaceElevated)
    }

    /// The town the selected hero is standing in, else simply the first.
    private func nearestTown(_ game: KRGameLogic) -> KRTown? {
        guard let hero = game.selectedHero else { return game.humanTowns.first }
        return game.humanTowns.min {
            hero.position.distance(to: $0.position) < hero.position.distance(to: $1.position)
        }
    }

    private func action(_ title: String,
                        icon: String,
                        prominent: Bool = false,
                        enabled: Bool = true,
                        perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Label(title, systemImage: icon)
                .font(.Compass.captionStrong)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(prominent ? Color.Compass.textOnGold : Color.Compass.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, CGFloat.Compass.sm)
                .background(
                    RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                        .fill(prominent ? Color.Compass.gold
                                        : Color.Compass.interactiveSecondary.opacity(0.25))
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
        .accessibilityLabel(title)
    }

    // MARK: - Ending

    private func endOverlay(_ game: KRGameLogic) -> some View {
        let won = game.state.winner == game.humanPlayer.id
        return ZStack {
            Color.Compass.navyDeep.opacity(0.82).ignoresSafeArea()
            VStack(spacing: CGFloat.Compass.base) {
                Image(systemName: won ? "crown.fill" : "xmark.shield.fill")
                    .font(.system(size: 52))
                    .foregroundStyle(won ? Color.Compass.gold : Color.Compass.coral)
                Text(won ? "The realm is yours" : "Your banner falls")
                    .font(.Compass.heroTitle)
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                if won {
                    Text("\(game.finalScore()) points · day \(game.state.day)")
                        .font(.Compass.body)
                        .foregroundStyle(Color.Compass.skyPale)
                }
                Button {
                    game.pause()
                    self.game = nil
                } label: {
                    Text("Again")
                        .font(.Compass.cardTitle)
                        .foregroundStyle(Color.Compass.textOnGold)
                        .padding(.horizontal, CGFloat.Compass.xxl)
                        .padding(.vertical, CGFloat.Compass.md)
                        .background(Capsule().fill(Color.Compass.gold))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Start another realm")
            }
            .padding(CGFloat.Compass.xxl)
        }
    }
}
