//
//  SKBoardView.swift
//  SwiftUI2048
//
//  Sokoban — the warehouse floor.
//
//  Three ways in, because no single one suits everybody: swipe anywhere on the
//  board, tap a floor square to walk there without pushing, or use the pad.
//  The pad is not a fallback — it is the only one that works reliably under
//  VoiceOver and Voice Control, so it is a first-class control rather than
//  something tucked away.
//
//  Squares are drawn in one Canvas with a grid of invisible buttons over it, so
//  every square can still be read out and tapped by name.
//

import SwiftUI

struct SKBoardView: View {

    @Bindable var game: SKGameLogic
    let onExit: () -> Void

    @ScaledMetric(relativeTo: .caption) private var minimumCell: CGFloat = 26
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var level: SKLevel { game.level }

    var body: some View {
        VStack(spacing: CGFloat.Compass.md) {
            headerBar

            GeometryReader { geometry in
                let cell = cellSide(fitting: geometry.size)
                board(cell)
                    .frame(width: cell * CGFloat(level.width),
                           height: cell * CGFloat(level.height))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            footer
        }
        .padding(CGFloat.Compass.base)
        .hidingTabBar()
        .overlay { if game.isSolved { solvedOverlay } }
    }

    private func cellSide(fitting size: CGSize) -> CGFloat {
        let byWidth = size.width / CGFloat(level.width)
        let byHeight = size.height / CGFloat(level.height)
        return max(min(byWidth, byHeight), minimumCell)
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack {
            Button(action: onExit) {
                Label("Levels", systemImage: "chevron.left")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textLink)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back to the level list")

            Spacer()

            Text("\(game.cratesHome) / \(game.crateCount) home")
                .font(.Compass.captionStrong)
                .foregroundStyle(Color.Compass.textSecondary)
                .accessibilityAddTraits(.updatesFrequently)

            Text("· \(game.pushes) pushes")
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textTertiary)
                .accessibilityLabel("\(game.pushes) pushes, \(game.moves) moves")
        }
    }

    // MARK: - Board

    private func board(_ cell: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in draw(in: &context, cell: cell) }
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                ForEach(0..<level.height, id: \.self) { y in
                    HStack(spacing: 0) {
                        ForEach(0..<level.width, id: \.self) { x in
                            squareButton(SKPoint(x: x, y: y), cell: cell)
                        }
                    }
                }
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 18)
                .onEnded { value in
                    // Whichever way the swipe went furthest.
                    let dx = value.translation.width
                    let dy = value.translation.height
                    if abs(dx) > abs(dy) {
                        game.move(dx > 0 ? .right : .left)
                    } else {
                        game.move(dy > 0 ? .down : .up)
                    }
                }
        )
    }

    private func squareButton(_ point: SKPoint, cell: CGFloat) -> some View {
        Button {
            game.walk(to: point)
        } label: {
            Color.clear.frame(width: cell, height: cell).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Row \(point.y + 1), column \(point.x + 1)")
        .accessibilityValue(describe(point))
        .accessibilityHint(level.isWalkable(point) && !game.crate(at: point)
                           ? "Walks here without pushing" : "")
    }

    private func describe(_ point: SKPoint) -> String {
        if game.isPlayer(at: point) {
            return level.goals.contains(point) ? "You, on a marked square" : "You"
        }
        if game.crate(at: point) {
            if level.goals.contains(point) { return "Crate, home" }
            return game.stuckCrates.contains(point) ? "Crate, stuck" : "Crate"
        }
        switch level.tile(at: point) {
        case .wall:  return "Wall"
        case .goal:  return "Marked square"
        case .floor: return "Floor"
        }
    }

    private func draw(in context: inout GraphicsContext, cell: CGFloat) {
        let stuck = game.stuckCrates

        for y in 0..<level.height {
            for x in 0..<level.width {
                let point = SKPoint(x: x, y: y)
                let rect = CGRect(x: CGFloat(x) * cell, y: CGFloat(y) * cell,
                                  width: cell, height: cell)

                switch level.tile(at: point) {
                case .wall:
                    context.fill(Path(rect.insetBy(dx: 0.5, dy: 0.5)),
                                 with: .color(Color.Compass.navy))
                case .floor:
                    context.fill(Path(rect), with: .color(Color.Compass.surfaceSecondary))
                case .goal:
                    context.fill(Path(rect), with: .color(Color.Compass.surfaceSecondary))
                    // A marked square is a ring, so it stays visible under a crate.
                    let ring = rect.insetBy(dx: cell * 0.32, dy: cell * 0.32)
                    context.stroke(Path(ellipseIn: ring),
                                   with: .color(Color.Compass.gold), lineWidth: 2)
                }
            }
        }

        for crate in game.state.crates {
            let rect = CGRect(x: CGFloat(crate.x) * cell, y: CGFloat(crate.y) * cell,
                              width: cell, height: cell).insetBy(dx: cell * 0.12, dy: cell * 0.12)
            let home = level.goals.contains(crate)
            context.fill(Path(roundedRect: rect, cornerRadius: cell * 0.14),
                         with: .color(home ? Color.Compass.olive : Color.Compass.terracotta))
            // Home and stuck each get a glyph — neither is signalled by colour.
            if home || stuck.contains(crate) {
                var glyph = context.resolve(Image(systemName: home ? "checkmark" : "xmark"))
                glyph.shading = .color(.white)
                let side = cell * 0.34
                context.draw(glyph, in: CGRect(x: rect.midX - side / 2, y: rect.midY - side / 2,
                                               width: side, height: side))
            }
        }

        let player = game.state.player
        let disc = CGRect(x: CGFloat(player.x) * cell, y: CGFloat(player.y) * cell,
                          width: cell, height: cell).insetBy(dx: cell * 0.18, dy: cell * 0.18)
        context.fill(Path(ellipseIn: disc), with: .color(Color.Compass.aegean))
        var figure = context.resolve(Image(systemName: "figure.walk"))
        figure.shading = .color(.white)
        let side = cell * 0.4
        context.draw(figure, in: CGRect(x: disc.midX - side / 2, y: disc.midY - side / 2,
                                        width: side, height: side))
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: CGFloat.Compass.sm) {
            if game.isStuck {
                Label("A crate is wedged in a corner. Undo, or start again.",
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.statusWarning)
                    .accessibilityAddTraits(.updatesFrequently)
            } else {
                Label("Swipe to step, or tap a square to walk there.",
                      systemImage: "hand.draw")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textTertiary)
            }

            pad

            HStack(spacing: CGFloat.Compass.sm) {
                action("Undo", icon: "arrow.uturn.backward", enabled: game.canUndo) {
                    game.undo()
                }
                action("Restart", icon: "arrow.counterclockwise") { game.restart() }
            }
        }
    }

    /// The only input that works under VoiceOver and Voice Control, so it is
    /// always on screen rather than hidden behind a setting.
    private var pad: some View {
        VStack(spacing: CGFloat.Compass.xs) {
            padButton(.up)
            HStack(spacing: CGFloat.Compass.xs) {
                padButton(.left)
                padButton(.down)
                padButton(.right)
            }
        }
    }

    private func padButton(_ direction: SKDirection) -> some View {
        Button {
            game.move(direction)
        } label: {
            Image(systemName: direction.icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color.Compass.textPrimary)
                .frame(width: 62, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                        .fill(Color.Compass.interactiveSecondary.opacity(0.25))
                )
        }
        .buttonStyle(.plain)
        .disabled(game.isSolved)
        .accessibilityLabel("Step \(direction.displayName.lowercased())")
    }

    private func action(_ title: String, icon: String, enabled: Bool = true,
                        perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Label(title, systemImage: icon)
                .font(.Compass.captionStrong)
                .foregroundStyle(Color.Compass.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, CGFloat.Compass.sm)
                .background(
                    RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                        .fill(Color.Compass.interactiveSecondary.opacity(0.25))
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
        .accessibilityLabel(title)
    }

    // MARK: - Solved

    private var solvedOverlay: some View {
        let matched = game.pushes <= level.minimumPushes
        return ZStack {
            Color.Compass.navyDeep.opacity(0.85).ignoresSafeArea()
            VStack(spacing: CGFloat.Compass.base) {
                Image(systemName: "shippingbox.fill")
                    .font(.system(size: 46))
                    .foregroundStyle(Color.Compass.gold)
                Text("Every crate home")
                    .font(.Compass.heroTitle)
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Text(matched
                     ? "\(game.pushes) pushes — the shortest there is."
                     : "\(game.pushes) pushes. It can be done in \(level.minimumPushes).")
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.skyPale)
                    .multilineTextAlignment(.center)
                HStack(spacing: CGFloat.Compass.md) {
                    Button(action: onExit) {
                        Text("Levels")
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.textPrimary)
                            .padding(.horizontal, CGFloat.Compass.xl)
                            .padding(.vertical, CGFloat.Compass.md)
                            .background(Capsule().fill(Color.Compass.surfaceElevated))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Back to the level list")

                    Button { game.restart() } label: {
                        Text("Again")
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.textOnGold)
                            .padding(.horizontal, CGFloat.Compass.xl)
                            .padding(.vertical, CGFloat.Compass.md)
                            .background(Capsule().fill(Color.Compass.gold))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Play this level again")
                }
            }
            .padding(CGFloat.Compass.xxl)
        }
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96)))
        .animation(reduceMotion ? nil : .Compass.standard, value: game.isSolved)
    }
}
