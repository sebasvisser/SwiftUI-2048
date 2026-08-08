//
//  GSBattleView.swift
//  SwiftUI2048
//
//  Sunstone — party combat.
//
//  A move's matchup against the selected enemy is shown before it is used. The
//  weaknesses are the same four abilities the player has been solving puzzles
//  with, so making them visible is what joins the two halves of the game rather
//  than leaving the connection to be guessed at.
//

import SwiftUI

struct GSBattleView: View {

    let game: GSGameLogic
    let battle: GSBattle

    @State private var selectedEnemy: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: .Compass.md) {
            enemyRow
            allyRow
            logView

            if battle.outcome == .ongoing {
                moveGrid
            } else {
                resolution
            }
        }
        .padding(.Compass.base)
        // The fight is lit by the place it happens in: the same sky gradient the
        // world outside is drawn against, so stepping into a battle is a change
        // of framing rather than a change of world.
        .background {
            LinearGradient(colors: [game.scenePalette.skyTop, game.scenePalette.skyBottom],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        }
        .onAppear { selectedEnemy = battle.livingEnemies.first?.id }
        .onChange(of: battle.livingEnemies.map(\.id)) { _, living in
            if selectedEnemy == nil || !living.contains(selectedEnemy!) {
                selectedEnemy = living.first
            }
        }
    }

    // MARK: - Enemies

    private var enemyRow: some View {
        VStack(alignment: .leading, spacing: .Compass.sm) {
            Text(battle.encounter.title).compassEyebrow()

            HStack(spacing: .Compass.sm) {
                ForEach(battle.enemies) { enemy in
                    Button {
                        guard !enemy.isDown else { return }
                        selectedEnemy = enemy.id
                    } label: {
                        enemyCard(enemy)
                    }
                    .buttonStyle(.plain)
                    .disabled(enemy.isDown)
                }
            }
        }
    }

    private func enemyCard(_ enemy: GSCombatant) -> some View {
        let selected = enemy.id == selectedEnemy
        let fraction = enemy.maxHealth > 0 ? Double(enemy.health) / Double(enemy.maxHealth) : 0

        return VStack(spacing: .Compass.xxs) {
            // Selection is marked by a chevron as well as a border, so it is not
            // carried by colour alone.
            Image(systemName: selected ? "chevron.down" : "circle.fill")
                .font(.system(size: selected ? 12 : 4))
                .foregroundStyle(selected ? Color.Compass.interactivePrimary : Color.clear)

            Text(enemy.name)
                .compassTag()
                .foregroundStyle(enemy.isDown ? Color.Compass.textDisabled : Color.Compass.textPrimary)
                .multilineTextAlignment(.center)

            if enemy.isDown {
                Text("DOWN").compassTag().foregroundStyle(Color.Compass.textDisabled)
            } else {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.Compass.surfaceSecondary)
                        Capsule()
                            .fill(fraction <= 0.25 ? Color.Compass.statusError
                                  : Color.Compass.statusWarning)
                            .frame(width: max(0, proxy.size.width * fraction))
                    }
                }
                .frame(height: 5)
            }
        }
        .padding(.Compass.sm)
        .frame(maxWidth: .infinity)
        .background(Color.Compass.surfaceElevated,
                    in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
        .overlay(RoundedRectangle(cornerRadius: .CompassRadius.sm)
            .stroke(selected ? Color.Compass.interactivePrimary : Color.Compass.borderDefault,
                    lineWidth: selected ? 2 : 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(enemy.name), \(enemy.isDown ? "down" : "\(enemy.health) of \(enemy.maxHealth) health")")
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: - Allies

    private var allyRow: some View {
        HStack(spacing: .Compass.sm) {
            ForEach(battle.allies) { ally in
                let active = ally.id == battle.activeAlly?.id
                VStack(spacing: .Compass.xxs) {
                    Text(ally.name)
                        .compassTag()
                        .foregroundStyle(ally.isDown ? Color.Compass.textDisabled
                                                     : Color.Compass.textPrimary)
                    Text(ally.isDown ? "DOWN" : "\(ally.health)/\(ally.maxHealth)")
                        .compassTag()
                        .foregroundStyle(Color.Compass.textSecondary)
                    Text("\(ally.ether) ether")
                        .compassTag()
                        .foregroundStyle(Color.Compass.textTertiary)
                }
                .padding(.Compass.sm)
                .frame(maxWidth: .infinity)
                .background(Color.Compass.surfaceElevated,
                            in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
                .overlay(RoundedRectangle(cornerRadius: .CompassRadius.sm)
                    .stroke(active ? Color.Compass.interactivePrimary : Color.Compass.borderSubtle,
                            lineWidth: active ? 2 : 1))
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(ally.name)"
                                    + (active ? ", acting now" : "")
                                    + (ally.isDown ? ", down"
                                       : ", \(ally.health) of \(ally.maxHealth) health, \(ally.ether) ether"))
            }
        }
    }

    // MARK: - Log

    private var logView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: .Compass.xxs) {
                    ForEach(Array(battle.log.enumerated()), id: \.offset) { index, line in
                        Text(line)
                            .font(.Compass.caption)
                            .foregroundStyle(Color.Compass.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id(index)
                    }
                }
                .padding(.Compass.sm)
            }
            .frame(height: 80)
            .background(Color.Compass.surfaceSecondary,
                        in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
            .onChange(of: battle.log.count) { _, count in
                guard count > 0 else { return }
                withAnimation(reduceMotion ? nil : .Compass.snappy) {
                    proxy.scrollTo(count - 1, anchor: .bottom)
                }
            }
            .accessibilityLabel("Battle log")
            .accessibilityValue(battle.log.suffix(3).joined(separator: " "))
        }
    }

    // MARK: - Moves

    private var moveGrid: some View {
        VStack(spacing: .Compass.sm) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: .Compass.sm),
                                GridItem(.flexible(), spacing: .Compass.sm)],
                      spacing: .Compass.sm) {
                ForEach(battle.availableMoves) { move in
                    Button {
                        Haptics.impact(.medium)
                        battle.use(move, on: selectedEnemy)
                    } label: {
                        moveLabel(move)
                    }
                    .buttonStyle(.plain)
                    .disabled(!battle.canAfford(move))
                }
            }

            Button {
                battle.defend()
            } label: {
                Text("Hold and gather")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, .Compass.sm)
                    .background(Color.Compass.surfaceSecondary,
                                in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
            }
            .buttonStyle(.plain)
            .accessibilityHint("Restores ether instead of acting")
        }
    }

    private func moveLabel(_ move: GSMove) -> some View {
        let affordable = battle.canAfford(move)
        let target = battle.enemies.first { $0.id == selectedEnemy }
        let note = target.flatMap { battle.note(for: move, against: $0) }

        return VStack(alignment: .leading, spacing: .Compass.xxs) {
            HStack(spacing: .Compass.xs) {
                if let ability = move.ability {
                    Image(systemName: ability.icon).font(.Compass.tag)
                }
                Text(move.name)
                    .font(.Compass.captionStrong)
                    .foregroundStyle(affordable ? Color.Compass.textPrimary
                                                : Color.Compass.textDisabled)
                Spacer(minLength: 0)
                if move.cost > 0 {
                    Text("\(move.cost)")
                        .compassTag()
                        .foregroundStyle(affordable ? Color.Compass.textSecondary
                                                    : Color.Compass.statusError)
                }
            }

            // The matchup is words, so it survives colour blindness and a
            // greyscale screenshot alike.
            if let note {
                Text(note)
                    .compassTag()
                    .foregroundStyle(note.hasPrefix("Weak") ? Color.Compass.statusSuccess
                                                            : Color.Compass.statusWarning)
            } else if move.isSweep {
                Text("Hits everything").compassTag().foregroundStyle(Color.Compass.textTertiary)
            } else if move.healing > 0 {
                Text("Heals \(move.healing)").compassTag().foregroundStyle(Color.Compass.textTertiary)
            } else {
                Text("Power \(move.power)").compassTag().foregroundStyle(Color.Compass.textTertiary)
            }
        }
        .padding(.Compass.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.Compass.surfaceElevated,
                    in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
        .overlay(RoundedRectangle(cornerRadius: .CompassRadius.sm)
            .stroke(Color.Compass.borderDefault, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(move.name
                            + (move.cost > 0 ? ", costs \(move.cost) ether" : ", free")
                            + (note.map { ", \($0)" } ?? ""))
        .accessibilityHint(affordable ? move.blurb : "Not enough ether")
    }

    // MARK: - Resolution

    private var resolution: some View {
        VStack(spacing: .Compass.md) {
            Text(battle.outcome == .won ? "The way is clear" : "You are carried back")
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Button {
                game.concludeBattle()
            } label: {
                Text("Continue")
                    .font(.Compass.cardSubtitle)
                    .foregroundStyle(Color.Compass.textOnAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, .Compass.md)
                    .background(Color.Compass.interactivePrimary,
                                in: RoundedRectangle(cornerRadius: .CompassRadius.md))
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Party

struct GSPartyView: View {

    let game: GSGameLogic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: .Compass.lg) {
                Text("Who is with you").compassEyebrow()
                Text("Party")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                ForEach(game.party) { fighter in
                    VStack(alignment: .leading, spacing: .Compass.xxs) {
                        Text(fighter.name)
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.textPrimary)
                        Text(fighter.blurb)
                            .font(.Compass.caption)
                            .foregroundStyle(Color.Compass.textSecondary)
                        Text("\(game.health(of: fighter))/\(fighter.maxHealth) health · \(fighter.maxEther) ether")
                            .compassTag()
                            .foregroundStyle(Color.Compass.textTertiary)
                    }
                    .padding(.Compass.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.Compass.surfaceElevated,
                                in: RoundedRectangle(cornerRadius: .CompassRadius.md))
                    .accessibilityElement(children: .combine)
                }

                Text("Abilities").compassEyebrow()
                if game.abilities.isEmpty {
                    Text("None yet.")
                        .font(.Compass.bodySmall)
                        .foregroundStyle(Color.Compass.textSecondary)
                }
                ForEach(game.abilities) { ability in
                    HStack(spacing: .Compass.md) {
                        Image(systemName: ability.icon)
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.gold)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(ability.displayName)
                                .font(.Compass.captionStrong)
                                .foregroundStyle(Color.Compass.textPrimary)
                            Text(ability.blurb)
                                .compassTag()
                                .foregroundStyle(Color.Compass.textSecondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.Compass.base)
        }
        .overlay(alignment: .bottom) {
            Button { game.show(.world) } label: {
                Text("Back")
                    .font(.Compass.cardSubtitle)
                    .foregroundStyle(Color.Compass.textOnAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, .Compass.md)
                    .background(Color.Compass.interactivePrimary,
                                in: RoundedRectangle(cornerRadius: .CompassRadius.md))
            }
            .buttonStyle(.plain)
            .padding(.Compass.base)
        }
    }
}
