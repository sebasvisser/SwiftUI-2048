//
//  SRPanelViews.swift
//  SwiftUI2048
//
//  Salt and Rust — the panels you open rather than walk through: journal,
//  inventory, trade, and the epilogue.
//

import SwiftUI

// MARK: - Journal

struct SRJournalView: View {

    let game: SRGameLogic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: .Compass.lg) {
                if game.journal.isEmpty {
                    Text("You have not yet learned anything worth writing down.")
                        .font(.Compass.bodySmall)
                        .foregroundStyle(Color.Compass.textSecondary)
                        .padding(.top, .Compass.xl)
                }

                ForEach(game.journal) { entry in
                    VStack(alignment: .leading, spacing: .Compass.xs) {
                        HStack(spacing: .Compass.sm) {
                            Image(systemName: entry.isComplete
                                  ? "checkmark.circle.fill" : "circle.dashed")
                                .foregroundStyle(entry.isComplete
                                                 ? Color.Compass.statusSuccess
                                                 : Color.Compass.interactivePrimary)
                            Text(entry.quest.title)
                                .font(.Compass.cardSubtitle)
                                .foregroundStyle(Color.Compass.textPrimary)
                        }

                        Text(entry.stage.text)
                            .font(.Compass.bodySmall)
                            .foregroundStyle(Color.Compass.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.Compass.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: .CompassRadius.md)
                            .fill(Color.Compass.surfaceElevated)
                    )
                    .opacity(entry.isComplete ? 0.65 : 1)
                }
            }
            .padding(.Compass.lg)
        }
        .background(Color.Compass.surfacePrimary.ignoresSafeArea())
    }
}

// MARK: - Inventory

struct SRInventoryView: View {

    let game: SRGameLogic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: .Compass.md) {
                standingPanel

                Text("CARRIED")
                    .compassEyebrow()

                if game.carriedItems.isEmpty {
                    Text("Your pockets hold nothing but lint and intentions.")
                        .font(.Compass.bodySmall)
                        .foregroundStyle(Color.Compass.textSecondary)
                }

                ForEach(game.carriedItems) { item in
                    itemRow(item)
                }
            }
            .padding(.Compass.lg)
        }
        .background(Color.Compass.surfacePrimary.ignoresSafeArea())
    }

    private var standingPanel: some View {
        VStack(alignment: .leading, spacing: .Compass.sm) {
            Text("STANDING")
                .compassEyebrow()

            ForEach(SRFaction.allCases) { faction in
                HStack(spacing: .Compass.sm) {
                    Image(systemName: faction.icon)
                        .font(.Compass.caption)
                        .foregroundStyle(Color.Compass.terracotta)
                        .frame(width: 22)
                    Text(faction.displayName)
                        .font(.Compass.bodySmall)
                        .foregroundStyle(Color.Compass.textPrimary)
                    Spacer()
                    Text(standingLabel(game.state?.standing(with: faction) ?? 0))
                        .font(.Compass.captionStrong)
                        .foregroundStyle(Color.Compass.textSecondary)
                }
            }

            HStack {
                Text("Coin")
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textPrimary)
                Spacer()
                Text("\(game.state?.coin ?? 0)")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.gold)
            }
            .padding(.top, .Compass.xs)
        }
        .padding(.Compass.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceElevated)
        )
    }

    private func standingLabel(_ value: Int) -> String {
        switch value {
        case ..<(-2): return "Hostile"
        case -2 ... -1: return "Wary"
        case 0: return "Unknown"
        case 1...2: return "Warm"
        default: return "Trusted"
        }
    }

    private func itemRow(_ item: SRItem) -> some View {
        let isEquipped = game.state?.equippedWeapon == item.id
            || game.state?.equippedArmour == item.id

        return HStack(spacing: .Compass.md) {
            Image(systemName: item.icon)
                .font(.Compass.cardTitle)
                .foregroundStyle(isEquipped ? Color.Compass.gold : Color.Compass.textSecondary)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: .Compass.xxs) {
                HStack(spacing: .Compass.xs) {
                    Text(item.name)
                        .font(.Compass.cardSubtitle)
                        .foregroundStyle(Color.Compass.textPrimary)
                    if isEquipped {
                        Text("WORN")
                            .font(.Compass.tag)
                            .foregroundStyle(Color.Compass.gold)
                    }
                }
                Text(item.blurb)
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            if item.isEquippable {
                Button(isEquipped ? "Remove" : "Wear") {
                    if isEquipped { game.unequip(item) } else { game.equip(item) }
                }
                .font(.Compass.tag)
                .buttonStyle(.plain)
                .foregroundStyle(Color.Compass.interactivePrimary)
            } else if item.kind == .consumable {
                Button("Use") { game.use(item) }
                    .font(.Compass.tag)
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.Compass.statusSuccess)
            }
        }
        .padding(.Compass.md)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceElevated)
        )
    }
}

// MARK: - Trade

struct SRShopView: View {

    let game: SRGameLogic
    let npc: SRNPC

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: .Compass.md) {
                HStack {
                    Text(npc.name.uppercased())
                        .compassEyebrow()
                    Spacer()
                    Text("\(game.state?.coin ?? 0) coin")
                        .font(.Compass.captionStrong)
                        .foregroundStyle(Color.Compass.gold)
                }

                Text("FOR SALE")
                    .compassEyebrow()

                ForEach(stock) { item in
                    tradeRow(item, isBuying: true)
                }

                let sellable = game.carriedItems.filter { $0.kind != .keyItem && $0.price > 0 }
                if !sellable.isEmpty {
                    Text("YOURS")
                        .compassEyebrow()
                        .padding(.top, .Compass.sm)
                    ForEach(sellable) { item in
                        tradeRow(item, isBuying: false)
                    }
                }
            }
            .padding(.Compass.lg)
        }
        .background(Color.Compass.surfacePrimary.ignoresSafeArea())
    }

    private var stock: [SRItem] {
        npc.stock.compactMap { game.item($0) }
            .filter { !(game.state?.has(item: $0.id) ?? false) }
    }

    private func tradeRow(_ item: SRItem, isBuying: Bool) -> some View {
        let price = isBuying ? item.price : max(item.price / 2, 1)
        let affordable = (game.state?.coin ?? 0) >= price

        return HStack(spacing: .Compass.md) {
            Image(systemName: item.icon)
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textSecondary)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text(item.name)
                    .font(.Compass.cardSubtitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                Text(item.blurb)
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            Button(isBuying ? "Buy \(price)" : "Sell \(price)") {
                if isBuying { game.buy(item) } else { game.sell(item) }
            }
            .font(.Compass.tag)
            .buttonStyle(.plain)
            .foregroundStyle(isBuying && !affordable
                             ? Color.Compass.textDisabled
                             : Color.Compass.interactivePrimary)
            .disabled(isBuying && !affordable)
        }
        .padding(.Compass.md)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceElevated)
        )
    }
}

// MARK: - Ending

struct SREndingView: View {

    let game: SRGameLogic
    let ending: SREnding

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: .Compass.lg) {
                Text("THE END OF IT")
                    .compassEyebrow()

                Text(ending.title)
                    .font(.Compass.heroTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(ending.text)
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.textSecondary)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)

                let epilogues = game.epilogues(for: ending)
                if !epilogues.isEmpty {
                    Text("AFTERWARDS")
                        .compassEyebrow()
                        .padding(.top, .Compass.sm)

                    ForEach(epilogues) { epilogue in
                        Text(epilogue.text)
                            .font(.Compass.bodySmall)
                            .foregroundStyle(Color.Compass.textSecondary)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.Compass.md)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: .CompassRadius.md)
                                    .fill(Color.Compass.surfaceElevated)
                            )
                    }
                }

                Button {
                    game.abandonRun()
                } label: {
                    Text("BEGIN AGAIN")
                        .font(.Compass.captionStrong)
                        .tracking(1.5)
                        .foregroundStyle(Color.Compass.textOnAccent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, .Compass.md)
                        .background(
                            RoundedRectangle(cornerRadius: .CompassRadius.md)
                                .fill(Color.Compass.interactivePrimary)
                        )
                }
                .buttonStyle(.plain)
                .padding(.top, .Compass.lg)
            }
            .padding(.Compass.lg)
        }
        .background(Color.Compass.surfacePrimary.ignoresSafeArea())
    }
}
