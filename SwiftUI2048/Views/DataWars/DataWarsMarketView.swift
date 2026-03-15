//
//  DataWarsMarketView.swift
//  SwiftUI2048
//
//  Market view for buying and selling data assets.
//

// TODO: [Compass] Migrate to Compass Design System (Mediterranean-inspired)
// ─── Colors ───
// - .dataWarsAccent → Color.Compass.interactivePrimary
// - .dataWarsProfit → Color.Compass.olive
// - .dataWarsLoss → Color.Compass.coral
// - asset.accentColor (per-asset hardcoded) → Compass Mediterranean palette per asset:
//   - rawLogs gray → Color.Compass.textSecondary
//   - csvDumps green → Color.Compass.olive
//   - apiFeeds blue → Color.Compass.interactivePrimary
//   - mlDatasets purple → Color.Compass.interactivePrimary variant
//   - etlPipelines orange → Color.Compass.gold
//   - trainedModels pink → Color.Compass.coral
// - Card fill Color.white.opacity(0.05) → Color.Compass.surfaceElevated
// - Card border Color.white.opacity(0.1) → Color.Compass.borderDefault
// - Capsule fill .dataWarsAccent.opacity(0.2) → Color.Compass.interactivePrimary.opacity(0.2)
// - Trade panel Color(red: 0.12, green: 0.14, blue: 0.18) → Color.Compass.surfacePrimary
// - Trade panel border asset.accentColor.opacity(0.3) → Color.Compass.borderDefault
// - Buy button .dataWarsAccent → Color.Compass.interactivePrimary
// - Sell button .dataWarsProfit → Color.Compass.olive
// - .white text → Color.Compass.textPrimary
// - .white.opacity(0.4/.5) → Color.Compass.textSecondary
// - .white.opacity(0.3) disabled → Color.Compass.textSecondary
// ─── Typography ───
// - .system(size: 28) emoji → keep (emoji sizing)
// - .system(size: 14, weight: .semibold) asset name → Font.Compass.caption
// - .system(size: 10) price range / indicator → Font.Compass.eyebrow
// - .system(size: 12, weight: .medium/.bold) owned count → Font.Compass.caption
// - .system(size: 16, weight: .bold) price / trade button → Font.Compass.body
// - .system(size: 32, weight: .bold) quantity → Font.Compass.sectionTitle
// - .system(size: 24, weight: .black) total cost → Font.Compass.cardTitle
// - .system(size: 24) emoji in trade panel → keep
// - .system(size: 11) "of N max" → Font.Compass.eyebrow
// ─── Spacing ───
// - padding(.horizontal, 16) → CGFloat.Compass.base
// - padding(.bottom, 12) → CGFloat.Compass.md
// - LazyVStack spacing: 8 → CGFloat.Compass.sm
// - HStack spacing: 12 → CGFloat.Compass.md
// - HStack spacing: 16 → CGFloat.Compass.base
// - HStack spacing: 6 → CGFloat.Compass.xs + CGFloat.Compass.xxs
// - HStack spacing: 4 → CGFloat.Compass.xs
// - padding(.horizontal, 16) on rows → CGFloat.Compass.base
// - padding(.vertical, 12) → CGFloat.Compass.md
// - padding(.horizontal, 8) capsule → CGFloat.Compass.sm
// - padding(.vertical, 4) capsule → CGFloat.Compass.xs
// - padding(.horizontal, 12) MAX button → CGFloat.Compass.md
// - padding(.vertical, 6) MAX button → CGFloat.Compass.xs + CGFloat.Compass.xxs
// - padding(.horizontal, 24) buy/sell → CGFloat.Compass.xl
// - padding(.vertical, 12) buy/sell → CGFloat.Compass.md
// - padding(20) trade panel → CGFloat.Compass.lg
// - padding(.bottom, 8) → CGFloat.Compass.sm
// ─── Radii ───
// - cornerRadius: 12 → CGFloat.CompassRadius.md
// - cornerRadius: 20 → CGFloat.CompassRadius.xl
// - Capsule → keep (pill shape)
// ─── Shadows ───
// - No explicit shadows, but consider adding .compassShadow(.sm) to trade panel
// ─── Animations ───
// - .easeInOut(duration: 0.15) → Animation.Compass.snappy
// ─── Haptics ───
// - Add .sensoryFeedback(.impact(.light), trigger:) on quantity change
// - Add .sensoryFeedback(.success, trigger:) on successful buy/sell
// - Add .sensoryFeedback(.selection, trigger:) on asset row selection

import SwiftUI

struct DataWarsMarketView: View {
    @Bindable var game: DataWarsGameLogic
    @State private var selectedAsset: DataAsset? = nil
    @State private var isBuying: Bool = true
    @State private var quantity: Int = 1

    var body: some View {
        VStack(spacing: 0) {
            // Buy/Sell Toggle
            Picker("Mode", selection: $isBuying) {
                Text("Buy").tag(true)
                Text("Sell").tag(false)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .onChange(of: isBuying) { _, _ in
                selectedAsset = nil
                quantity = 1
            }

            // Asset List
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(DataAsset.allCases) { asset in
                        AssetRow(
                            asset: asset,
                            price: game.currentPrices[asset] ?? asset.basePrice,
                            owned: game.inventory[asset] ?? 0,
                            isSelected: selectedAsset == asset,
                            isBuying: isBuying,
                            onTap: {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    if selectedAsset == asset {
                                        selectedAsset = nil
                                    } else {
                                        selectedAsset = asset
                                        quantity = 1
                                    }
                                }
                            }
                        )
                    }
                }
                .padding(.horizontal, 16)
            }

            // Trade Panel
            if let asset = selectedAsset {
                TradePanel(
                    asset: asset,
                    price: game.currentPrices[asset] ?? asset.basePrice,
                    isBuying: isBuying,
                    quantity: $quantity,
                    maxQuantity: isBuying ? game.maxBuyable(asset: asset) : game.maxSellable(asset: asset),
                    onTrade: {
                        let success: Bool
                        if isBuying {
                            success = game.buy(asset: asset, quantity: quantity)
                        } else {
                            success = game.sell(asset: asset, quantity: quantity)
                        }
                        if success {
                            // Reset after trade
                            if !isBuying && (game.inventory[asset] ?? 0) == 0 {
                                selectedAsset = nil
                            }
                            quantity = 1
                        }
                    },
                    onCancel: {
                        withAnimation {
                            selectedAsset = nil
                        }
                    }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
}

// MARK: - Asset Row

struct AssetRow: View {
    let asset: DataAsset
    let price: Int
    let owned: Int
    let isSelected: Bool
    let isBuying: Bool
    let onTap: () -> Void

    private var indicator: PriceIndicator {
        PriceIndicator.forPrice(price, asset: asset)
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Emoji
                Text(asset.emoji)
                    .font(.system(size: 28))
                    .frame(width: 40)

                // Name and price indicator
                VStack(alignment: .leading, spacing: 2) {
                    Text(asset.rawValue)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)

                    HStack(spacing: 4) {
                        Text(indicator.symbol)
                            .font(.system(size: 10))
                            .foregroundColor(indicator.color)
                        Text(priceRange)
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.4))
                    }
                }

                Spacer()

                // Owned count
                if owned > 0 {
                    Text("×\(owned)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.dataWarsAccent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(Color.dataWarsAccent.opacity(0.2))
                        )
                }

                // Price
                Text(formatCurrency(price))
                    .font(.system(size: 16, weight: .bold).monospacedDigit())
                    .foregroundColor(isBuying ? (indicator == .low ? .dataWarsProfit : .white) : (indicator == .high ? .dataWarsProfit : .white))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? asset.accentColor.opacity(0.15) : Color.white.opacity(0.05)) // TODO: [Compass] → Color.Compass.surfaceElevated
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? asset.accentColor.opacity(0.5) : Color.white.opacity(0.1), lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var priceRange: String {
        "\(asset.basePriceRange.lowerBound)-\(asset.basePriceRange.upperBound)"
    }

    private func formatCurrency(_ value: Int) -> String {
        "$\(value)"
    }
}

// MARK: - Trade Panel

struct TradePanel: View {
    let asset: DataAsset
    let price: Int
    let isBuying: Bool
    @Binding var quantity: Int
    let maxQuantity: Int
    let onTrade: () -> Void
    let onCancel: () -> Void

    private var totalCost: Int {
        price * quantity
    }

    private var canTrade: Bool {
        quantity > 0 && quantity <= maxQuantity
    }

    var body: some View {
        VStack(spacing: 16) {
            // Asset info
            HStack {
                Text(asset.emoji)
                    .font(.system(size: 24))
                Text(asset.rawValue)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                Button(action: onCancel) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.white.opacity(0.4))
                }
            }

            // Quantity selector
            HStack(spacing: 16) {
                Button(action: { if quantity > 1 { quantity -= 1 } }) {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 32))
                        .foregroundColor(quantity > 1 ? .white : .white.opacity(0.3))
                }
                .disabled(quantity <= 1)

                VStack(spacing: 2) {
                    Text("\(quantity)")
                        .font(.system(size: 32, weight: .bold).monospacedDigit())
                        .foregroundColor(.white)
                    Text("of \(maxQuantity) max")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.5))
                }
                .frame(width: 100)

                Button(action: { if quantity < maxQuantity { quantity += 1 } }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 32))
                        .foregroundColor(quantity < maxQuantity ? .white : .white.opacity(0.3))
                }
                .disabled(quantity >= maxQuantity)

                Spacer()

                // Max button
                Button(action: { quantity = maxQuantity }) {
                    Text("MAX")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.dataWarsAccent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .stroke(Color.dataWarsAccent, lineWidth: 1)
                        )
                }
                .disabled(maxQuantity == 0)
            }

            // Total and Trade button
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Total")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.5))
                    Text("$\(totalCost)")
                        .font(.system(size: 24, weight: .black).monospacedDigit())
                        .foregroundColor(isBuying ? .dataWarsLoss : .dataWarsProfit)
                }

                Spacer()

                Button(action: onTrade) {
                    HStack(spacing: 6) {
                        Image(systemName: isBuying ? "cart.badge.plus" : "banknote")
                            .font(.system(size: 16, weight: .semibold))
                        Text(isBuying ? "Buy" : "Sell")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(
                        Capsule()
                            .fill(canTrade ? (isBuying ? Color.dataWarsAccent : Color.dataWarsProfit) : Color.gray) // TODO: [Compass] → Color.Compass.interactivePrimary / Color.Compass.olive
                    )
                }
                .disabled(!canTrade)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 0.12, green: 0.14, blue: 0.18)) // TODO: [Compass] → Color.Compass.surfacePrimary
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(asset.accentColor.opacity(0.3), lineWidth: 1)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
}
