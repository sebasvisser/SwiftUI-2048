//
//  PKIslandView.swift
//  SwiftUI2048
//
//  Thalassa — an island, docked at.
//
//  A full screen, the way 80 Days does a city: the painting carries the top
//  of the page with the island's name set into it, everything you can do
//  lists below, and one bar at the bottom leads back to the chart. One place
//  at a time, whole screen each — never a corridor between two contexts.
//

import SwiftUI

struct PKIslandView: View {

    let game: PKGameLogic
    let island: PKIsland
    /// Height of the painting header, chosen by the parent from the screen.
    var vistaHeight: CGFloat = 260

    var body: some View {
        VStack(spacing: 0) {
            vista

            // Plain when the page fits, scrolling when it overflows. The
            // fitting branch is also what lets ImageRenderer see the page —
            // scroll containers render blank there, and a review artifact
            // that shows an empty island reviews nothing.
            ViewThatFits(in: .vertical) {
                pageContent
                ScrollView { pageContent }
            }
            .frame(maxHeight: .infinity, alignment: .top)

            actionBar
        }
        .background(Color.Compass.surfacePrimary)
    }

    private var pageContent: some View {
        VStack(alignment: .leading, spacing: .Compass.lg) {
            captainSection
            residentsSection
            groundSection
            shopSection
        }
        .padding(.Compass.base)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Vista

    /// The island's painting; until it exists, its colours. The name and the
    /// island's one line live on the painting, not beside it.
    private var vista: some View {
        ZStack(alignment: .bottomLeading) {
            Group {
                if let art = island.art,
                   let image = TMImageLoader.cgImage(named: art, subdirectory: "Art/islands") {
                    GeometryReader { proxy in
                        Image(decorative: image, scale: 1)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .clipped()
                    }
                } else {
                    LinearGradient(colors: [Color.Compass.aegean, Color.Compass.navy],
                                   startPoint: .top, endPoint: .bottom)
                }
            }
            .accessibilityHidden(true)

            LinearGradient(colors: [.clear, Color.Compass.navyDeep.opacity(0.82)],
                           startPoint: .center, endPoint: .bottom)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: .Compass.xs) {
                Text(island.name)
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textOnAccent)
                    .accessibilityAddTraits(.isHeader)
                Text(island.blurb)
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textOnAccent.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.Compass.base)
        }
        .frame(height: vistaHeight)
        .clipped()
    }

    // MARK: - Captain

    @ViewBuilder
    private var captainSection: some View {
        if let trainerID = island.captain,
           let trainer = game.content?.trainer(trainerID) {
            let beaten = game.state?.flags.contains(trainer.flag) ?? false

            sectionCard {
                HStack(spacing: .Compass.md) {
                    Image(systemName: beaten ? "checkmark.seal.fill" : "flag.checkered")
                        .font(.Compass.cardSubtitle)
                        .foregroundStyle(beaten ? Color.Compass.statusSuccess
                                                : Color.Compass.gold)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: .Compass.xxs) {
                        Text(beaten ? "\(trainer.name) — beaten" : "Captain \(trainer.name)")
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.textPrimary)
                        Text(beaten ? "Their water is on your chart."
                                    : trainer.blurb)
                            .font(.Compass.caption)
                            .foregroundStyle(Color.Compass.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)

                    if !beaten {
                        Button {
                            game.challengeCaptain()
                        } label: {
                            Text("Challenge")
                                .font(.Compass.captionStrong)
                                .foregroundStyle(Color.Compass.textOnAccent)
                                .padding(.horizontal, .Compass.base)
                                .padding(.vertical, .Compass.sm)
                                .background(Color.Compass.interactivePrimary, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Challenge captain \(trainer.name)")
                    }
                }
            }
        }
    }

    // MARK: - Residents

    @ViewBuilder
    private var residentsSection: some View {
        if !island.residents.isEmpty {
            VStack(alignment: .leading, spacing: .Compass.sm) {
                sectionTitle("People")
                ForEach(island.residents) { resident in
                    Button {
                        game.talk(to: resident)
                    } label: {
                        HStack(spacing: .Compass.md) {
                            Image(systemName: "person.fill")
                                .font(.Compass.bodySmall)
                                .foregroundStyle(Color.Compass.aegean)
                                .frame(width: 28)
                                .accessibilityHidden(true)
                            Text(resident.name)
                                .font(.Compass.body)
                                .foregroundStyle(Color.Compass.textPrimary)
                            Spacer(minLength: 0)
                            Image(systemName: "bubble.left")
                                .font(.Compass.caption)
                                .foregroundStyle(Color.Compass.textTertiary)
                                .accessibilityHidden(true)
                        }
                        .padding(.Compass.md)
                        .background(Color.Compass.surfaceElevated,
                                    in: RoundedRectangle(cornerRadius: .CompassRadius.md))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Talk to \(resident.name)")
                }
            }
        }
    }

    // MARK: - The ground

    @ViewBuilder
    private var groundSection: some View {
        if let ground = island.ground,
           let table = game.content?.encounterTable(ground.table) {
            VStack(alignment: .leading, spacing: .Compass.sm) {
                sectionTitle("The Ground")
                Button {
                    game.explore()
                } label: {
                    HStack(spacing: .Compass.md) {
                        Image(systemName: "pawprint.fill")
                            .font(.Compass.bodySmall)
                            .foregroundStyle(Color.Compass.olive)
                            .frame(width: 28)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: .Compass.xxs) {
                            Text(table.title ?? "Hunt")
                                .font(.Compass.cardSubtitle)
                                .foregroundStyle(Color.Compass.textPrimary)
                            Text(ground.blurb)
                                .font(.Compass.caption)
                                .foregroundStyle(Color.Compass.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Creatures around level \(table.minLevel)–\(table.maxLevel)")
                                .font(.Compass.caption)
                                .foregroundStyle(Color.Compass.textTertiary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.Compass.caption)
                            .foregroundStyle(Color.Compass.textTertiary)
                            .accessibilityHidden(true)
                    }
                    .padding(.Compass.md)
                    .background(Color.Compass.surfaceElevated,
                                in: RoundedRectangle(cornerRadius: .CompassRadius.md))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Hunt in \(table.title ?? island.name), "
                                    + "creatures level \(table.minLevel) to \(table.maxLevel)")
            }
        }
    }

    // MARK: - Trade

    @ViewBuilder
    private var shopSection: some View {
        if !island.shop.isEmpty {
            VStack(alignment: .leading, spacing: .Compass.sm) {
                HStack {
                    sectionTitle("Trade")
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
        }
    }

    // MARK: - Bottom bar

    private var actionBar: some View {
        HStack(spacing: .Compass.md) {
            Button {
                game.showChart()
            } label: {
                HStack(spacing: .Compass.xs) {
                    Image(systemName: "map")
                    Text("The Chart")
                }
                .font(.Compass.captionStrong)
                .foregroundStyle(Color.Compass.textOnAccent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, .Compass.md)
                .background(Color.Compass.interactivePrimary,
                            in: RoundedRectangle(cornerRadius: .CompassRadius.md))
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows the sea chart to sail somewhere")

            if island.heal {
                barButton("Rest", icon: "moon.zzz") { game.rest() }
                    .accessibilityHint("Restores your creatures")
            }

            barButton("Party", icon: "list.bullet") { game.show(.party) }
        }
        .padding(.Compass.base)
        .background(Color.Compass.surfaceElevated)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.Compass.borderSubtle).frame(height: 1)
        }
    }

    private func barButton(_ title: String, icon: String,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: .Compass.xs) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.Compass.captionStrong)
            .foregroundStyle(Color.Compass.textPrimary)
            .padding(.horizontal, .Compass.base)
            .padding(.vertical, .Compass.md)
            .background(Color.Compass.surfaceSecondary,
                        in: RoundedRectangle(cornerRadius: .CompassRadius.md))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Bits

    private func sectionTitle(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.Compass.tag)
            .kerning(1.2)
            .foregroundStyle(Color.Compass.textTertiary)
            .accessibilityAddTraits(.isHeader)
    }

    private func sectionCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(.Compass.md)
            .background(Color.Compass.surfaceElevated,
                        in: RoundedRectangle(cornerRadius: .CompassRadius.md))
    }
}
