//
//  SunstoneView.swift
//  SwiftUI2048
//
//  Sunstone — root screen, the world with its ability bar, and the ending.
//

import SwiftUI

struct SunstoneView: View {

    @State private var game = GSGameLogic()
    @State private var tileset: TMTileset? = TMTileset(name: "sunstone_tiles")
    @State private var sprites: TMSpriteAtlas? = TMSpriteAtlas(name: "sunstone_sprites")

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            GameBackground()

            if let error = game.contentError {
                message(icon: "exclamationmark.triangle", text: error)
            } else {
                switch game.screen {
                case .title:            titleScreen
                case .world:            worldScreen
                case .battle:           battleScreen
                case .party:            GSPartyView(game: game)
                case .ending(let id):   endingScreen(id)
                }
            }
        }
        .navigationTitle("Sunstone")
        .inlineNavigationTitle()
        .onDisappear { game.save() }
    }

    // MARK: - Title

    private var titleScreen: some View {
        VStack(spacing: .Compass.lg) {
            Spacer()
            Text("Sunstone")
                .font(.Compass.display)
                .foregroundStyle(Color.Compass.textPrimary)
            Text("Bend the elements, open the way")
                .font(.Compass.bodySmall)
                .foregroundStyle(Color.Compass.textSecondary)
            Spacer()

            if game.hasSave {
                Button { game.continueGame() } label: { primary("Continue") }
                    .buttonStyle(.plain)
            }
            Button {
                game.recordGameStarted()
                game.newGame()
            } label: {
                if game.hasSave { secondary("New Run") } else { primary("Begin") }
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .padding(.Compass.xl)
    }

    // MARK: - World

    private var worldScreen: some View {
        VStack(spacing: 0) {
            if let world = game.world {
                // Golden Sun's grammar: three-quarter top-down on square
                // tiles, the camera following the walker. See
                // docs/sunstone-golden-sun.md.
                GeometryReader { proxy in
                    TilemapCanvasView(world: world, tileset: tileset, sprites: sprites,
                                      actorName: "hero",
                                      tileSide: tileSide(for: proxy.size))
                }
                GSWorldControls(game: game, world: world)
            } else {
                message(icon: "map", text: "No maps are bundled.")
            }
        }
        .overlay {
            if game.dialogueRunner.isActive {
                TMDialogueView(runner: game.dialogueRunner,
                               flags: { game.state?.flags ?? [] })
            }
        }
        .overlay(alignment: .top) {
            // The world's murmur: said, read, and gone. A log that stays on
            // screen stops being atmosphere and starts being a wall.
            TMLogBanner(lines: displayLines)
        }
    }

    /// The last two log lines, with any legacy notice folded in.
    private var displayLines: [String] {
        var lines = Array(game.log.suffix(2))
        if let notice = game.notice, !lines.contains(notice) { lines.append(notice) }
        return lines
    }

    /// Golden Sun showed about fifteen tiles across a handheld screen. Ours
    /// is a phone held upright, so the width is the constraint: eleven tiles
    /// across keeps a character legible without pressing the camera into
    /// their face. Snapped to a whole multiple of the 32px source, because a
    /// fractional scale is what turns pixel art to mush.
    private func tileSide(for size: CGSize) -> CGFloat {
        let target = size.width / 11
        return max(32, (target / 16).rounded(.down) * 16)
    }

    @ViewBuilder
    private var battleScreen: some View {
        if let battle = game.battle {
            GSBattleView(game: game, battle: battle)
        }
    }

    // MARK: - Ending

    private func endingScreen(_ id: String) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: .Compass.lg) {
                if let ending = game.ending(id) {
                    Text("The end").compassEyebrow()
                    Text(ending.title)
                        .font(.Compass.sectionTitle)
                        .foregroundStyle(Color.Compass.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(ending.text)
                        .font(.Compass.body)
                        .foregroundStyle(Color.Compass.textSecondary)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button { game.show(.world) } label: { primary("Look around") }
                    .buttonStyle(.plain)
            }
            .padding(.Compass.xl)
        }
    }

    // MARK: - Bits

    private func primary(_ text: String) -> some View {
        Text(text)
            .font(.Compass.cardSubtitle)
            .foregroundStyle(Color.Compass.textOnAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, .Compass.md)
            .background(Color.Compass.interactivePrimary,
                        in: RoundedRectangle(cornerRadius: .CompassRadius.md))
    }

    private func secondary(_ text: String) -> some View {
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

    private func message(icon: String, text: String) -> some View {
        VStack(spacing: .Compass.md) {
            Image(systemName: icon)
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textTertiary)
            Text(text)
                .font(.Compass.bodySmall)
                .foregroundStyle(Color.Compass.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.Compass.xl)
        .frame(maxHeight: .infinity)
    }
}

// MARK: - World controls

struct GSWorldControls: View {

    let game: GSGameLogic
    let world: TMWorld

    @State private var held: GridDirection?

    var body: some View {
        VStack(spacing: .Compass.sm) {
            abilityBar

            HStack(alignment: .center, spacing: .Compass.lg) {
                dpad
                Spacer(minLength: 0)
                VStack(spacing: .Compass.sm) {
                    Button {
                        Haptics.impact(.medium)
                        game.look()
                    } label: { action("Look", icon: "hand.tap") }
                    .buttonStyle(.plain)

                    Button { game.show(.party) } label: { action("Party", icon: "person.3") }
                        .buttonStyle(.plain)
                }
            }
        }
        .padding(.Compass.base)
        .background(Color.Compass.surfaceElevated)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.Compass.borderSubtle).frame(height: 1)
        }
        .background {
            TimelineView(.animation(paused: held == nil)) { _ in
                Color.clear.onChange(of: world.isStepping) { _, stepping in
                    if !stepping {
                        game.didFinishStep()
                        if let held { world.walk(held) }
                    }
                }
            }
        }
    }

    /// Only abilities the player actually has are shown. An ability they cannot
    /// use yet is advertised by the world instead — objects say what they answer
    /// to — which keeps the bar honest and the world informative.
    private var abilityBar: some View {
        HStack(spacing: .Compass.sm) {
            if game.abilities.isEmpty {
                Text("No abilities yet")
                    .compassTag()
                    .foregroundStyle(Color.Compass.textTertiary)
            }
            ForEach(game.abilities) { ability in
                Button {
                    game.use(ability)
                    if game.solvedSomething { Haptics.impact(.medium) }
                } label: {
                    HStack(spacing: .Compass.xxs) {
                        Image(systemName: ability.icon)
                            .font(.Compass.tag)
                        Text(ability.displayName)
                            .compassTag()
                    }
                    .foregroundStyle(Color.Compass.textPrimary)
                    .padding(.horizontal, .Compass.sm)
                    .padding(.vertical, .Compass.xs)
                    .background(Color.Compass.surfaceSecondary, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Use \(ability.displayName)")
                .accessibilityHint(hint(for: ability))
            }
            Spacer(minLength: 0)
        }
    }

    private func hint(for ability: GSAbility) -> String {
        guard let object = world.map.object(at: world.facedPoint) else {
            return "Nothing ahead to use it on"
        }
        return "On the \(object.kind) ahead"
    }

    private var dpad: some View {
        VStack(spacing: .Compass.xxs) {
            pad(.up, "chevron.up", "north")
            HStack(spacing: .Compass.xxs) {
                pad(.left, "chevron.left", "west")
                Color.clear.frame(width: 44, height: 44)
                pad(.right, "chevron.right", "east")
            }
            pad(.down, "chevron.down", "south")
        }
    }

    private func pad(_ direction: GridDirection, _ icon: String, _ name: String) -> some View {
        let blocked = !world.canEnter(world.position.stepped(direction))
        return Button {
            if world.walk(direction) { Haptics.impact(.light) }
        } label: {
            Image(systemName: icon)
                .font(.Compass.cardSubtitle)
                .foregroundStyle(blocked ? Color.Compass.textDisabled : Color.Compass.textPrimary)
                .frame(width: 44, height: 44)
                .background(Color.Compass.surfaceSecondary,
                            in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Walk \(name)")
        .accessibilityValue(blocked ? "Blocked" : "Clear")
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in held = direction }
                .onEnded { _ in held = nil }
        )
    }

    private func action(_ title: String, icon: String) -> some View {
        HStack(spacing: .Compass.xs) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.Compass.captionStrong)
        .foregroundStyle(Color.Compass.textPrimary)
        .padding(.horizontal, .Compass.base)
        .padding(.vertical, .Compass.sm)
        .background(Color.Compass.surfaceSecondary,
                    in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
    }
}
