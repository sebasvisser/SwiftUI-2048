//
//  SRCombatView.swift
//  SwiftUI2048
//
//  Salt and Rust — the fight. A small board, two action points, and no dice,
//  so the player can see the whole problem and solve it rather than roll on it.
//

import SwiftUI

struct SRCombatView: View {

    let game: SRGameLogic
    let combat: SRCombat

    var body: some View {
        ZStack {
            Color.Compass.surfacePrimary.ignoresSafeArea()

            VStack(spacing: .Compass.md) {
                header

                board
                    .padding(.horizontal, .Compass.md)

                logPanel

                Spacer(minLength: 0)

                if combat.outcome == .ongoing {
                    controls
                } else {
                    resolution
                }
            }
            .padding(.vertical, .Compass.md)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: .Compass.xs) {
            Text(combat.encounter.title.uppercased())
                .compassEyebrow()

            Text(combat.encounter.intro)
                .font(.Compass.bodySmall)
                .foregroundStyle(Color.Compass.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, .Compass.lg)

            HStack(spacing: .Compass.lg) {
                if let player = combat.player {
                    stat("YOU", "\(max(player.health, 0))/\(player.maxHealth)",
                         tint: player.health <= player.maxHealth / 3
                               ? Color.Compass.statusError
                               : Color.Compass.statusSuccess)
                }
                stat("ROUND", "\(combat.round)", tint: Color.Compass.textPrimary)
                stat("ACTIONS", "\(combat.remainingAP)", tint: Color.Compass.interactivePrimary)
            }
            .padding(.top, .Compass.xs)
        }
    }

    private func stat(_ label: String, _ value: String, tint: Color) -> some View {
        VStack(spacing: .Compass.xxs) {
            Text(label)
                .font(.Compass.tag)
                .tracking(0.8)
                .foregroundStyle(Color.Compass.textTertiary)
            Text(value)
                .font(.Compass.captionStrong)
                .foregroundStyle(tint)
        }
    }

    // MARK: - Board

    private var board: some View {
        let reachable = Set(combat.reachableCells)
        let targets = combat.attackableTargets

        return VStack(spacing: .Compass.xs) {
            ForEach(0..<SRCombat.rows, id: \.self) { row in
                HStack(spacing: .Compass.xs) {
                    ForEach(0..<SRCombat.columns, id: \.self) { col in
                        let cell = SRCombatCell(col: col, row: row)
                        cellView(cell,
                                 occupant: combat.combatant(at: cell),
                                 isReachable: reachable.contains(cell),
                                 isTarget: targets.contains { $0.cell == cell })
                    }
                }
            }
        }
    }

    private func cellView(_ cell: SRCombatCell,
                          occupant: SRCombatant?,
                          isReachable: Bool,
                          isTarget: Bool) -> some View {
        Button {
            if let occupant = occupant, isTarget {
                combat.attack(occupant)
            } else if occupant == nil, isReachable {
                combat.move(to: cell)
            }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: .CompassRadius.sm)
                    .fill(fill(isReachable: isReachable, isTarget: isTarget))
                    .aspectRatio(1, contentMode: .fit)

                RoundedRectangle(cornerRadius: .CompassRadius.sm)
                    .stroke(isTarget ? Color.Compass.statusError : Color.Compass.borderSubtle,
                            lineWidth: isTarget ? 2 : 1)

                if let occupant = occupant {
                    VStack(spacing: 1) {
                        SRCombatSprite(combatant: occupant)
                        Text("\(max(occupant.health, 0))")
                            .font(.Compass.tag)
                            .foregroundStyle(Color.Compass.textSecondary)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(!(isTarget || (occupant == nil && isReachable)))
        .accessibilityLabel(cellLabel(cell, occupant: occupant))
        .accessibilityHint(cellHint(occupant: occupant, isReachable: isReachable, isTarget: isTarget))
    }

    /// The grid says everything with colour and a sprite, neither of which
    /// survives VoiceOver, so each cell states its position and what stands on it.
    private func cellLabel(_ cell: SRCombatCell, occupant: SRCombatant?) -> String {
        let position = "Column \(cell.col + 1), row \(cell.row + 1)"
        guard let occupant else { return "\(position), empty" }
        return "\(position), \(occupant.name), \(max(occupant.health, 0)) health"
    }

    private func cellHint(occupant: SRCombatant?, isReachable: Bool, isTarget: Bool) -> String {
        if isTarget { return "Attack" }
        if occupant == nil && isReachable { return "Move here" }
        return ""
    }

    private func fill(isReachable: Bool, isTarget: Bool) -> Color {
        if isTarget { return Color.Compass.statusErrorSubtle }
        if isReachable { return Color.Compass.interactivePrimarySubtle }
        return Color.Compass.surfaceElevated
    }

    // MARK: - Log

    private var logPanel: some View {
        VStack(alignment: .leading, spacing: .Compass.xxs) {
            ForEach(Array(combat.log.suffix(3).enumerated()), id: \.offset) { _, entry in
                Text(entry)
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 54, alignment: .top)
        .padding(.horizontal, .Compass.lg)
    }

    // MARK: - Controls

    private var controls: some View {
        HStack(spacing: .Compass.md) {
            if combat.canStillFlee {
                Button {
                    combat.flee()
                } label: {
                    controlLabel("Back away", tint: Color.Compass.surfaceElevated,
                                 textColor: Color.Compass.textPrimary)
                }
                .buttonStyle(.plain)
            }

            Button {
                combat.endTurn()
            } label: {
                controlLabel("End turn", tint: Color.Compass.interactivePrimary,
                             textColor: Color.Compass.textOnAccent)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, .Compass.lg)
    }

    private func controlLabel(_ title: String, tint: Color, textColor: Color) -> some View {
        Text(title)
            .font(.Compass.captionStrong)
            .foregroundStyle(textColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, .Compass.md)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.md).fill(tint)
            )
    }

    // MARK: - Resolution

    private var resolution: some View {
        VStack(spacing: .Compass.md) {
            Text(resolutionTitle)
                .font(.Compass.cardTitle)
                .foregroundStyle(resolutionTint)

            Button {
                game.concludeCombat()
            } label: {
                controlLabel("Continue", tint: Color.Compass.interactivePrimary,
                             textColor: Color.Compass.textOnAccent)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, .Compass.lg)
    }

    private var resolutionTitle: String {
        switch combat.outcome {
        case .victory: return "It is over."
        case .defeat:  return "You go down."
        case .fled:    return "You back away."
        case .ongoing: return ""
        }
    }

    private var resolutionTint: Color {
        switch combat.outcome {
        case .victory: return Color.Compass.statusSuccess
        case .defeat:  return Color.Compass.statusError
        default:       return Color.Compass.textPrimary
        }
    }
}
