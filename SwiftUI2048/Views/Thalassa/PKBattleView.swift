//
//  PKBattleView.swift
//  SwiftUI2048
//
//  Thalassa — the battle screen.
//
//  Effectiveness is shown on the move before it is used, not discovered after.
//  The type chart is the whole tactical layer, and hiding it behind trial and
//  error would make a small roster feel like guesswork.
//

import SwiftUI

struct PKBattleView: View {

    let game: PKGameLogic
    let battle: PKBattle

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingSwitch = false

    var body: some View {
        VStack(spacing: .Compass.md) {
            if let title = game.battleTitle {
                Text(title.uppercased())
                    .font(.Compass.tag)
                    .kerning(1.6)
                    .foregroundStyle(Color.Compass.textOnAccent.opacity(0.85))
                    .accessibilityLabel("Fighting in \(title)")
            }

            combatants
            logView

            if battle.outcome != .ongoing {
                resolution
            } else if battle.needsReplacement || showingSwitch {
                replacementPicker
            } else {
                moveGrid
                secondaryActions
            }
        }
        .padding(.Compass.base)
        // The fight is lit by the place it happens in: the ground's painting
        // when it exists, its waters when it does not — stepping into a battle
        // is a change of framing, not a change of world.
        .background {
            ZStack {
                if let name = game.battleBackdrop,
                   let image = TMImageLoader.cgImage(named: name, subdirectory: "Art/backdrops") {
                    GeometryReader { proxy in
                        Image(decorative: image, scale: 1)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .clipped()
                    }
                    Color.Compass.navyDeep.opacity(0.55)
                } else {
                    LinearGradient(colors: [Color.Compass.navy, Color.Compass.navyDeep],
                                   startPoint: .top, endPoint: .bottom)
                }
            }
            .ignoresSafeArea()
        }
    }

    // MARK: - Combatants

    private var combatants: some View {
        VStack(spacing: .Compass.md) {
            if let species = battle.enemySpecies {
                combatantRow(creature: battle.enemy, species: species,
                             label: battle.opponent.isTrainer ? "Opponent" : "Wild",
                             alignment: .leading)
            }
            if let species = battle.playerSpecies {
                combatantRow(creature: battle.player, species: species,
                             label: "Yours", alignment: .trailing)
            }
        }
    }

    private func combatantRow(creature: PKCreature,
                              species: PKSpecies,
                              label: String,
                              alignment: HorizontalAlignment) -> some View {
        let maximum = creature.maxHealth(species)
        let fraction = maximum > 0 ? Double(creature.health) / Double(maximum) : 0

        return HStack(spacing: .Compass.md) {
            if alignment == .leading { PKCreaturePortrait(art: species.art, side: 64) }

            VStack(alignment: alignment, spacing: .Compass.xxs) {
                HStack(spacing: .Compass.xs) {
                    Text(creature.displayName(species))
                        .font(.Compass.cardSubtitle)
                        .foregroundStyle(Color.Compass.textPrimary)
                    Text("Lv \(creature.level)")
                        .compassTag()
                        .foregroundStyle(Color.Compass.textSecondary)
                }

                HStack(spacing: .Compass.xs) {
                    ForEach(species.types) { PKTypeBadge(type: $0) }
                }

                healthBar(fraction: fraction, value: creature.health, maximum: maximum)
            }

            if alignment == .trailing { PKCreaturePortrait(art: species.art, side: 64) }
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
        .padding(.Compass.md)
        .background(Color.Compass.surfaceElevated,
                    in: RoundedRectangle(cornerRadius: .CompassRadius.md))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(creature.displayName(species)), level \(creature.level), "
                            + "\(creature.health) of \(maximum) health")
    }

    /// Low health is signalled by colour, by a glyph and by the number itself —
    /// never by colour alone.
    private func healthBar(fraction: Double, value: Int, maximum: Int) -> some View {
        let tint: Color = fraction <= 0.2 ? Color.Compass.statusError
                        : fraction <= 0.5 ? Color.Compass.statusWarning
                        : Color.Compass.statusSuccess

        return HStack(spacing: .Compass.xs) {
            if fraction <= 0.2 {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.Compass.tag)
                    .foregroundStyle(tint)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.Compass.surfaceSecondary)
                    Capsule().fill(tint)
                        .frame(width: max(0, proxy.size.width * fraction))
                }
            }
            .frame(width: 120, height: 8)

            Text("\(value)/\(maximum)")
                .compassTag()
                .foregroundStyle(Color.Compass.textSecondary)
        }
        .animation(reduceMotion ? nil : .Compass.snappy, value: fraction)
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
            .frame(height: 92)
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
        LazyVGrid(columns: [GridItem(.flexible(), spacing: .Compass.sm),
                            GridItem(.flexible(), spacing: .Compass.sm)],
                  spacing: .Compass.sm) {
            ForEach(battle.availableMoves) { move in
                let remaining = battle.uses(of: move)
                let percent = battle.effectiveness(of: move)

                Button {
                    Haptics.impact(.medium)
                    battle.useMove(move)
                    settleIfFinished()
                } label: {
                    moveLabel(move, remaining: remaining, percent: percent)
                }
                .buttonStyle(.plain)
                .disabled(remaining <= 0)
                .accessibilityLabel("\(move.name), \(move.type.displayName) type, power \(move.power)")
                .accessibilityValue("\(remaining) uses left"
                                    + (PKTypeChart.label(for: percent).map { ", \($0)" } ?? ""))
            }
        }
    }

    private func moveLabel(_ move: PKMove, remaining: Int, percent: Int) -> some View {
        VStack(alignment: .leading, spacing: .Compass.xxs) {
            HStack(spacing: .Compass.xs) {
                Image(systemName: move.type.icon)
                    .font(.Compass.tag)
                    .foregroundStyle(PKTypePalette.colour(for: move.type))
                Text(move.name)
                    .font(.Compass.captionStrong)
                    .foregroundStyle(remaining > 0 ? Color.Compass.textPrimary
                                                   : Color.Compass.textDisabled)
                Spacer(minLength: 0)
                Text("\(remaining)")
                    .compassTag()
                    .foregroundStyle(Color.Compass.textSecondary)
            }

            // The effectiveness note is text, not a colour, so it survives both
            // colour blindness and a greyscale screenshot.
            if let note = PKTypeChart.label(for: percent) {
                Text(note)
                    .compassTag()
                    .foregroundStyle(percent > 100 ? Color.Compass.statusSuccess
                                                   : Color.Compass.statusWarning)
            } else {
                Text("Power \(move.power)")
                    .compassTag()
                    .foregroundStyle(Color.Compass.textTertiary)
            }
        }
        .padding(.Compass.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.Compass.surfaceElevated,
                    in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
        .overlay(RoundedRectangle(cornerRadius: .CompassRadius.sm)
            .stroke(Color.Compass.borderDefault, lineWidth: 1))
    }

    // MARK: - Other actions

    private var secondaryActions: some View {
        HStack(spacing: .Compass.sm) {
            if !battle.opponent.isTrainer, let content = game.content {
                ForEach(content.items.filter { $0.kind == .snare }) { item in
                    let held = game.state?.itemCount(item.id) ?? 0
                    Button {
                        useSnare(item)
                    } label: {
                        smallAction(item.name, icon: item.icon, badge: "\(held)")
                    }
                    .buttonStyle(.plain)
                    .disabled(held <= 0)
                    .accessibilityLabel("Throw \(item.name)")
                    .accessibilityValue("\(held) left")
                }
            }

            Button { showingSwitch = true } label: {
                smallAction("Swap", icon: "arrow.left.arrow.right", badge: nil)
            }
            .buttonStyle(.plain)

            if battle.canFlee {
                Button {
                    battle.flee()
                    settleIfFinished()
                } label: {
                    smallAction("Away", icon: "figure.run", badge: nil)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func useSnare(_ item: PKItem) {
        guard game.consume(item.id) else { return }
        Haptics.impact(.medium)
        _ = battle.attemptCapture(with: item,
                                  power: game.capturePower(of: item,
                                                           deepWater: game.inDeepWater))
        settleIfFinished()
    }

    private func smallAction(_ title: String, icon: String, badge: String?) -> some View {
        VStack(spacing: .Compass.xxs) {
            Image(systemName: icon)
                .font(.Compass.captionStrong)
            Text(title)
                .compassTag()
            if let badge {
                Text(badge)
                    .compassTag()
                    .foregroundStyle(Color.Compass.textSecondary)
            }
        }
        .foregroundStyle(Color.Compass.textPrimary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, .Compass.sm)
        .background(Color.Compass.surfaceElevated,
                    in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
        .overlay(RoundedRectangle(cornerRadius: .CompassRadius.sm)
            .stroke(Color.Compass.borderDefault, lineWidth: 1))
    }

    // MARK: - Replacement

    private var replacementPicker: some View {
        VStack(alignment: .leading, spacing: .Compass.sm) {
            Text(battle.needsReplacement ? "Send out" : "Swap to")
                .compassEyebrow()

            ForEach(Array(battle.playerParty.enumerated()), id: \.element.id) { index, creature in
                if let species = game.content?.species(creature.species) {
                    Button {
                        if battle.needsReplacement {
                            battle.sendOut(index)
                        } else {
                            battle.switchTo(index)
                            settleIfFinished()
                        }
                        showingSwitch = false
                    } label: {
                        partyRow(creature: creature, species: species, isActive: index == battle.playerIndex)
                    }
                    .buttonStyle(.plain)
                    .disabled(creature.isFainted || index == battle.playerIndex)
                }
            }

            if !battle.needsReplacement {
                Button("Back") { showingSwitch = false }
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textLink)
            }
        }
    }

    private func partyRow(creature: PKCreature, species: PKSpecies, isActive: Bool) -> some View {
        HStack(spacing: .Compass.sm) {
            PKCreaturePortrait(art: species.art, side: 36)
            VStack(alignment: .leading, spacing: 0) {
                Text(creature.displayName(species))
                    .font(.Compass.captionStrong)
                    .foregroundStyle(creature.isFainted ? Color.Compass.textDisabled
                                                        : Color.Compass.textPrimary)
                Text(creature.isFainted
                     ? "Down"
                     : "Lv \(creature.level) · \(creature.health)/\(creature.maxHealth(species))")
                    .compassTag()
                    .foregroundStyle(Color.Compass.textSecondary)
            }
            Spacer(minLength: 0)
            if isActive {
                Text("OUT").compassTag().foregroundStyle(Color.Compass.interactivePrimary)
            }
        }
        .padding(.Compass.sm)
        .background(Color.Compass.surfaceElevated,
                    in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
    }

    // MARK: - Resolution

    private var resolution: some View {
        VStack(spacing: .Compass.md) {
            Text(resolutionTitle)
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

    private var resolutionTitle: String {
        switch battle.outcome {
        case .won:     return "You win"
        case .lost:    return "You lose"
        case .caught:  return "Caught"
        case .fled:    return "You got away"
        case .ongoing: return ""
        }
    }

    private func settleIfFinished() {
        if battle.outcome != .ongoing {
            Haptics.notify(battle.outcome == .lost ? .error : .success)
        }
    }
}
