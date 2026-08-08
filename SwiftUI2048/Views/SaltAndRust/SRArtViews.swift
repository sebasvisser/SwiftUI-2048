//
//  SRArtViews.swift
//  SwiftUI2048
//
//  Salt and Rust — the painted art, and what to draw when it is not there.
//
//  Every view here degrades to the SF Symbol the game drew before any art
//  existed. That is not defensive coding for its own sake: it means art can be
//  added one file at a time, and a half-finished set is still a playable game.
//
//  The art is decorative throughout. The prose carries the meaning of a place
//  and the row carries the name of a character, so the images are hidden from
//  VoiceOver rather than given labels that would only repeat adjacent text.
//

import SwiftUI

// MARK: - Location banner

/// The wide painting at the head of a node scene.
struct SRLocationBanner: View {
    let node: SRNode

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        if let art = SRArtCatalog.image(node.art, in: .locations) {
            art
                .resizable()
                .aspectRatio(16.0 / 9.0, contentMode: .fill)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: .CompassRadius.md))
                .overlay(alignment: .bottom) {
                    // A scrim only where the title sits, so the painting is not
                    // dimmed for the sake of text that is drawn outside it.
                    if !reduceTransparency {
                        LinearGradient(
                            colors: [.clear, Color.Compass.surfacePrimary.opacity(0.55)],
                            startPoint: .center, endPoint: .bottom
                        )
                        .clipShape(RoundedRectangle(cornerRadius: .CompassRadius.md))
                    }
                }
                .overlay {
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .stroke(Color.Compass.borderSubtle, lineWidth: 1)
                }
                .compassShadow(.md)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Portrait

/// A character's face, or the symbol that stood in for it.
struct SRPortrait: View {
    let npc: SRNPC
    var diameter: CGFloat = 44

    var body: some View {
        Group {
            if let art = SRArtCatalog.image(npc.art, in: .portraits) {
                art
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: diameter, height: diameter)
                    .clipShape(Circle())
                    .overlay {
                        Circle().stroke(Color.Compass.borderSubtle, lineWidth: 1)
                    }
            } else {
                Image(systemName: npc.icon)
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.terracotta)
                    .frame(width: diameter, height: diameter)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Item icon

struct SRItemIcon: View {
    let item: SRItem
    var side: CGFloat = 32

    var body: some View {
        Group {
            if let art = SRArtCatalog.image(item.art, in: .items) {
                art
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: side, height: side)
            } else {
                Image(systemName: item.icon)
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.gold)
                    .frame(width: side, height: side)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Combat sprite

/// A figure standing on a combat cell. Falls back to the symbol, and in both
/// cases the tint still separates you from what is trying to kill you.
struct SRCombatSprite: View {
    let combatant: SRCombatant
    var side: CGFloat = 26

    var body: some View {
        Group {
            if !combatant.isPlayer,
               let art = SRArtCatalog.image(combatant.art, in: .enemies) {
                art
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: side, height: side)
            } else {
                Image(systemName: combatant.icon)
                    .font(.Compass.bodySmall)
                    .foregroundStyle(combatant.isPlayer
                                     ? Color.Compass.interactivePrimary
                                     : Color.Compass.terracotta)
            }
        }
        .accessibilityHidden(true)
    }
}
