//
//  KRTownView.swift
//  SwiftUI2048
//
//  Kingsreach — the town.
//
//  Three jobs in one sheet: build, recruit, and hand troops between the visiting
//  hero and the garrison. Anything the player cannot do right now stays visible
//  with the reason attached, because "why is this greyed out" is the question a
//  town screen most often provokes.
//

import SwiftUI

struct KRTownView: View {

    let game: KRGameLogic
    let townID: KRTownID

    @Environment(\.dismiss) private var dismiss
    @State private var recruitCounts: [Int: Int] = [:]

    private var town: KRTown? { game.state.town(townID) }
    private var purse: KRPurse { game.humanPlayer.purse }
    private var visitingHero: KRHero? {
        town?.visitingHeroID.flatMap { game.state.hero($0) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if let town {
                    ScrollView {
                        VStack(alignment: .leading, spacing: CGFloat.Compass.lg) {
                            summary(town)
                            recruitment(town)
                            construction(town)
                            if visitingHero != nil { garrison(town) }
                        }
                        .padding(CGFloat.Compass.base)
                    }
                } else {
                    ContentUnavailableView("Town lost", systemImage: "building.columns")
                }
            }
            .background(Color.Compass.surfacePrimary)
            .navigationTitle(town?.name ?? "Town")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityLabel("Close the town")
                }
            }
        }
    }

    // MARK: - Summary

    private func summary(_ town: KRTown) -> some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            Text(town.factionInfo?.blurb ?? "")
                .font(.Compass.bodySmall)
                .foregroundStyle(Color.Compass.textSecondary)

            HStack(spacing: CGFloat.Compass.base) {
                stat("Income", value: "\(town.dailyIncome)", icon: "centsign.circle.fill")
                stat("Walls", value: town.fortLevel == 0 ? "None" : "Level \(town.fortLevel)",
                     icon: "shield.fill")
                stat("Guild", value: town.mageGuildLevel == 0 ? "None" : "Level \(town.mageGuildLevel)",
                     icon: "sparkles")
            }

            if town.has("tavern") {
                Button {
                    game.hireHero(in: townID)
                } label: {
                    Label(game.canHireHero(in: townID)
                          ? "Hire a hero — 2,500 Gold"
                          : hireBlockedReason(town),
                          systemImage: game.canHireHero(in: townID)
                          ? "person.badge.plus" : "person.slash")
                        .font(.Compass.captionStrong)
                }
                .disabled(!game.canHireHero(in: townID))
                .accessibilityHint("A new hero costs 2,500 gold and arrives with a small escort")
            }

            if town.mageGuildLevel > 0, visitingHero != nil {
                Button {
                    game.learnSpells(in: townID)
                } label: {
                    Label("Study in the mage guild", systemImage: "book.fill")
                        .font(.Compass.captionStrong)
                }
                .accessibilityHint("Teaches the visiting hero every spell the guild holds")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(CGFloat.Compass.base)
        .background(
            RoundedRectangle(cornerRadius: CGFloat.CompassRadius.md)
                .fill(Color.Compass.surfaceElevated)
        )
        .compassShadow(.sm)
    }

    /// Says why, rather than just greying out — "why can't I" is the question a
    /// disabled control always provokes.
    private func hireBlockedReason(_ town: KRTown) -> String {
        let owned = game.state.heroes(of: town.owner ?? .crimson).count
        if owned >= KRGameLogic.maximumHeroes {
            return "You already lead \(KRGameLogic.maximumHeroes) heroes"
        }
        if !purse.canAfford(KRGameLogic.heroCost) {
            return "A hero costs 2,500 Gold"
        }
        return "No room outside the gate"
    }

    private func stat(_ title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(title, systemImage: icon)
                .font(.Compass.eyebrow)
                .foregroundStyle(Color.Compass.textTertiary)
            Text(value)
                .font(.Compass.overviewValue)
                .foregroundStyle(Color.Compass.textPrimary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }

    // MARK: - Recruitment

    private func recruitment(_ town: KRTown) -> some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            sectionTitle("Recruit", icon: "person.3.fill")

            let tiers = (1...7).filter { town.dwellingBuilt(tier: $0) }
            if tiers.isEmpty {
                Text("Build a dwelling before you can recruit.")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textTertiary)
            }
            ForEach(tiers, id: \.self) { tier in
                if let creature = town.creature(tier: tier) {
                    recruitRow(town, tier: tier, creature: creature)
                }
            }
        }
    }

    private func recruitRow(_ town: KRTown, tier: Int, creature: KRCreature) -> some View {
        let available = town.available[tier] ?? 0
        let affordable = maximumAffordable(creature, available: available)
        let chosen = min(recruitCounts[tier] ?? affordable, affordable)

        return VStack(alignment: .leading, spacing: CGFloat.Compass.xs) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(creature.name)
                        .font(.Compass.cardSubtitle)
                        .foregroundStyle(Color.Compass.textPrimary)
                    Text("Tier \(tier) · \(available) available · "
                         + costDescription(creature.cost))
                        .font(.Compass.label)
                        .foregroundStyle(Color.Compass.textSecondary)
                }
                Spacer()
                Button {
                    game.recruit(tier: tier, count: chosen, in: townID)
                    recruitCounts[tier] = nil
                } label: {
                    Text(chosen > 0 ? "Buy \(chosen)" : "Buy")
                        .font(.Compass.captionStrong)
                        .foregroundStyle(Color.Compass.textOnAccent)
                        .padding(.horizontal, CGFloat.Compass.md)
                        .padding(.vertical, CGFloat.Compass.xs)
                        .background(
                            Capsule().fill(chosen > 0 ? Color.Compass.interactivePrimary
                                                      : Color.Compass.interactiveDisabled)
                        )
                }
                .buttonStyle(.plain)
                .disabled(chosen == 0)
                .accessibilityLabel("Recruit \(chosen) \(creature.name)")
            }

            if affordable > 1 {
                Stepper(value: Binding(
                    get: { min(recruitCounts[tier] ?? affordable, affordable) },
                    set: { recruitCounts[tier] = $0 }
                ), in: 1...affordable) {
                    Text("\(chosen) of \(affordable) affordable")
                        .font(.Compass.label)
                        .foregroundStyle(Color.Compass.textTertiary)
                }
                .accessibilityLabel("How many \(creature.name) to recruit")
            } else if available > 0, affordable == 0 {
                Label("Not enough resources", systemImage: "exclamationmark.circle")
                    .font(.Compass.label)
                    .foregroundStyle(Color.Compass.statusWarning)
            }

            statLine(creature)
        }
        .padding(CGFloat.Compass.md)
        .background(
            RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                .fill(Color.Compass.surfaceElevated)
        )
    }

    private func statLine(_ creature: KRCreature) -> some View {
        HStack(spacing: CGFloat.Compass.md) {
            Label("\(creature.attack)", systemImage: "burst.fill")
            Label("\(creature.defence)", systemImage: "shield.fill")
            Label("\(creature.damageLow)–\(creature.damageHigh)", systemImage: "bolt.fill")
            Label("\(creature.hitPoints)", systemImage: "heart.fill")
            Label("\(creature.speed)", systemImage: "hare.fill")
        }
        .font(.Compass.label)
        .foregroundStyle(Color.Compass.textTertiary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Attack \(creature.attack), defence \(creature.defence), "
                            + "damage \(creature.damageLow) to \(creature.damageHigh), "
                            + "\(creature.hitPoints) hit points, speed \(creature.speed)")
    }

    private func maximumAffordable(_ creature: KRCreature, available: Int) -> Int {
        var count = available
        for resource in KRResource.allCases where creature.cost[resource] > 0 {
            count = min(count, purse[resource] / creature.cost[resource])
        }
        return max(0, count)
    }

    // MARK: - Construction

    private func construction(_ town: KRTown) -> some View {
        let options = KRCatalog.shared.buildings
            .filter { !town.has($0.id) }
            .filter { $0.requires.allSatisfy { town.has($0) } }
            .sorted { $0.cost[.gold] < $1.cost[.gold] }

        return VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            sectionTitle("Build", icon: "hammer.fill")

            if town.builtToday {
                Label("One building a day. Come back tomorrow.",
                      systemImage: "calendar.badge.clock")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.statusWarning)
            }
            if options.isEmpty {
                Text("Everything that can be built here has been.")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textTertiary)
            }
            ForEach(options) { building in
                buildRow(town, building: building)
            }
        }
    }

    private func buildRow(_ town: KRTown, building: KRBuilding) -> some View {
        let affordable = purse.canAfford(building.cost)
        let allowed = !town.builtToday && affordable

        return Button {
            game.build(building.id, in: townID)
        } label: {
            HStack(spacing: CGFloat.Compass.md) {
                Image(systemName: building.icon)
                    .font(.system(size: 20))
                    .foregroundStyle(allowed ? Color.Compass.textLink : Color.Compass.textDisabled)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(name(of: building, in: town))
                        .font(.Compass.cardSubtitle)
                        .foregroundStyle(Color.Compass.textPrimary)
                    Text(building.blurb)
                        .font(.Compass.label)
                        .foregroundStyle(Color.Compass.textSecondary)
                    Text(costDescription(building.cost))
                        .font(.Compass.label)
                        .foregroundStyle(affordable ? Color.Compass.textTertiary
                                                    : Color.Compass.statusWarning)
                }
                Spacer()
                // Never colour alone: unaffordable carries a glyph too.
                if !affordable {
                    Image(systemName: "exclamationmark.circle")
                        .foregroundStyle(Color.Compass.statusWarning)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(CGFloat.Compass.md)
            .background(
                RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                    .fill(Color.Compass.surfaceElevated)
            )
        }
        .buttonStyle(.plain)
        .disabled(!allowed)
        .accessibilityLabel("Build \(name(of: building, in: town))")
        .accessibilityHint(affordable ? building.blurb
                                      : "Not enough resources. Costs \(costDescription(building.cost))")
    }

    // MARK: - Garrison

    private func garrison(_ town: KRTown) -> some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            sectionTitle("Garrison", icon: "shield.lefthalf.filled")
            Text("Troops left here defend the town. Troops with the hero march out.")
                .font(.Compass.label)
                .foregroundStyle(Color.Compass.textTertiary)

            if let hero = visitingHero {
                armyRow(title: "\(hero.name)'s army", army: hero.army,
                        moveTitle: "Leave in town") { slot in
                    game.transferStack(slot: slot, fromHeroToGarrison: true, in: townID)
                }
            }
            armyRow(title: "Garrison", army: town.garrison, moveTitle: "Take along") { slot in
                game.transferStack(slot: slot, fromHeroToGarrison: false, in: townID)
            }
        }
    }

    private func armyRow(title: String,
                         army: KRArmy,
                         moveTitle: String,
                         move: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.xs) {
            Text(title)
                .font(.Compass.captionStrong)
                .foregroundStyle(Color.Compass.textSecondary)
            if army.isEmpty {
                Text("Empty")
                    .font(.Compass.label)
                    .foregroundStyle(Color.Compass.textTertiary)
            }
            ForEach(Array(army.slots.enumerated()), id: \.offset) { slot, stack in
                if let stack, let creature = stack.creature {
                    Button {
                        move(slot)
                    } label: {
                        HStack {
                            Text("\(stack.count) \(creature.name)")
                                .font(.Compass.bodySmall)
                                .foregroundStyle(Color.Compass.textPrimary)
                            Spacer()
                            Label(moveTitle, systemImage: "arrow.left.arrow.right")
                                .font(.Compass.label)
                                .foregroundStyle(Color.Compass.textLink)
                        }
                        .padding(.vertical, CGFloat.Compass.xs)
                        .padding(.horizontal, CGFloat.Compass.sm)
                        .background(
                            RoundedRectangle(cornerRadius: CGFloat.CompassRadius.xs)
                                .fill(Color.Compass.surfaceSecondary)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(stack.count) \(creature.name). \(moveTitle)")
                }
            }
        }
    }

    // MARK: - Shared

    private func sectionTitle(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.Compass.cardTitle)
            .foregroundStyle(Color.Compass.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }

    /// "Dwelling 4" tells the player nothing; the creature it recruits tells
    /// them everything. Buildings stay faction-neutral in content and are named
    /// here, where the town's faction is known.
    private func name(of building: KRBuilding, in town: KRTown) -> String {
        guard let tier = building.dwellingTier,
              let creature = KRCatalog.shared.creature(faction: town.faction, tier: tier,
                                                       upgraded: building.upgraded ?? false)
        else { return building.name }
        return building.upgraded == true ? "Upgrade to \(creature.name)"
                                         : "\(creature.name) Dwelling"
    }

    private func costDescription(_ cost: KRPurse) -> String {
        cost.isEmpty ? "Free"
                     : cost.entries.map { "\($0.amount) \($0.resource.displayName)" }
                           .joined(separator: ", ")
    }
}
