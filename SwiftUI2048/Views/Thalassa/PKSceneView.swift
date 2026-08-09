//
//  PKSceneView.swift
//  SwiftUI2048
//
//  Thalassa — a painted scene you stand in.
//
//  The painting fills the screen height and pans under the finger, the
//  Broken Sword grammar; everything touchable is a hotspot dot anchored to a
//  point on the painting, and one tap does the obvious thing — the Return to
//  Monkey Island rule. There are no verbs and no menus, only the place.
//

import SwiftUI

struct PKSceneView: View {

    let game: PKGameLogic
    let island: PKIsland
    let scene: PKScene

    /// Horizontal pan of the painting, in points, non-positive.
    @State private var pan: CGFloat = 0
    @State private var panAtDragStart: CGFloat?
    @State private var centredScene: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let imageHeight = proxy.size.height
            let imageWidth = imageHeight * 16 / 9
            let minPan = min(0, proxy.size.width - imageWidth)
            // A painting narrower than the view (a wide Mac window) is
            // centred rather than pinned to the leading edge.
            let clamped = imageWidth < proxy.size.width
                ? (proxy.size.width - imageWidth) / 2
                : min(0, max(minPan, pan))

            ZStack(alignment: .topLeading) {
                painting
                    .frame(width: imageWidth, height: imageHeight)
                    .offset(x: clamped)
                    .accessibilityHidden(true)

                ForEach(scene.hotspots) { spot in
                    hotspotDot(spot)
                        .position(x: spot.x * imageWidth + clamped,
                                  y: spot.y * imageHeight)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { value in
                        if panAtDragStart == nil { panAtDragStart = pan }
                        pan = (panAtDragStart ?? 0) + value.translation.width
                    }
                    .onEnded { _ in
                        panAtDragStart = nil
                        pan = min(0, max(minPan, pan))
                    }
            )
            .onAppear { centreIfNeeded(viewWidth: proxy.size.width, imageWidth: imageWidth) }
            .onChange(of: scene.id) {
                centredScene = nil
                centreIfNeeded(viewWidth: proxy.size.width, imageWidth: imageWidth)
            }
            // The painting is wider than the screen, and a drag gesture is
            // not reachable by VoiceOver or Switch Control. This is how those
            // players walk the scene.
            .accessibilityScrollAction { edge in
                let page = proxy.size.width * 0.7
                switch edge {
                case .leading:  pan = min(0, max(minPan, pan + page))
                case .trailing: pan = min(0, max(minPan, pan - page))
                default: break
                }
            }
        }
        .background(Color.Compass.navyDeep)
        .overlay(alignment: .bottom) { bottomStrip }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(island.name), \(scene.name)")
    }

    /// A fresh scene opens centred on where its hotspots live — the painting
    /// leads the eye to the town, not to open water. After that the pan is
    /// the player's.
    private func centreIfNeeded(viewWidth: CGFloat, imageWidth: CGFloat) {
        guard centredScene != scene.id else { return }
        centredScene = scene.id
        let focusX: CGFloat
        if scene.hotspots.isEmpty {
            focusX = 0.5
        } else {
            focusX = scene.hotspots.map { CGFloat($0.x) }.reduce(0, +)
                     / CGFloat(scene.hotspots.count)
        }
        let minPan = min(0, viewWidth - imageWidth)
        pan = min(0, max(minPan, viewWidth / 2 - focusX * imageWidth))
    }

    private var painting: some View {
        Group {
            if let image = TMImageLoader.cgImage(named: scene.art, subdirectory: "Art/backdrops")
                ?? TMImageLoader.cgImage(named: scene.art, subdirectory: "Art/islands") {
                Image(decorative: image, scale: 1)
                    .resizable()
            } else {
                LinearGradient(colors: [Color.Compass.aegean, Color.Compass.navy],
                               startPoint: .top, endPoint: .bottom)
            }
        }
    }

    // MARK: - Hotspots

    /// Every kind carries a glyph as well as its glow — never colour alone.
    private func glyph(for spot: PKHotspot) -> String {
        switch spot.kind {
        case .person:  return "person.fill"
        case .ground:  return "pawprint.fill"
        case .shop:    return "bag.fill"
        case .heal:    return "moon.zzz.fill"
        case .passage: return "arrow.right"
        case .sail:    return "sailboat.fill"
        case .look:    return "eye"
        case .find:    return "sparkle"
        }
    }

    private func labelText(for spot: PKHotspot) -> String? {
        if let label = spot.label { return label }
        if spot.kind == .person,
           let resident = island.residents.first(where: { $0.id == spot.person }) {
            return resident.name
        }
        // Looks and finds stay unlabelled: noticing them is the game.
        return nil
    }

    private func isSpent(_ spot: PKHotspot) -> Bool {
        guard spot.kind == .find else { return false }
        let key = "found_\(island.id)_\(scene.id)_\(spot.id)"
        return game.state?.flags.contains(key) ?? false
    }

    private func hotspotDot(_ spot: PKHotspot) -> some View {
        let spent = isSpent(spot)
        return Button {
            Haptics.impact(.light)
            game.activate(spot)
        } label: {
            VStack(spacing: .Compass.xxs) {
                ZStack {
                    Circle()
                        .fill(Color.Compass.aegeanGlow.opacity(spent ? 0.12 : 0.30))
                        .frame(width: 30, height: 30)
                    Circle()
                        .fill(Color.Compass.surfaceElevated.opacity(spent ? 0.55 : 0.95))
                        .frame(width: 22, height: 22)
                        .overlay(Circle().stroke(Color.Compass.aegeanGlow.opacity(spent ? 0.3 : 0.9),
                                                 lineWidth: 1))
                    Image(systemName: glyph(for: spot))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(spent ? Color.Compass.textTertiary
                                               : Color.Compass.textPrimary)
                }
                .compassShadow(.sm)

                if let text = labelText(for: spot) {
                    Text(text)
                        .font(.Compass.tag)
                        .foregroundStyle(Color.Compass.textOnAccent)
                        .padding(.horizontal, .Compass.xs)
                        .padding(.vertical, 2)
                        .background(Color.Compass.navyDeep.opacity(0.65), in: Capsule())
                }
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText(for: spot))
    }

    private func accessibilityText(for spot: PKHotspot) -> String {
        let name = labelText(for: spot) ?? spot.id.replacingOccurrences(of: "_", with: " ")
        switch spot.kind {
        case .person:  return "Talk to \(name)"
        case .ground:  return "Hunt here"
        case .shop:    return "\(name), trade"
        case .heal:    return "\(name), rest the party"
        case .passage: return "Go to \(name)"
        case .sail:    return "Return to the chart"
        case .look:    return "Look at \(name)"
        case .find:    return isSpent(spot) ? "\(name), already searched" : "Search \(name)"
        }
    }

    // MARK: - Bottom strip

    private var bottomStrip: some View {
        HStack(spacing: .Compass.md) {
            VStack(alignment: .leading, spacing: 0) {
                Text(island.name)
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textOnAccent)
                Text(scene.name)
                    .font(.Compass.tag)
                    .foregroundStyle(Color.Compass.textOnAccent.opacity(0.7))
            }
            Spacer(minLength: 0)

            stripButton("The Chart", icon: "map") { game.showChart() }
            stripButton("Party", icon: "list.bullet") { game.show(.party) }
        }
        .padding(.horizontal, .Compass.base)
        .padding(.vertical, .Compass.sm)
        .background(Color.Compass.navyDeep.opacity(0.80))
    }

    private func stripButton(_ title: String, icon: String,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: .Compass.xs) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.Compass.captionStrong)
            .foregroundStyle(Color.Compass.textOnAccent)
            .padding(.horizontal, .Compass.md)
            .padding(.vertical, .Compass.sm)
            .background(Color.Compass.textOnAccent.opacity(0.14),
                        in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - The person card

/// One resident, one card: talk, and — if they are the local captain and
/// still unbeaten — the challenge.
struct PKPersonCard: View {

    let game: PKGameLogic
    let island: PKIsland
    let resident: PKResident

    private var captain: PKTrainer? {
        guard let id = island.captain, let trainer = game.content?.trainer(id),
              trainer.name == resident.name || isCaptainResident else { return nil }
        return trainer
    }

    /// The captain hotspot points at the resident who is the captain; ids
    /// differ between trainers (t_kid) and residents (zoe), so match names.
    private var isCaptainResident: Bool {
        guard let id = island.captain, let trainer = game.content?.trainer(id) else { return false }
        return trainer.name.localizedCaseInsensitiveContains(resident.name)
            || resident.name.localizedCaseInsensitiveContains(trainer.name)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: .Compass.md) {
            Text(resident.name)
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            if let trainer = captain {
                let beaten = game.state?.flags.contains(trainer.flag) ?? false
                Text(beaten ? "Their water is on your chart." : trainer.blurb)
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                game.sceneSheet = nil
                game.talk(to: resident)
            } label: {
                cardAction("Talk", icon: "bubble.left.fill", prominent: true)
            }
            .buttonStyle(.plain)

            if let trainer = captain,
               !(game.state?.flags.contains(trainer.flag) ?? false) {
                Button {
                    game.sceneSheet = nil
                    game.challengeCaptain()
                } label: {
                    cardAction("Challenge", icon: "flag.checkered", prominent: false)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.Compass.base)
    }

    private func cardAction(_ title: String, icon: String, prominent: Bool) -> some View {
        HStack(spacing: .Compass.xs) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.Compass.captionStrong)
        .foregroundStyle(prominent ? Color.Compass.textOnAccent : Color.Compass.textPrimary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, .Compass.md)
        .background(prominent ? Color.Compass.interactivePrimary : Color.Compass.surfaceSecondary,
                    in: RoundedRectangle(cornerRadius: .CompassRadius.md))
    }
}

// MARK: - The trade sheet

struct PKTradeSheet: View {

    let game: PKGameLogic
    let island: PKIsland

    var body: some View {
        VStack(alignment: .leading, spacing: .Compass.md) {
            HStack {
                Text("Trade")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                HStack(spacing: .Compass.xxs) {
                    Image(systemName: "circle.hexagongrid.fill")
                        .font(.Compass.tag)
                        .accessibilityHidden(true)
                    Text("\(game.state?.coin ?? 0)")
                        .font(.Compass.captionStrong)
                }
                .foregroundStyle(Color.Compass.gold)
                .accessibilityLabel("\(game.state?.coin ?? 0) coin")
            }

            ForEach(island.shop, id: \.self) { itemID in
                if let item = game.content?.item(itemID) {
                    let owned = game.state?.itemCount(item.id) ?? 0
                    let affordable = (game.state?.coin ?? 0) >= item.price

                    HStack(spacing: .Compass.md) {
                        Image(systemName: item.icon)
                            .font(.Compass.bodySmall)
                            .foregroundStyle(Color.Compass.terracotta)
                            .frame(width: 28)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: .Compass.xxs) {
                            Text("\(item.name)  ·  \(owned) held")
                                .font(.Compass.bodySmall)
                                .foregroundStyle(Color.Compass.textPrimary)
                            Text(item.blurb)
                                .font(.Compass.caption)
                                .foregroundStyle(Color.Compass.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Button {
                            game.buy(item)
                        } label: {
                            Text("\(item.price)")
                                .font(.Compass.captionStrong)
                                .foregroundStyle(affordable ? Color.Compass.textOnGold
                                                            : Color.Compass.textDisabled)
                                .padding(.horizontal, .Compass.base)
                                .padding(.vertical, .Compass.sm)
                                .background(affordable ? Color.Compass.gold
                                                       : Color.Compass.interactiveDisabled,
                                            in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(!affordable)
                        .accessibilityLabel("Buy \(item.name) for \(item.price) coin")
                        .accessibilityHint(affordable ? "" : "Not enough coin")
                    }
                    .padding(.Compass.md)
                    .background(Color.Compass.surfaceElevated,
                                in: RoundedRectangle(cornerRadius: .CompassRadius.md))
                }
            }
        }
        .padding(.Compass.base)
    }
}

// MARK: - The steer choice

/// What Fallout's travel screen understood: show the danger, then offer the
/// out. The check is knowledge, not a gamble — the card says whether the
/// lead can outrun it before the choice is made.
struct PKSteerCard: View {

    let game: PKGameLogic

    var body: some View {
        if let pending = game.pendingEncounter,
           let species = game.content?.species(pending.creature.species) {
            VStack(spacing: .Compass.md) {
                Text(pending.special ? (game.content?.chart?.sea?.paleOne.title ?? "Something")
                                     : "\(species.name), level \(pending.creature.level)")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                Text(game.content?.chart?.sea?.steerShow
                     ?? "Something is coming toward the boat.")
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: .Compass.xxs) {
                    Image(systemName: game.steerLooksGood ? "hare.fill" : "tortoise.fill")
                        .font(.Compass.tag)
                        .accessibilityHidden(true)
                    Text(game.steerLooksGood ? "Your lead is faster"
                                             : "It is faster than your lead")
                        .font(.Compass.caption)
                }
                .foregroundStyle(game.steerLooksGood ? Color.Compass.statusSuccess
                                                     : Color.Compass.statusWarning)

                HStack(spacing: .Compass.md) {
                    Button {
                        Haptics.impact(.medium)
                        game.meetEncounter()
                    } label: {
                        Text("Meet it")
                            .font(.Compass.captionStrong)
                            .foregroundStyle(Color.Compass.textOnAccent)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, .Compass.md)
                            .background(Color.Compass.interactivePrimary,
                                        in: RoundedRectangle(cornerRadius: .CompassRadius.md))
                    }
                    .buttonStyle(.plain)

                    Button {
                        Haptics.impact(.light)
                        game.steerAway()
                    } label: {
                        Text("Steer wide")
                            .font(.Compass.captionStrong)
                            .foregroundStyle(Color.Compass.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, .Compass.md)
                            .background(Color.Compass.surfaceSecondary,
                                        in: RoundedRectangle(cornerRadius: .CompassRadius.md))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.Compass.base)
            .frame(maxWidth: 320)
            .background(Color.Compass.surfaceElevated,
                        in: RoundedRectangle(cornerRadius: .CompassRadius.lg))
            .overlay(RoundedRectangle(cornerRadius: .CompassRadius.lg)
                .stroke(Color.Compass.borderDefault, lineWidth: 1))
            .compassShadow(.lg)
        }
    }
}
