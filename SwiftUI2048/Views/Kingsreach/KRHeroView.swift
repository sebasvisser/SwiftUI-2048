//
//  KRHeroView.swift
//  SwiftUI2048
//
//  Kingsreach — the hero sheet.
//
//  Everything a hero carries into a fight, on one scroll: the four primaries,
//  the army, the secondary skills and the spellbook. Read-only by design — the
//  places a hero actually changes are the town, the map and the battle, and a
//  second way to move troops would only be a second way to get it wrong.
//

import SwiftUI

struct KRHeroView: View {

    let hero: KRHero
    let game: KRGameLogic

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: CGFloat.Compass.lg) {
                    banner
                    primaries
                    army
                    if !skills.isEmpty { secondarySkills }
                    if !spells.isEmpty { spellbook }
                }
                .padding(CGFloat.Compass.base)
            }
            .background(Color.Compass.surfacePrimary)
            .navigationTitle(hero.name)
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityLabel("Close the hero sheet")
                }
            }
        }
    }

    // MARK: - Banner

    private var banner: some View {
        HStack(spacing: CGFloat.Compass.base) {
            Image(systemName: hero.icon)
                .font(.system(size: 30))
                .foregroundStyle(Color.Compass.textOnAccent)
                .frame(width: 56, height: 56)
                .background(Circle().fill(Color.Compass.interactivePrimary))
            VStack(alignment: .leading, spacing: 2) {
                Text("\(hero.name) the \(hero.title)")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Level \(hero.level) · \(KRCatalog.shared.faction(hero.faction)?.name ?? "")")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textSecondary)
                progress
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

    private var progress: some View {
        let into = hero.experienceIntoLevel
        let needed = max(1, hero.experienceForNextLevel)
        return VStack(alignment: .leading, spacing: 2) {
            ProgressView(value: Double(into), total: Double(needed))
                .tint(Color.Compass.gold)
            Text("\(into) / \(needed) to level \(hero.level + 1)")
                .font(.Compass.label)
                .foregroundStyle(Color.Compass.textTertiary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Experience")
        .accessibilityValue("\(into) of \(needed) toward level \(hero.level + 1)")
    }

    // MARK: - Primaries

    private var primaries: some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            sectionTitle("Skills", icon: "chart.bar.fill")
            HStack(spacing: CGFloat.Compass.sm) {
                ForEach(KRPrimarySkill.allCases) { skill in
                    VStack(spacing: CGFloat.Compass.xs) {
                        Image(systemName: skill.icon)
                            .font(.system(size: 18))
                            .foregroundStyle(Color.Compass.textLink)
                        Text("\(hero[skill])")
                            .font(.Compass.overviewValue)
                            .foregroundStyle(Color.Compass.textPrimary)
                        Text(skill.displayName)
                            .font(.Compass.label)
                            .foregroundStyle(Color.Compass.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, CGFloat.Compass.sm)
                    .background(
                        RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                            .fill(Color.Compass.surfaceElevated)
                    )
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(skill.displayName) \(hero[skill])")
                }
            }
            HStack(spacing: CGFloat.Compass.base) {
                Label("\(hero.mana) / \(hero.maxMana) mana", systemImage: "sparkles")
                Label("\(hero.movement / 100) tiles left", systemImage: "figure.walk")
            }
            .font(.Compass.caption)
            .foregroundStyle(Color.Compass.textSecondary)
        }
    }

    // MARK: - Army

    private var army: some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            sectionTitle("Army", icon: "person.3.fill")
            if hero.army.isEmpty {
                Text("No troops. Recruit in a town before you march.")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.statusWarning)
            }
            ForEach(hero.army.stacks) { stack in
                if let creature = stack.creature {
                    HStack(spacing: CGFloat.Compass.md) {
                        Image(systemName: creature.isFlying ? "bird.fill"
                                        : creature.isRanged ? "scope" : "shield.fill")
                            .foregroundStyle(Color.Compass.textLink)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(stack.count) \(creature.name)")
                                .font(.Compass.cardSubtitle)
                                .foregroundStyle(Color.Compass.textPrimary)
                            Text("Tier \(creature.tier) · attack \(creature.attack) · "
                                 + "defence \(creature.defence) · speed \(creature.speed)")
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
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(stack.count) \(creature.name), tier \(creature.tier)")
                }
            }
        }
    }

    // MARK: - Secondary skills

    private var skills: [(info: KRSecondarySkillInfo, mastery: KRMastery)] {
        KRCatalog.shared.secondarySkills.compactMap { info in
            let mastery = hero.mastery(info.id)
            return mastery == .none ? nil : (info, mastery)
        }
    }

    private var secondarySkills: some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            sectionTitle("Learned", icon: "graduationcap.fill")
            ForEach(skills, id: \.info.id) { entry in
                HStack(spacing: CGFloat.Compass.md) {
                    Image(systemName: entry.info.icon)
                        .foregroundStyle(Color.Compass.textLink)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(entry.info.name) — \(entry.mastery.displayName)")
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.textPrimary)
                        Text(entry.info.blurb)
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
                .accessibilityElement(children: .combine)
            }
        }
    }

    // MARK: - Spellbook

    private var spells: [KRSpell] {
        hero.spells.compactMap { KRCatalog.shared.spell($0) }.sorted { $0.level < $1.level }
    }

    private var spellbook: some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            sectionTitle("Spellbook", icon: "book.fill")
            ForEach(spells) { spell in
                HStack(spacing: CGFloat.Compass.md) {
                    Image(systemName: spell.icon)
                        .foregroundStyle(Color.Compass.textLink)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(spell.name) · \(spell.cost) mana")
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.textPrimary)
                        Text(spell.blurb)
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
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(spell.name), \(spell.cost) mana. \(spell.blurb)")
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
}
