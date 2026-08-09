//
//  ThalassaView.swift
//  SwiftUI2048
//
//  Thalassa — the root screen: title, starter choice, the world, and the way
//  into battles and the party.
//

import SwiftUI

struct ThalassaView: View {

    @State private var game = PKGameLogic()

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            GameBackground()

            if let error = game.contentError {
                contentError(error)
            } else {
                switch game.screen {
                case .title:         titleScreen
                case .chooseStarter: starterScreen
                case .world:         worldScreen
                case .battle:        battleScreen
                case .party:         partyScreen
                case .wiped:         wipedScreen
                }
            }
        }
        .navigationTitle("Thalassa")
        .inlineNavigationTitle()
        .onDisappear { game.save() }
    }

    // MARK: - Title

    private var titleScreen: some View {
        VStack(spacing: .Compass.lg) {
            Spacer()

            Text("Thalassa")
                .font(.Compass.display)
                .foregroundStyle(Color.Compass.textPrimary)
            Text("Tame the beasts of the archipelago")
                .font(.Compass.bodySmall)
                .foregroundStyle(Color.Compass.textSecondary)
                .multilineTextAlignment(.center)

            Spacer()

            if game.hasSave {
                Button {
                    game.continueGame()
                } label: {
                    primaryLabel("Continue")
                }
                .buttonStyle(.plain)
            }

            Button {
                game.recordGameStarted()
                game.newGame()
            } label: {
                if game.hasSave {
                    secondaryLabel("New Run")
                } else {
                    primaryLabel("Begin")
                }
            }
            .buttonStyle(.plain)

            Spacer()
        }
        .padding(.Compass.xl)
    }

    private func primaryLabel(_ text: String) -> some View {
        Text(text)
            .font(.Compass.cardSubtitle)
            .foregroundStyle(Color.Compass.textOnAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, .Compass.md)
            .background(Color.Compass.interactivePrimary,
                        in: RoundedRectangle(cornerRadius: .CompassRadius.md))
    }

    private func secondaryLabel(_ text: String) -> some View {
        Text(text)
            .font(.Compass.cardSubtitle)
            .foregroundStyle(Color.Compass.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, .Compass.md)
            .background(Color.Compass.surfaceElevated,
                        in: RoundedRectangle(cornerRadius: .CompassRadius.md))
            .overlay(RoundedRectangle(cornerRadius: .CompassRadius.md)
                .stroke(Color.Compass.borderDefault, lineWidth: 1))
    }

    // MARK: - Starter

    private var starterScreen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: .Compass.lg) {
                Text("Choose")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                Text("One of them will come with you. The others stay.")
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textSecondary)

                ForEach(game.content?.starters ?? [], id: \.self) { id in
                    if let species = game.content?.species(id) {
                        Button {
                            game.chooseStarter(id)
                        } label: {
                            PKSpeciesCard(species: species, typeChart: game.content?.typeChart)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Choose \(species.name), \(species.types.map(\.displayName).joined(separator: " and ")) type")
                        .accessibilityHint(species.blurb)
                    }
                }
            }
            .padding(.Compass.xl)
        }
    }

    // MARK: - World

    private var worldScreen: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                if let voyage = game.voyage {
                    // The world is a chart being drawn, and drawn on:
                    // see docs/thalassa-voyage.md.
                    PKChartView(game: game, voyage: voyage)

                    if game.isDocked, let island = game.currentIsland {
                        PKIslandView(game: game, island: island)
                            .frame(height: max(320, proxy.size.height * 0.56))
                            .transition(reduceMotion ? .opacity : .move(edge: .bottom))
                    }
                } else {
                    VStack(spacing: .Compass.md) {
                        Image(systemName: "map")
                            .font(.Compass.sectionTitle)
                            .foregroundStyle(Color.Compass.textTertiary)
                        Text("The chart is missing from the content.")
                            .font(.Compass.body)
                            .foregroundStyle(Color.Compass.textSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .animation(reduceMotion ? nil : .Compass.snappy, value: game.isDocked)
        .overlay {
            if game.dialogueRunner.isActive {
                TMDialogueView(runner: game.dialogueRunner,
                               flags: { game.state?.flags ?? [] })
            }
        }
        .overlay(alignment: .top) {
            if !game.log.isEmpty || game.notice != nil {
                VStack(alignment: .leading, spacing: .Compass.xxs) {
                    ForEach(Array(displayLines.enumerated()), id: \.offset) { index, line in
                        Text(line)
                            .font(.Compass.caption)
                            .foregroundStyle(Color.Compass.textPrimary
                                .opacity(index == displayLines.count - 1 ? 1 : 0.55))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.Compass.md)
                .background(Color.Compass.surfaceElevated.opacity(0.92),
                            in: RoundedRectangle(cornerRadius: .CompassRadius.md))
                .overlay(RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .stroke(Color.Compass.borderSubtle, lineWidth: 1))
                .padding(.Compass.md)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Log: \(displayLines.joined(separator: ". "))")
            }
        }
        .animation(reduceMotion ? nil : .Compass.snappy, value: game.log)
    }

    private var displayLines: [String] {
        var lines = Array(game.log.suffix(3))
        if let notice = game.notice, !lines.contains(notice) { lines.append(notice) }
        return lines
    }

    // MARK: - Battle

    @ViewBuilder
    private var battleScreen: some View {
        if let battle = game.battle {
            PKBattleView(game: game, battle: battle)
        }
    }

    private var partyScreen: some View {
        PKPartyView(game: game)
    }

    // MARK: - Wipe

    private var wipedScreen: some View {
        VStack(spacing: .Compass.lg) {
            Spacer()
            Image(systemName: "moon.zzz")
                .font(.Compass.display)
                .foregroundStyle(Color.Compass.textTertiary)
            Text("Everyone is down")
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("Somebody carried you back to the harbour. Nothing is lost but the afternoon.")
                .font(.Compass.bodySmall)
                .foregroundStyle(Color.Compass.textSecondary)
                .multilineTextAlignment(.center)
            Spacer()
            Button { game.recoverFromWipe() } label: { primaryLabel("Get up") }
                .buttonStyle(.plain)
            Spacer()
        }
        .padding(.Compass.xl)
    }

    private func contentError(_ message: String) -> some View {
        VStack(spacing: .Compass.md) {
            Image(systemName: "exclamationmark.triangle")
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.statusWarning)
            Text(message)
                .font(.Compass.bodySmall)
                .foregroundStyle(Color.Compass.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.Compass.xl)
    }
}

// MARK: - Notice banner

struct PKNoticeBanner: View {
    let text: String
    let dismiss: () -> Void

    var body: some View {
        Button(action: dismiss) {
            Text(text)
                .font(.Compass.bodySmall)
                .foregroundStyle(Color.Compass.textPrimary)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.Compass.md)
                .background(Color.Compass.surfaceElevated,
                            in: RoundedRectangle(cornerRadius: .CompassRadius.md))
                .overlay(RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .stroke(Color.Compass.borderDefault, lineWidth: 1))
                .compassShadow(.md)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Dismiss")
    }
}

// MARK: - Species card

struct PKSpeciesCard: View {
    let species: PKSpecies
    let typeChart: PKTypeChart?

    var body: some View {
        HStack(spacing: .Compass.md) {
            PKCreaturePortrait(art: species.art, side: 56)

            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text(species.name)
                    .font(.Compass.cardSubtitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                HStack(spacing: .Compass.xs) {
                    ForEach(species.types) { type in
                        PKTypeBadge(type: type)
                    }
                }
                Text(species.blurb)
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textSecondary)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
        }
        .padding(.Compass.md)
        .background(Color.Compass.surfaceElevated,
                    in: RoundedRectangle(cornerRadius: .CompassRadius.md))
        .overlay(RoundedRectangle(cornerRadius: .CompassRadius.md)
            .stroke(Color.Compass.borderDefault, lineWidth: 1))
    }
}

/// A type always carries its glyph and its name, never only its colour.
struct PKTypeBadge: View {
    let type: PKType

    var body: some View {
        HStack(spacing: .Compass.xxs) {
            Image(systemName: type.icon)
                .font(.Compass.tag)
            Text(type.displayName)
                .compassTag()
        }
        .foregroundStyle(PKTypePalette.colour(for: type))
        .padding(.horizontal, .Compass.sm)
        .padding(.vertical, .Compass.xxs)
        .background(PKTypePalette.colour(for: type).opacity(0.12),
                    in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(type.displayName) type")
    }
}

enum PKTypePalette {
    static func colour(for type: PKType) -> Color {
        switch type {
        case .sea:   return Color.Compass.aegean
        case .stone: return Color.Compass.navyMid
        case .grove: return Color.Compass.olive
        case .ember: return Color.Compass.terracotta
        case .wind:  return Color.Compass.aegeanLight
        case .salt:  return Color.Compass.plum
        }
    }
}

/// A creature's picture, or a typed placeholder when the art is not there yet.
struct PKCreaturePortrait: View {
    let art: String?
    var side: CGFloat = 64

    var body: some View {
        Group {
            if let art, let image = TMImageLoader.cgImage(named: art, subdirectory: "Art/creatures") {
                Image(decorative: image, scale: 1)
                    .interpolation(.none)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: side, height: side)
            } else {
                RoundedRectangle(cornerRadius: .CompassRadius.sm)
                    .fill(Color.Compass.surfaceSecondary)
                    .frame(width: side, height: side)
                    .overlay {
                        Image(systemName: "pawprint.fill")
                            .font(.system(size: side * 0.4))
                            .foregroundStyle(Color.Compass.textTertiary)
                    }
            }
        }
        .accessibilityHidden(true)
    }
}
