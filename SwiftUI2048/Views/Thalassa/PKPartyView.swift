//
//  PKPartyView.swift
//  SwiftUI2048
//
//  Thalassa — the party, the bag, and what you have found so far.
//

import SwiftUI

struct PKPartyView: View {

    let game: PKGameLogic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: .Compass.lg) {
                header

                if let state = game.state {
                    party(state)
                    favours
                    bag(state)
                    record(state)
                }
            }
            .padding(.Compass.base)
        }
        .overlay(alignment: .bottom) {
            Button {
                game.show(.world)
            } label: {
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

    private var header: some View {
        VStack(alignment: .leading, spacing: .Compass.xxs) {
            Text("Your lot").compassEyebrow()
            Text("Party")
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)
        }
    }

    // MARK: - Favours

    /// What beating the captains changed about the world. Written down
    /// because a rule you cannot remember is a rule you do not have.
    @ViewBuilder
    private var favours: some View {
        let earned = game.earnedFavours
        if !earned.isEmpty {
            VStack(alignment: .leading, spacing: .Compass.sm) {
                Text("Favours").compassEyebrow()
                ForEach(earned) { favour in
                    HStack(alignment: .top, spacing: .Compass.md) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.Compass.bodySmall)
                            .foregroundStyle(Color.Compass.statusSuccess)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: .Compass.xxs) {
                            Text(favour.name)
                                .font(.Compass.captionStrong)
                                .foregroundStyle(Color.Compass.textPrimary)
                            Text(favour.detail)
                                .font(.Compass.caption)
                                .foregroundStyle(Color.Compass.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.Compass.md)
                    .background(Color.Compass.surfaceElevated,
                                in: RoundedRectangle(cornerRadius: .CompassRadius.md))
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(favour.name). \(favour.detail)")
                }
            }
        }
    }

    // MARK: - Party

    @ViewBuilder
    private func party(_ state: PKSaveState) -> some View {
        VStack(spacing: .Compass.sm) {
            ForEach(Array(state.party.enumerated()), id: \.element.id) { index, creature in
                if let species = game.content?.species(creature.species) {
                    creatureRow(creature, species, index: index, state: state)
                }
            }
            if state.party.isEmpty {
                Text("Nothing yet.")
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textSecondary)
            }
        }
    }

    private func creatureRow(_ creature: PKCreature,
                             _ species: PKSpecies,
                             index: Int,
                             state: PKSaveState) -> some View {
        let maximum = creature.maxHealth(species)
        let fraction = maximum > 0 ? Double(creature.health) / Double(maximum) : 0

        return VStack(alignment: .leading, spacing: .Compass.sm) {
            HStack(spacing: .Compass.md) {
                PKCreaturePortrait(art: species.art, side: 52)

                VStack(alignment: .leading, spacing: .Compass.xxs) {
                    HStack(spacing: .Compass.xs) {
                        Text(creature.displayName(species))
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.textPrimary)
                        Text("Lv \(creature.level)")
                            .compassTag()
                            .foregroundStyle(Color.Compass.textSecondary)
                        if creature.isFainted {
                            Text("DOWN")
                                .compassTag()
                                .foregroundStyle(Color.Compass.statusError)
                        }
                    }

                    HStack(spacing: .Compass.xs) {
                        ForEach(species.types) { PKTypeBadge(type: $0) }
                    }

                    Text("\(creature.health)/\(maximum) health · \(creature.experienceToNextLevel) to next")
                        .compassTag()
                        .foregroundStyle(Color.Compass.textSecondary)
                }
                Spacer(minLength: 0)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.Compass.surfaceSecondary)
                    Capsule()
                        .fill(fraction <= 0.2 ? Color.Compass.statusError
                              : fraction <= 0.5 ? Color.Compass.statusWarning
                              : Color.Compass.statusSuccess)
                        .frame(width: max(0, proxy.size.width * fraction))
                }
            }
            .frame(height: 6)

            if let content = game.content {
                let potions = content.items.filter { $0.kind == .potion && state.itemCount($0.id) > 0 }
                if !potions.isEmpty && creature.health < maximum {
                    HStack(spacing: .Compass.sm) {
                        ForEach(potions) { potion in
                            Button {
                                game.usePotion(potion, on: index)
                            } label: {
                                Text("\(potion.name) ×\(state.itemCount(potion.id))")
                                    .compassTag()
                                    .foregroundStyle(Color.Compass.textLink)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Use \(potion.name) on \(creature.displayName(species))")
                        }
                    }
                }
            }
        }
        .padding(.Compass.md)
        .background(Color.Compass.surfaceElevated,
                    in: RoundedRectangle(cornerRadius: .CompassRadius.md))
        .overlay(RoundedRectangle(cornerRadius: .CompassRadius.md)
            .stroke(Color.Compass.borderDefault, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(creature.displayName(species)), level \(creature.level), "
                            + (creature.isFainted ? "down"
                               : "\(creature.health) of \(maximum) health"))
    }

    // MARK: - Bag

    @ViewBuilder
    private func bag(_ state: PKSaveState) -> some View {
        if let content = game.content, !state.inventory.isEmpty {
            VStack(alignment: .leading, spacing: .Compass.sm) {
                Text("Bag").compassEyebrow()
                ForEach(content.items.filter { state.itemCount($0.id) > 0 }) { item in
                    HStack(spacing: .Compass.md) {
                        Image(systemName: item.icon)
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.gold)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(item.name)
                                .font(.Compass.captionStrong)
                                .foregroundStyle(Color.Compass.textPrimary)
                            Text(item.blurb)
                                .compassTag()
                                .foregroundStyle(Color.Compass.textSecondary)
                        }
                        Spacer(minLength: 0)
                        Text("×\(state.itemCount(item.id))")
                            .compassTag()
                            .foregroundStyle(Color.Compass.textSecondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    // MARK: - Record

    private func record(_ state: PKSaveState) -> some View {
        VStack(alignment: .leading, spacing: .Compass.sm) {
            Text("Record").compassEyebrow()
            HStack(spacing: .Compass.xl) {
                stat("Caught", "\(state.caught.count)")
                stat("Seen", "\(state.seen.count)")
                stat("Won", "\(state.battlesWon)")
                stat("Coin", "\(state.coin)")
            }
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value)
                .font(.Compass.overviewValue)
                .foregroundStyle(Color.Compass.textPrimary)
            Text(label)
                .compassTag()
                .foregroundStyle(Color.Compass.textSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}
