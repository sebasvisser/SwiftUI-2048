//
//  DataWarsSupportViews.swift
//  SwiftUI2048
//
//  Supporting views for Data Wars: Travel, Services, Inventory, Events, Encounters.
//

import SwiftUI

// MARK: - Travel Sheet

struct DataWarsTravelSheet: View {
    @Bindable var game: DataWarsGameLogic
    @State private var isPresented = false

    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .onTapGesture { isPresented = true }
            .sheet(isPresented: $isPresented) {
                TravelSheetContent(game: game, isPresented: $isPresented)
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
    }
}

struct TravelSheetContent: View {
    @Bindable var game: DataWarsGameLogic
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: .Compass.lg) {
            // Header
            Text("Travel to...")
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .padding(.top, .Compass.lg)

            // Warning about day advancing
            HStack(spacing: .Compass.sm) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(Color.Compass.gold)
                Text("Travel takes 1 day. Debt interest: +10%")
                    .font(.Compass.label)
                    .foregroundStyle(Color.Compass.gold)
            }
            .padding(.horizontal, .Compass.base)
            .padding(.vertical, .Compass.sm)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.sm)
                    .fill(Color.Compass.gold.opacity(0.1))
            )

            // Location grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: .Compass.md) {
                ForEach(Location.allCases) { location in
                    LocationCard(
                        location: location,
                        isCurrent: game.currentLocation == location,
                        onTap: {
                            if game.currentLocation != location {
                                isPresented = false
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    game.travel(to: location)
                                }
                            }
                        }
                    )
                }
            }
            .padding(.horizontal, .Compass.base)

            Spacer()
        }
        .background(Color.Compass.surfacePrimary)
    }
}

struct LocationCard: View {
    let location: Location
    let isCurrent: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: .Compass.sm) {
                Text(location.emoji)
                    .font(.system(size: 32))

                Text(location.rawValue)
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)

                if let service = location.specialService {
                    HStack(spacing: .Compass.xs) {
                        Image(systemName: service.icon)
                            .font(.Compass.tag)
                        Text(service.rawValue)
                            .font(.system(size: 9, weight: .semibold))
                    }
                    .foregroundStyle(Color.Compass.interactivePrimary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, .Compass.base)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .fill(isCurrent ? Color.Compass.interactivePrimarySubtle : Color.Compass.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .stroke(isCurrent ? Color.Compass.interactivePrimary : Color.Compass.borderDefault, lineWidth: isCurrent ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isCurrent)
        .opacity(isCurrent ? 0.6 : 1.0)
    }
}

// MARK: - Service Sheet

struct DataWarsServiceSheet: View {
    @Bindable var game: DataWarsGameLogic
    let service: LocationService
    @State private var isPresented = false

    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .onTapGesture { isPresented = true }
            .sheet(isPresented: $isPresented) {
                ServiceSheetContent(game: game, service: service, isPresented: $isPresented)
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
    }
}

struct ServiceSheetContent: View {
    @Bindable var game: DataWarsGameLogic
    let service: LocationService
    @Binding var isPresented: Bool
    @State private var amount: Int = 0

    var body: some View {
        VStack(spacing: .Compass.lg) {
            // Header
            HStack {
                Image(systemName: service.icon)
                    .font(.system(size: 24))
                Text(service.rawValue)
                    .font(.Compass.cardTitle)
            }
            .foregroundStyle(Color.Compass.textPrimary)
            .padding(.top, .Compass.lg)

            Text(service.description)
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textSecondary)

            Spacer()

            // Service-specific content
            switch service {
            case .bank:
                BankServiceView(game: game, amount: $amount)
            case .recovery:
                RecoveryServiceView(game: game)
            case .payDebt:
                PayDebtServiceView(game: game, amount: $amount)
            case .encryption:
                EncryptionServiceView(game: game)
            }

            Spacer()

            // Done button
            Button(action: { isPresented = false }) {
                Text("Done")
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, .Compass.md + .Compass.xxs)
            }
            .buttonStyle(.glass)
            .padding(.horizontal, .Compass.base)
            .padding(.bottom, .Compass.lg)
        }
        .background(Color.Compass.surfacePrimary)
    }
}

/// A money slider that cannot be handed an empty range.
///
/// `Slider` does not tolerate one: SwiftUI's `Normalizing.init(min:max:stride:)`
/// trips an assertion when the bounds are equal, and a bare
/// `0...Double(min(cash, debt))` becomes exactly that the moment either figure
/// reaches zero. Paying a debt off — or, far sooner, spending the last of the
/// cash paying it — crashed the game on the next redraw of the sheet, with the
/// trap inside SwiftUI rather than anywhere in this file.
///
/// So the range is only built when there is a range to build. With nothing to
/// move, the slider gives way to a line saying why.
struct MoneyAmountSlider: View {
    let label: String
    /// The largest amount that can be chosen. Zero means there is nothing here
    /// to choose from, and no slider is drawn.
    let limit: Int
    let emptyMessage: String
    @Binding var amount: Int

    var body: some View {
        VStack(spacing: .Compass.sm) {
            if limit > 0 {
                Text("\(label): $\(amount)")
                    .font(.Compass.captionStrong.monospacedDigit())
                    .foregroundStyle(Color.Compass.textPrimary)

                Slider(value: Binding(
                    get: { Double(min(amount, limit)) },
                    set: { amount = min(limit, max(0, Int($0))) }
                ), in: 0...Double(limit), step: Double(min(100, limit)))
                .tint(Color.Compass.interactivePrimary)
                .accessibilityLabel(label)
                .accessibilityValue("$\(amount)")
            } else {
                Text(emptyMessage)
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        // The ceiling drops as money is spent; an amount above it would be
        // refused by the game and leave the slider showing a figure it can no
        // longer offer.
        .onChange(of: limit) { _, newLimit in
            amount = min(amount, max(0, newLimit))
        }
    }
}

struct BankServiceView: View {
    @Bindable var game: DataWarsGameLogic
    @Binding var amount: Int

    var body: some View {
        VStack(spacing: .Compass.lg) {
            // Current balances
            HStack(spacing: .Compass.xl) {
                VStack {
                    Text("Cash")
                        .font(.Compass.label)
                        .foregroundStyle(Color.Compass.textSecondary)
                    Text("$\(game.cash)")
                        .font(.Compass.overviewValue.monospacedDigit())
                        .foregroundStyle(Color.Compass.textPrimary)
                }
                VStack {
                    Text("Bank")
                        .font(.Compass.label)
                        .foregroundStyle(Color.Compass.textSecondary)
                    Text("$\(game.bank)")
                        .font(.Compass.overviewValue.monospacedDigit())
                        .foregroundStyle(Color.Compass.interactivePrimary)
                }
            }

            Text("Banked money is safe from auditors")
                .font(.Compass.label)
                .foregroundStyle(Color.Compass.interactivePrimary.opacity(0.8))

            // Amount slider
            MoneyAmountSlider(label: "Amount",
                              limit: max(game.cash, game.bank),
                              emptyMessage: "No cash in hand, and nothing banked.",
                              amount: $amount)
                .padding(.horizontal, .Compass.xl)

            // Action buttons
            HStack(spacing: .Compass.base) {
                Button(action: {
                    let depositAmount = min(amount, game.cash)
                    if game.depositToBank(amount: depositAmount) {
                        amount = 0
                    }
                }) {
                    VStack {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.system(size: 24))
                        Text("Deposit")
                            .font(.Compass.label)
                    }
                    .foregroundStyle(Color.Compass.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, .Compass.base)
                }
                .buttonStyle(.glass)
                .disabled(amount <= 0 || amount > game.cash)

                Button(action: {
                    let withdrawAmount = min(amount, game.bank)
                    if game.withdrawFromBank(amount: withdrawAmount) {
                        amount = 0
                    }
                }) {
                    VStack {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 24))
                        Text("Withdraw")
                            .font(.Compass.label)
                    }
                    .foregroundStyle(Color.Compass.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, .Compass.base)
                }
                .buttonStyle(.glass)
                .disabled(amount <= 0 || amount > game.bank)
            }
            .padding(.horizontal, .Compass.base)
        }
    }
}

struct RecoveryServiceView: View {
    @Bindable var game: DataWarsGameLogic

    var body: some View {
        VStack(spacing: .Compass.lg) {
            // Health bar
            VStack(spacing: .Compass.sm) {
                Text("Health: \(game.health)/100")
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.textPrimary)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: .CompassRadius.sm)
                            .fill(Color.Compass.borderDefault)
                        RoundedRectangle(cornerRadius: .CompassRadius.sm)
                            .fill(game.health > 50 ? Color.Compass.olive : (game.health > 25 ? Color.Compass.gold : Color.Compass.coral))
                            .frame(width: geo.size.width * CGFloat(game.health) / 100)
                    }
                }
                .frame(height: 20)
            }
            .padding(.horizontal, .Compass.xl)

            if game.health < 100 {
                Text("Cost: $1,000 per 25 HP")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textSecondary)

                Button(action: {
                    _ = game.heal()
                }) {
                    HStack {
                        Image(systemName: "cross.circle.fill")
                            .font(.Compass.cardTitle)
                        Text("Heal +25 HP")
                            .font(.Compass.body)
                    }
                    .foregroundStyle(Color.Compass.textPrimary)
                    .padding(.horizontal, .Compass.xxl)
                    .padding(.vertical, .Compass.md + .Compass.xxs)
                }
                .buttonStyle(.glass)
                .disabled(game.cash < DataWarsGameLogic.healCostPer25HP || game.health >= 100)
            } else {
                Text("You're at full health!")
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.olive)
            }
        }
    }
}

struct PayDebtServiceView: View {
    @Bindable var game: DataWarsGameLogic
    @Binding var amount: Int

    var body: some View {
        VStack(spacing: .Compass.lg) {
            // Debt info
            VStack(spacing: .Compass.sm) {
                Text("Current Debt")
                    .font(.Compass.label)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("$\(game.debt)")
                    .font(.Compass.sectionTitle.monospacedDigit())
                    .foregroundStyle(Color.Compass.gold)

                Text("+10% interest daily")
                    .font(.Compass.label)
                    .foregroundStyle(Color.Compass.coral)
            }

            // Amount slider
            MoneyAmountSlider(label: "Pay",
                              limit: min(game.cash, game.debt),
                              emptyMessage: game.debt <= 0
                                  ? "You owe nothing."
                                  : "No cash to pay with.",
                              amount: $amount)
                .padding(.horizontal, .Compass.xl)

            // Pay buttons
            HStack(spacing: .Compass.base) {
                Button(action: {
                    if game.payDebt(amount: amount) {
                        amount = 0
                    }
                }) {
                    Text("Pay $\(amount)")
                        .font(.Compass.body)
                        .foregroundStyle(Color.Compass.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, .Compass.md + .Compass.xxs)
                }
                .buttonStyle(.glass)
                .disabled(amount <= 0)

                Button(action: {
                    let maxPay = min(game.cash, game.debt)
                    if game.payDebt(amount: maxPay) {
                        amount = 0
                    }
                }) {
                    Text("Pay Max")
                        .font(.Compass.body)
                        .foregroundStyle(Color.Compass.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, .Compass.md + .Compass.xxs)
                }
                .buttonStyle(.glass)
                .disabled(game.cash <= 0 || game.debt <= 0)
            }
            .padding(.horizontal, .Compass.base)
        }
    }
}

struct EncryptionServiceView: View {
    @Bindable var game: DataWarsGameLogic

    var body: some View {
        VStack(spacing: .Compass.lg) {
            // Current level
            VStack(spacing: .Compass.sm) {
                Text("Encryption Level")
                    .font(.Compass.label)
                    .foregroundStyle(Color.Compass.textSecondary)

                HStack(spacing: .Compass.sm) {
                    ForEach(0..<3) { level in
                        Image(systemName: level < game.encryptionLevel ? "lock.shield.fill" : "lock.shield")
                            .font(.Compass.sectionTitle)
                            .foregroundStyle(level < game.encryptionLevel ? Color.Compass.interactivePrimary : Color.Compass.textTertiary)
                    }
                }
            }

            Text("Higher encryption = better escape & fight chances")
                .font(.Compass.label)
                .foregroundStyle(Color.Compass.textSecondary)

            if let cost = game.nextEncryptionCost {
                VStack(spacing: .Compass.md) {
                    Text("Next Level: $\(cost)")
                        .font(.Compass.body)
                        .foregroundStyle(Color.Compass.textPrimary)

                    Button(action: {
                        _ = game.buyEncryption()
                    }) {
                        HStack {
                            Image(systemName: "lock.shield.fill")
                                .font(.Compass.cardTitle)
                            Text("Upgrade Encryption")
                                .font(.Compass.body)
                        }
                        .foregroundStyle(Color.Compass.textPrimary)
                        .padding(.horizontal, .Compass.xl)
                        .padding(.vertical, .Compass.md + .Compass.xxs)
                    }
                    .buttonStyle(.glass)
                    .disabled(game.cash < cost)
                }
            } else {
                Text("Maximum encryption reached!")
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.interactivePrimary)
            }
        }
    }
}

// MARK: - Inventory Sheet

struct DataWarsInventorySheet: View {
    @Bindable var game: DataWarsGameLogic
    @State private var isPresented = false

    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .onTapGesture { isPresented = true }
            .sheet(isPresented: $isPresented) {
                InventorySheetContent(game: game, isPresented: $isPresented)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
    }
}

struct InventorySheetContent: View {
    @Bindable var game: DataWarsGameLogic
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: .Compass.base) {
            // Header
            Text("Inventory")
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .padding(.top, .Compass.lg)

            // Capacity bar
            VStack(spacing: .Compass.xs) {
                HStack {
                    Text("Storage")
                        .font(.Compass.label)
                        .foregroundStyle(Color.Compass.textSecondary)
                    Spacer()
                    Text("\(game.inventoryCount)/\(game.storageCapacity)")
                        .font(.Compass.captionStrong.monospacedDigit())
                        .foregroundStyle(Color.Compass.textPrimary)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: .CompassRadius.xs)
                            .fill(Color.Compass.borderDefault)
                        RoundedRectangle(cornerRadius: .CompassRadius.xs)
                            .fill(Color.Compass.interactivePrimary)
                            .frame(width: geo.size.width * CGFloat(game.inventoryCount) / CGFloat(game.storageCapacity))
                    }
                }
                .frame(height: 8)
            }
            .padding(.horizontal, .Compass.base)

            // Total value
            HStack {
                Text("Total Value:")
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("$\(game.inventoryValue)")
                    .font(.Compass.body.monospacedDigit())
                    .foregroundStyle(Color.Compass.olive)
            }
            .font(.Compass.caption)

            // Inventory list
            if game.inventoryCount > 0 {
                ScrollView {
                    LazyVStack(spacing: .Compass.sm) {
                        ForEach(DataAsset.allCases) { asset in
                            if let count = game.inventory[asset], count > 0 {
                                InventoryRow(
                                    asset: asset,
                                    count: count,
                                    price: game.currentPrices[asset] ?? asset.basePrice
                                )
                            }
                        }
                    }
                    .padding(.horizontal, .Compass.base)
                }
            } else {
                Spacer()
                VStack(spacing: .Compass.sm) {
                    Image(systemName: "bag")
                        .font(.system(size: 48))
                        .foregroundStyle(Color.Compass.textTertiary)
                    Text("Inventory is empty")
                        .font(.Compass.body)
                        .foregroundStyle(Color.Compass.textTertiary)
                }
                Spacer()
            }

            Spacer()

            // Done button
            Button(action: { isPresented = false }) {
                Text("Done")
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, .Compass.md + .Compass.xxs)
            }
            .buttonStyle(.glass)
            .padding(.horizontal, .Compass.base)
            .padding(.bottom, .Compass.lg)
        }
        .background(Color.Compass.surfacePrimary)
    }
}

struct InventoryRow: View {
    let asset: DataAsset
    let count: Int
    let price: Int

    var body: some View {
        HStack(spacing: .Compass.md) {
            Text(asset.emoji)
                .font(.system(size: 28))

            VStack(alignment: .leading, spacing: CGFloat.Compass.xxs) {
                Text(asset.rawValue)
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textPrimary)
                Text("@$\(price) each")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
            }

            Spacer()

            Text("×\(count)")
                .font(.Compass.body.monospacedDigit())
                .foregroundStyle(Color.Compass.interactivePrimary)

            Text("$\(price * count)")
                .font(.Compass.captionStrong.monospacedDigit())
                .foregroundStyle(Color.Compass.textPrimary)
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.horizontal, .Compass.base)
        .padding(.vertical, .Compass.md)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceElevated)
        )
    }
}

// MARK: - Event Overlay

struct DataWarsEventOverlay: View {
    let event: MarketEvent
    @Bindable var game: DataWarsGameLogic

    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .edgesIgnoringSafeArea(.all)

            VStack(spacing: .Compass.xl) {
                // Icon
                Text(eventEmoji)
                    .font(.system(size: 64))

                // Title
                Text(event.title)
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(eventColor)
                    .compassShadow(.lg)

                // Message
                Text(event.message)
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, .Compass.xxl)

                // Storage upgrade special case
                if case .storageUpgrade = event.type {
                    VStack(spacing: .Compass.md) {
                        Button(action: {
                            _ = game.acceptStorageUpgrade()
                        }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Buy +25 Storage ($2,000)")
                            }
                            .font(.Compass.body)
                            .foregroundStyle(Color.Compass.textPrimary)
                            .padding(.horizontal, .Compass.xl)
                            .padding(.vertical, .Compass.md + .Compass.xxs)
                        }
                        .buttonStyle(.glass)
                        .disabled(game.cash < 2000)

                        Button(action: {
                            game.declineStorageUpgrade()
                        }) {
                            Text("No thanks")
                                .font(.Compass.caption)
                                .foregroundStyle(Color.Compass.textSecondary)
                        }
                    }
                } else {
                    Button(action: {
                        game.dismissEvent()
                    }) {
                        Text("Continue")
                            .font(.Compass.body)
                            .foregroundStyle(Color.Compass.textPrimary)
                            .padding(.horizontal, .Compass.xxxl)
                            .padding(.vertical, .Compass.md + .Compass.xxs)
                    }
                    .buttonStyle(.glass)
                }
            }
            .padding(.Compass.xxl)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.xl)
                    .fill(Color.Compass.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: .CompassRadius.xl)
                    .stroke(eventColor.opacity(0.3), lineWidth: 2)
            )
            .compassShadow(.xl)
            .padding(.horizontal, .Compass.xl)
        }
    }

    private var eventEmoji: String {
        switch event.type {
        case .dataBreach: return "💥"
        case .complianceDeadline: return "📈"
        case .fundingRound: return "🎁"
        case .marketFlood: return "📉"
        case .enterpriseDeal: return "💰"
        case .storageUpgrade: return "☁️"
        }
    }

    private var eventColor: Color {
        switch event.type {
        case .dataBreach, .marketFlood: return Color.Compass.coral
        case .complianceDeadline, .enterpriseDeal: return Color.Compass.olive
        case .fundingRound, .storageUpgrade: return Color.Compass.interactivePrimary
        }
    }
}

// MARK: - Encounter Overlay

struct DataWarsEncounterOverlay: View {
    let encounter: AuditorEncounter
    @Bindable var game: DataWarsGameLogic

    var body: some View {
        ZStack {
            Color.black.opacity(0.85)
                .edgesIgnoringSafeArea(.all)

            // Whether the outcome is up is the game's business, not a flag held
            // out here. Held out here, dismissing it only hid the view, and the
            // encounter it was hiding came straight back.
            if let outcome = game.lastAuditorOutcome {
                outcomeView(outcome)
            } else {
                encounterView
            }
        }
    }

    private var encounterView: some View {
        VStack(spacing: .Compass.xl) {
            // Auditor icon
            Text(encounter.emoji)
                .font(.system(size: 72))

            // Title
            Text(encounter.title)
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.coral)

            Text("You've been caught!")
                .font(.Compass.body)
                .foregroundStyle(Color.Compass.textSecondary)

            // Severity indicator
            HStack(spacing: .Compass.sm) {
                ForEach(0..<3) { level in
                    Circle()
                        .fill(level < encounter.severity ? Color.Compass.coral : Color.Compass.textTertiary)
                        .frame(width: 12, height: 12)
                }
            }

            Spacer().frame(height: .Compass.base)

            // Options
            VStack(spacing: .Compass.md) {
                // Comply
                ActionButton(
                    title: "Comply",
                    subtitle: "Lose \(Int(encounter.complyPenalty.cashPercent * 100))% cash, \(Int(encounter.complyPenalty.inventoryPercent * 100))% inventory",
                    icon: "hand.raised.fill",
                    color: Color.Compass.gold,
                    action: { game.handleAuditorAction(.comply) }
                )

                // Run
                ActionButton(
                    title: "Run",
                    subtitle: "\(Int(encounter.runSuccessChance(encryptionLevel: game.encryptionLevel) * 100))% success, fail = \(encounter.runFailureDamage) HP damage",
                    icon: "figure.run",
                    color: Color.Compass.interactivePrimary,
                    action: { game.handleAuditorAction(.run) }
                )

                // Fight
                if game.encryptionLevel > 0 {
                    ActionButton(
                        title: "Fight",
                        subtitle: "\(Int(encounter.fightSuccessChance(encryptionLevel: game.encryptionLevel) * 100))% success, fail = \(encounter.fightFailureDamage) HP + lose encryption",
                        icon: "bolt.shield.fill",
                        color: Color.Compass.coral,
                        action: { game.handleAuditorAction(.fight) }
                    )
                } else {
                    Text("Need encryption to fight")
                        .font(.Compass.label)
                        .foregroundStyle(Color.Compass.textTertiary)
                }
            }
            .padding(.horizontal, .Compass.xl)
        }
        .padding(.Compass.xxl)
    }

    private func outcomeView(_ outcome: AuditorOutcome) -> some View {
        VStack(spacing: .Compass.xl) {
            Text(outcomeEmoji(outcome))
                .font(.system(size: 64))

            Text(outcomeTitle(outcome))
                .font(.Compass.sectionTitle)
                .foregroundStyle(outcomeColor(outcome))

            Text(outcomeMessage(outcome))
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textSecondary)
                .multilineTextAlignment(.center)

            Button(action: {
                game.dismissAuditorOutcome()
            }) {
                Text("Continue")
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .padding(.horizontal, .Compass.xxxl)
                    .padding(.vertical, .Compass.md + .Compass.xxs)
            }
            .buttonStyle(.glass)
        }
        .padding(.Compass.xxl)
    }

    private func outcomeEmoji(_ outcome: AuditorOutcome) -> String {
        switch outcome {
        case .complied: return "😔"
        case .ranSuccess: return "🏃"
        case .ranFailed: return "💢"
        case .fightWon: return "💪"
        case .fightLost: return "🤕"
        }
    }

    private func outcomeTitle(_ outcome: AuditorOutcome) -> String {
        switch outcome {
        case .complied: return "Complied"
        case .ranSuccess: return "Escaped!"
        case .ranFailed: return "Caught!"
        case .fightWon: return "Victory!"
        case .fightLost: return "Defeated!"
        }
    }

    private func outcomeColor(_ outcome: AuditorOutcome) -> Color {
        switch outcome {
        case .complied: return Color.Compass.gold
        case .ranSuccess, .fightWon: return Color.Compass.olive
        case .ranFailed, .fightLost: return Color.Compass.coral
        }
    }

    private func outcomeMessage(_ outcome: AuditorOutcome) -> String {
        switch outcome {
        case .complied(let cash, let assets):
            return "Lost $\(cash) and \(assets) assets"
        case .ranSuccess:
            return "You got away! Escaped to a random location."
        case .ranFailed(let damage):
            return "Failed to escape! Took \(damage) damage. Choose again."
        case .fightWon(let bounty):
            return "You won! Collected $\(bounty) bounty."
        case .fightLost(let damage):
            return "Failed! Took \(damage) damage and lost encryption level. Choose again."
        }
    }
}

struct ActionButton: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: .Compass.base) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(color)
                    .frame(width: 40)

                VStack(alignment: .leading, spacing: CGFloat.Compass.xxs) {
                    Text(title)
                        .font(.Compass.body)
                        .foregroundStyle(Color.Compass.textPrimary)
                    Text(subtitle)
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textTertiary)
            }
            .padding(.horizontal, .Compass.lg)
            .padding(.vertical, .Compass.base)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .fill(color.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .stroke(color.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
