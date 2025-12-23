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
        VStack(spacing: 20) {
            // Header
            Text("Travel to...")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(.white)
                .padding(.top, 20)

            // Warning about day advancing
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.dataWarsWarning)
                Text("Travel takes 1 day. Debt interest: +10%")
                    .font(.system(size: 12))
                    .foregroundColor(.dataWarsWarning)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.dataWarsWarning.opacity(0.1))
            )

            // Location grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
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
            .padding(.horizontal, 16)

            Spacer()
        }
        .background(Color(red: 0.10, green: 0.12, blue: 0.16))
    }
}

struct LocationCard: View {
    let location: Location
    let isCurrent: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                Text(location.emoji)
                    .font(.system(size: 32))

                Text(location.rawValue)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)

                if let service = location.specialService {
                    HStack(spacing: 4) {
                        Image(systemName: service.icon)
                            .font(.system(size: 10))
                        Text(service.rawValue)
                            .font(.system(size: 9))
                    }
                    .foregroundColor(.dataWarsAccent)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isCurrent ? Color.dataWarsAccent.opacity(0.2) : Color.white.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isCurrent ? Color.dataWarsAccent : Color.white.opacity(0.1), lineWidth: isCurrent ? 2 : 1)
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
        VStack(spacing: 20) {
            // Header
            HStack {
                Image(systemName: service.icon)
                    .font(.system(size: 24))
                Text(service.rawValue)
                    .font(.system(size: 24, weight: .bold))
            }
            .foregroundColor(.white)
            .padding(.top, 20)

            Text(service.description)
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.6))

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
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.glass)
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
        .background(Color(red: 0.10, green: 0.12, blue: 0.16))
    }
}

struct BankServiceView: View {
    @Bindable var game: DataWarsGameLogic
    @Binding var amount: Int

    var body: some View {
        VStack(spacing: 20) {
            // Current balances
            HStack(spacing: 24) {
                VStack {
                    Text("Cash")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.5))
                    Text("$\(game.cash)")
                        .font(.system(size: 20, weight: .bold).monospacedDigit())
                        .foregroundColor(.white)
                }
                VStack {
                    Text("Bank")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.5))
                    Text("$\(game.bank)")
                        .font(.system(size: 20, weight: .bold).monospacedDigit())
                        .foregroundColor(.dataWarsAccent)
                }
            }

            Text("Banked money is safe from auditors")
                .font(.system(size: 12))
                .foregroundColor(.dataWarsAccent.opacity(0.8))

            // Amount slider
            VStack(spacing: 8) {
                Text("Amount: $\(amount)")
                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    .foregroundColor(.white)

                Slider(value: Binding(
                    get: { Double(amount) },
                    set: { amount = Int($0) }
                ), in: 0...Double(max(game.cash, game.bank)), step: 100)
                .tint(.dataWarsAccent)
            }
            .padding(.horizontal, 24)

            // Action buttons
            HStack(spacing: 16) {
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
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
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
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                }
                .buttonStyle(.glass)
                .disabled(amount <= 0 || amount > game.bank)
            }
            .padding(.horizontal, 16)
        }
    }
}

struct RecoveryServiceView: View {
    @Bindable var game: DataWarsGameLogic

    var body: some View {
        VStack(spacing: 20) {
            // Health bar
            VStack(spacing: 8) {
                Text("Health: \(game.health)/100")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.1))
                        RoundedRectangle(cornerRadius: 8)
                            .fill(game.health > 50 ? Color.dataWarsProfit : (game.health > 25 ? Color.dataWarsWarning : Color.dataWarsLoss))
                            .frame(width: geo.size.width * CGFloat(game.health) / 100)
                    }
                }
                .frame(height: 20)
            }
            .padding(.horizontal, 24)

            if game.health < 100 {
                Text("Cost: $1,000 per 25 HP")
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.6))

                Button(action: {
                    _ = game.heal()
                }) {
                    HStack {
                        Image(systemName: "cross.circle.fill")
                            .font(.system(size: 20))
                        Text("Heal +25 HP")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.glass)
                .disabled(game.cash < DataWarsGameLogic.healCostPer25HP || game.health >= 100)
            } else {
                Text("You're at full health!")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.dataWarsProfit)
            }
        }
    }
}

struct PayDebtServiceView: View {
    @Bindable var game: DataWarsGameLogic
    @Binding var amount: Int

    var body: some View {
        VStack(spacing: 20) {
            // Debt info
            VStack(spacing: 8) {
                Text("Current Debt")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.5))
                Text("$\(game.debt)")
                    .font(.system(size: 32, weight: .black).monospacedDigit())
                    .foregroundColor(.dataWarsWarning)

                Text("+10% interest daily")
                    .font(.system(size: 12))
                    .foregroundColor(.dataWarsLoss)
            }

            // Amount slider
            VStack(spacing: 8) {
                Text("Pay: $\(amount)")
                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    .foregroundColor(.white)

                Slider(value: Binding(
                    get: { Double(amount) },
                    set: { amount = Int($0) }
                ), in: 0...Double(min(game.cash, game.debt)), step: 100)
                .tint(.dataWarsAccent)
            }
            .padding(.horizontal, 24)

            // Pay buttons
            HStack(spacing: 16) {
                Button(action: {
                    if game.payDebt(amount: amount) {
                        amount = 0
                    }
                }) {
                    Text("Pay $\(amount)")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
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
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.glass)
                .disabled(game.cash <= 0 || game.debt <= 0)
            }
            .padding(.horizontal, 16)
        }
    }
}

struct EncryptionServiceView: View {
    @Bindable var game: DataWarsGameLogic

    var body: some View {
        VStack(spacing: 20) {
            // Current level
            VStack(spacing: 8) {
                Text("Encryption Level")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.5))

                HStack(spacing: 8) {
                    ForEach(0..<3) { level in
                        Image(systemName: level < game.encryptionLevel ? "lock.shield.fill" : "lock.shield")
                            .font(.system(size: 28))
                            .foregroundColor(level < game.encryptionLevel ? .dataWarsAccent : .white.opacity(0.3))
                    }
                }
            }

            Text("Higher encryption = better escape & fight chances")
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.6))

            if let cost = game.nextEncryptionCost {
                VStack(spacing: 12) {
                    Text("Next Level: $\(cost)")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)

                    Button(action: {
                        _ = game.buyEncryption()
                    }) {
                        HStack {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 20))
                            Text("Upgrade Encryption")
                                .font(.system(size: 16, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                    }
                    .buttonStyle(.glass)
                    .disabled(game.cash < cost)
                }
            } else {
                Text("Maximum encryption reached!")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.dataWarsAccent)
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
        VStack(spacing: 16) {
            // Header
            Text("Inventory")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(.white)
                .padding(.top, 20)

            // Capacity bar
            VStack(spacing: 4) {
                HStack {
                    Text("Storage")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.5))
                    Spacer()
                    Text("\(game.inventoryCount)/\(game.storageCapacity)")
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .foregroundColor(.white)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.1))
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.dataWarsAccent)
                            .frame(width: geo.size.width * CGFloat(game.inventoryCount) / CGFloat(game.storageCapacity))
                    }
                }
                .frame(height: 8)
            }
            .padding(.horizontal, 16)

            // Total value
            HStack {
                Text("Total Value:")
                    .foregroundColor(.white.opacity(0.6))
                Text("$\(game.inventoryValue)")
                    .font(.system(size: 16, weight: .bold).monospacedDigit())
                    .foregroundColor(.dataWarsProfit)
            }
            .font(.system(size: 14))

            // Inventory list
            if game.inventoryCount > 0 {
                ScrollView {
                    LazyVStack(spacing: 8) {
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
                    .padding(.horizontal, 16)
                }
            } else {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "bag")
                        .font(.system(size: 48))
                        .foregroundColor(.white.opacity(0.2))
                    Text("Inventory is empty")
                        .font(.system(size: 16))
                        .foregroundColor(.white.opacity(0.4))
                }
                Spacer()
            }

            Spacer()

            // Done button
            Button(action: { isPresented = false }) {
                Text("Done")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.glass)
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
        .background(Color(red: 0.10, green: 0.12, blue: 0.16))
    }
}

struct InventoryRow: View {
    let asset: DataAsset
    let count: Int
    let price: Int

    var body: some View {
        HStack(spacing: 12) {
            Text(asset.emoji)
                .font(.system(size: 28))

            VStack(alignment: .leading, spacing: 2) {
                Text(asset.rawValue)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                Text("@$\(price) each")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.5))
            }

            Spacer()

            Text("×\(count)")
                .font(.system(size: 16, weight: .bold).monospacedDigit())
                .foregroundColor(.dataWarsAccent)

            Text("$\(price * count)")
                .font(.system(size: 14, weight: .semibold).monospacedDigit())
                .foregroundColor(.white)
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.05))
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

            VStack(spacing: 24) {
                // Icon
                Text(eventEmoji)
                    .font(.system(size: 64))

                // Title
                Text(event.title)
                    .font(.system(size: 28, weight: .black))
                    .foregroundColor(eventColor)
                    .shadow(color: eventColor.opacity(0.5), radius: 10)

                // Message
                Text(event.message)
                    .font(.system(size: 16))
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                // Storage upgrade special case
                if case .storageUpgrade = event.type {
                    VStack(spacing: 12) {
                        Button(action: {
                            _ = game.acceptStorageUpgrade()
                        }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Buy +25 Storage ($2,000)")
                            }
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 14)
                        }
                        .buttonStyle(.glass)
                        .disabled(game.cash < 2000)

                        Button(action: {
                            game.declineStorageUpgrade()
                        }) {
                            Text("No thanks")
                                .font(.system(size: 14))
                                .foregroundColor(.white.opacity(0.5))
                        }
                    }
                } else {
                    Button(action: {
                        game.dismissEvent()
                    }) {
                        Text("Continue")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 40)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.glass)
                }
            }
            .padding(32)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color(red: 0.12, green: 0.14, blue: 0.18))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(eventColor.opacity(0.3), lineWidth: 2)
            )
            .padding(.horizontal, 24)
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
        case .dataBreach, .marketFlood: return .dataWarsLoss
        case .complianceDeadline, .enterpriseDeal: return .dataWarsProfit
        case .fundingRound, .storageUpgrade: return .dataWarsAccent
        }
    }
}

// MARK: - Encounter Overlay

struct DataWarsEncounterOverlay: View {
    let encounter: AuditorEncounter
    @Bindable var game: DataWarsGameLogic
    @State private var showingOutcome = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.85)
                .edgesIgnoringSafeArea(.all)

            if showingOutcome, let outcome = game.lastAuditorOutcome {
                outcomeView(outcome)
            } else {
                encounterView
            }
        }
        .onChange(of: game.lastAuditorOutcome) { _, newOutcome in
            if newOutcome != nil {
                showingOutcome = true
            }
        }
    }

    private var encounterView: some View {
        VStack(spacing: 24) {
            // Auditor icon
            Text(encounter.emoji)
                .font(.system(size: 72))

            // Title
            Text(encounter.title)
                .font(.system(size: 32, weight: .black))
                .foregroundColor(.dataWarsLoss)

            Text("You've been caught!")
                .font(.system(size: 16))
                .foregroundColor(.white.opacity(0.7))

            // Severity indicator
            HStack(spacing: 8) {
                ForEach(0..<3) { level in
                    Circle()
                        .fill(level < encounter.severity ? Color.dataWarsLoss : Color.white.opacity(0.2))
                        .frame(width: 12, height: 12)
                }
            }

            Spacer().frame(height: 16)

            // Options
            VStack(spacing: 12) {
                // Comply
                ActionButton(
                    title: "Comply",
                    subtitle: "Lose \(Int(encounter.complyPenalty.cashPercent * 100))% cash, \(Int(encounter.complyPenalty.inventoryPercent * 100))% inventory",
                    icon: "hand.raised.fill",
                    color: .dataWarsWarning,
                    action: { game.handleAuditorAction(.comply) }
                )

                // Run
                ActionButton(
                    title: "Run",
                    subtitle: "\(Int(encounter.runSuccessChance(encryptionLevel: game.encryptionLevel) * 100))% success, fail = \(encounter.runFailureDamage) HP damage",
                    icon: "figure.run",
                    color: .dataWarsAccent,
                    action: { game.handleAuditorAction(.run) }
                )

                // Fight
                if game.encryptionLevel > 0 {
                    ActionButton(
                        title: "Fight",
                        subtitle: "\(Int(encounter.fightSuccessChance(encryptionLevel: game.encryptionLevel) * 100))% success, fail = \(encounter.fightFailureDamage) HP + lose encryption",
                        icon: "bolt.shield.fill",
                        color: .dataWarsLoss,
                        action: { game.handleAuditorAction(.fight) }
                    )
                } else {
                    Text("Need encryption to fight")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.4))
                }
            }
            .padding(.horizontal, 24)
        }
        .padding(32)
    }

    private func outcomeView(_ outcome: AuditorOutcome) -> some View {
        VStack(spacing: 24) {
            Text(outcomeEmoji(outcome))
                .font(.system(size: 64))

            Text(outcomeTitle(outcome))
                .font(.system(size: 28, weight: .black))
                .foregroundColor(outcomeColor(outcome))

            Text(outcomeMessage(outcome))
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)

            Button(action: {
                showingOutcome = false
            }) {
                Text("Continue")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.glass)
        }
        .padding(32)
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
        case .complied: return .dataWarsWarning
        case .ranSuccess, .fightWon: return .dataWarsProfit
        case .ranFailed, .fightLost: return .dataWarsLoss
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
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(color)
                    .frame(width: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.5))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.3))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(color.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(color.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
