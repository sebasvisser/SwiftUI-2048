//
//  KRBattleView.swift
//  SwiftUI2048
//
//  Kingsreach — the battle screen.
//
//  The field is a grid of real buttons rather than a Canvas. Eighty tiles is
//  few enough that SwiftUI keeps up, and it buys the two things a canvas cannot:
//  every tile is a VoiceOver element that says what stands on it, and every tile
//  is a Voice Control target by name.
//
//  A stack is never identified by its banner colour alone — it carries the
//  owner's glyph, and the active stack is marked with a ring and a caret.
//

import SwiftUI

struct KRBattleView: View {

    let battle: KRBattle
    /// Called when the player dismisses a finished battle.
    let onFinish: () -> Void
    /// Called when the player hands the fight to the auto-resolver.
    let onAutoResolve: () -> Void

    @State private var castingSpell: KRSpell?
    @State private var aiTask: Task<Void, Never>?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .caption) private var countFont: CGFloat = 11

    var body: some View {
        VStack(spacing: CGFloat.Compass.sm) {
            header
            field
            log
            controls
        }
        .padding(CGFloat.Compass.base)
        .background(Color.Compass.surfacePrimary)
        .task(id: battle.order.isEmpty ? -1 : battle.turnIndex) {
            await driveAIIfNeeded()
        }
        .onDisappear { aiTask?.cancel() }
        .overlay { if battle.outcome != nil { outcomeOverlay } }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Round \(battle.round)")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let unit = battle.activeUnit {
                    Text("\(unit.displayName) · \(unit.count) left")
                        .font(.Compass.caption)
                        .foregroundStyle(Color.Compass.textSecondary)
                }
            }
            Spacer()
            if let hero = battle.currentHero {
                Label("\(battle.currentMana)", systemImage: "sparkles")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textSecondary)
                    .accessibilityLabel("\(hero.name) has \(battle.currentMana) mana")
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Field

    private var field: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width / CGFloat(KRField.columns),
                           geometry.size.height / CGFloat(KRField.rows))
            VStack(spacing: 1) {
                ForEach(0..<KRField.rows, id: \.self) { row in
                    HStack(spacing: 1) {
                        ForEach(0..<KRField.columns, id: \.self) { column in
                            tile(KRCoord(x: column, y: row), side: side)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 300)
    }

    @ViewBuilder
    private func tile(_ c: KRCoord, side: CGFloat) -> some View {
        let unit = battle.unit(at: c)
        let isReachable = battle.isHumanTurn && battle.reachableTiles.contains(c)
        let isTarget = unit.map { battle.isHumanTurn && battle.attackableUnits.contains($0.id) } ?? false
        let isActive = unit?.id == battle.activeUnit?.id

        Button {
            act(on: c, unit: unit, isReachable: isReachable, isTarget: isTarget)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: CGFloat.CompassRadius.xs)
                    .fill(background(isReachable: isReachable, isTarget: isTarget))
                if let unit {
                    VStack(spacing: 0) {
                        Image(systemName: glyph(for: unit))
                            .font(.system(size: side * 0.4))
                            .foregroundStyle(.white)
                        Text("\(unit.count)")
                            .font(.system(size: countFont, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                }
                if isActive {
                    RoundedRectangle(cornerRadius: CGFloat.CompassRadius.xs)
                        .strokeBorder(Color.Compass.gold, lineWidth: 3)
                }
            }
            .frame(width: side, height: side)
        }
        .buttonStyle(.plain)
        .disabled(!battle.isHumanTurn || (!isReachable && !isTarget))
        .accessibilityLabel(label(for: c, unit: unit))
        .accessibilityHint(hint(isReachable: isReachable, isTarget: isTarget))
    }

    private func act(on c: KRCoord, unit: KRBattleUnit?, isReachable: Bool, isTarget: Bool) {
        guard battle.isHumanTurn else { return }
        if let spell = castingSpell, let unit {
            battle.cast(spell, on: unit.id)
            castingSpell = nil
            return
        }
        if let unit, isTarget {
            battle.attack(unit.id)
        } else if isReachable {
            battle.move(to: c)
        }
    }

    private func background(isReachable: Bool, isTarget: Bool) -> Color {
        if isTarget { return Color.Compass.coral.opacity(0.55) }
        if isReachable { return Color.Compass.olive.opacity(0.45) }
        return Color.Compass.surfaceSecondary
    }

    /// Attacker and defender are told apart by glyph, not only by colour.
    private func glyph(for unit: KRBattleUnit) -> String {
        if unit.creature.isFlying { return "bird.fill" }
        if unit.creature.isRanged { return "scope" }
        if unit.creature.has(.undead) { return "moon.fill" }
        return unit.side == .attacker ? "shield.fill" : "flag.fill"
    }

    private func label(for c: KRCoord, unit: KRBattleUnit?) -> String {
        let place = "Column \(c.x + 1), row \(c.y + 1)"
        guard let unit else { return "\(place), empty" }
        return "\(place), \(unit.side.displayName) \(unit.displayName), "
            + "\(unit.count) remaining, speed \(unit.speed)"
    }

    private func hint(isReachable: Bool, isTarget: Bool) -> String {
        if castingSpell != nil { return "Cast the spell here" }
        if isTarget { return "Attack" }
        if isReachable { return "Move here" }
        return ""
    }

    // MARK: - Log

    private var log: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: CGFloat.Compass.xs) {
                    ForEach(battle.log) { event in
                        Label(event.text, systemImage: event.icon)
                            .font(.Compass.caption)
                            .foregroundStyle(Color.Compass.textSecondary)
                            .id(event.id)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 76)
            .onChange(of: battle.log.count) {
                guard let last = battle.log.last else { return }
                if reduceMotion {
                    proxy.scrollTo(last.id, anchor: .bottom)
                } else {
                    withAnimation(.Compass.micro) { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
            .accessibilityLabel("Battle log")
            .accessibilityValue(battle.log.suffix(3).map(\.text).joined(separator: ". "))
            .accessibilityAddTraits(.updatesFrequently)
        }
    }

    // MARK: - Controls

    private var controls: some View {
        VStack(spacing: CGFloat.Compass.sm) {
            if let spell = castingSpell {
                Label("Choose a target for \(spell.name)", systemImage: spell.icon)
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textLink)
            }
            HStack(spacing: CGFloat.Compass.sm) {
                control("Wait", icon: "hourglass") { battle.wait() }
                control("Defend", icon: "shield.fill") { battle.defend() }
                if !availableSpells.isEmpty {
                    Menu {
                        ForEach(availableSpells) { spell in
                            Button {
                                castingSpell = spell
                            } label: {
                                Label("\(spell.name) · \(spell.cost)", systemImage: spell.icon)
                            }
                        }
                    } label: {
                        controlLabel("Cast", icon: "wand.and.stars")
                    }
                    .disabled(!battle.isHumanTurn)
                    .accessibilityLabel("Cast a spell")
                }
                control("Auto", icon: "forward.fill", role: .secondary) { onAutoResolve() }
            }
        }
    }

    private var availableSpells: [KRSpell] {
        guard battle.canCastThisRound, let hero = battle.currentHero,
              battle.isHumanTurn else { return [] }
        return hero.spells
            .compactMap { KRCatalog.shared.spell($0) }
            .filter { $0.cost <= battle.currentMana }
            .sorted { $0.level < $1.level }
    }

    private enum ControlRole { case primary, secondary }

    private func control(_ title: String,
                         icon: String,
                         role: ControlRole = .primary,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            controlLabel(title, icon: icon, role: role)
        }
        .buttonStyle(.plain)
        .disabled(!battle.isHumanTurn && role == .primary)
        .accessibilityLabel(title)
    }

    private func controlLabel(_ title: String,
                              icon: String,
                              role: ControlRole = .primary) -> some View {
        Label(title, systemImage: icon)
            .font(.Compass.captionStrong)
            .foregroundStyle(role == .primary ? Color.Compass.textOnAccent : Color.Compass.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, CGFloat.Compass.sm)
            .background(
                RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                    .fill(role == .primary ? Color.Compass.interactivePrimary
                                           : Color.Compass.interactiveSecondary.opacity(0.25))
            )
    }

    // MARK: - Outcome

    private var outcomeOverlay: some View {
        let won = battle.outcome?.winner == .attacker
        return ZStack {
            Color.Compass.navyDeep.opacity(0.7).ignoresSafeArea()
            VStack(spacing: CGFloat.Compass.base) {
                Image(systemName: won ? "flag.checkered" : "xmark.shield.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(won ? Color.Compass.gold : Color.Compass.coral)
                Text(won ? "The field is yours" : "Your army breaks")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                if let experience = battle.outcome?.experienceAwarded, won {
                    Text("\(experience) experience")
                        .font(.Compass.body)
                        .foregroundStyle(Color.Compass.skyPale)
                }
                Button(action: onFinish) {
                    Text("Continue")
                        .font(.Compass.cardSubtitle)
                        .foregroundStyle(Color.Compass.textOnGold)
                        .padding(.horizontal, CGFloat.Compass.xxl)
                        .padding(.vertical, CGFloat.Compass.md)
                        .background(
                            Capsule().fill(Color.Compass.gold)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Continue")
            }
            .padding(CGFloat.Compass.xxl)
        }
    }

    // MARK: - AI

    /// The enemy side acts on a beat so the player can follow what happened,
    /// driven from `.task` rather than a Timer so it dies with the view.
    private func driveAIIfNeeded() async {
        guard battle.outcome == nil, !battle.isHumanTurn else { return }
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 120 : 420))
        guard !Task.isCancelled, battle.outcome == nil, !battle.isHumanTurn else { return }
        battle.takeAITurn()
    }
}
