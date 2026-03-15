//
//  DataWarsMarketView.swift
//  SwiftUI2048
//
//  Market view for buying and selling data assets.
//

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
            .padding(.horizontal, .Compass.base)
            .padding(.bottom, .Compass.md)
            .onChange(of: isBuying) { _, _ in
                selectedAsset = nil
                quantity = 1
            }

            // Asset List
            ScrollView {
                LazyVStack(spacing: .Compass.sm) {
                    ForEach(DataAsset.allCases) { asset in
                        AssetRow(
                            asset: asset,
                            price: game.currentPrices[asset] ?? asset.basePrice,
                            owned: game.inventory[asset] ?? 0,
                            isSelected: selectedAsset == asset,
                            isBuying: isBuying,
                            onTap: {
                                withAnimation(.Compass.snappy) {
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
                .padding(.horizontal, .Compass.base)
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
            HStack(spacing: .Compass.md) {
                // Emoji
                Text(asset.emoji)
                    .font(.system(size: 28))
                    .frame(width: 40)

                // Name and price indicator
                VStack(alignment: .leading, spacing: CGFloat.Compass.xxs) {
                    Text(asset.rawValue)
                        .font(.Compass.captionStrong)
                        .foregroundStyle(Color.Compass.textPrimary)

                    HStack(spacing: .Compass.xs) {
                        Text(indicator.symbol)
                            .font(.Compass.eyebrow)
                            .foregroundStyle(indicator.color)
                        Text(priceRange)
                            .font(.Compass.eyebrow)
                            .foregroundStyle(Color.Compass.textTertiary)
                    }
                }

                Spacer()

                // Owned count
                if owned > 0 {
                    Text("×\(owned)")
                        .font(.Compass.label)
                        .foregroundStyle(Color.Compass.interactivePrimary)
                        .padding(.horizontal, .Compass.sm)
                        .padding(.vertical, .Compass.xs)
                        .background(
                            Capsule()
                                .fill(Color.Compass.interactivePrimary.opacity(0.2))
                        )
                }

                // Price
                Text(formatCurrency(price))
                    .font(.Compass.body.monospacedDigit())
                    .foregroundStyle(isBuying ? (indicator == .low ? Color.Compass.olive : Color.Compass.textPrimary) : (indicator == .high ? Color.Compass.olive : Color.Compass.textPrimary))
            }
            .padding(.horizontal, .Compass.base)
            .padding(.vertical, .Compass.md)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .fill(isSelected ? asset.accentColor.opacity(0.15) : Color.Compass.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .stroke(isSelected ? asset.accentColor.opacity(0.5) : Color.Compass.borderDefault, lineWidth: isSelected ? 2 : 1)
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
        VStack(spacing: .Compass.base) {
            // Asset info
            HStack {
                Text(asset.emoji)
                    .font(.system(size: 24))
                Text(asset.rawValue)
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.textPrimary)
                Spacer()
                Button(action: onCancel) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(Color.Compass.textTertiary)
                }
            }

            // Quantity selector
            HStack(spacing: .Compass.base) {
                Button(action: { if quantity > 1 { quantity -= 1 } }) {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(quantity > 1 ? Color.Compass.textPrimary : Color.Compass.textTertiary)
                }
                .disabled(quantity <= 1)

                VStack(spacing: CGFloat.Compass.xxs) {
                    Text("\(quantity)")
                        .font(.Compass.sectionTitle.monospacedDigit())
                        .foregroundStyle(Color.Compass.textPrimary)
                    Text("of \(maxQuantity) max")
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textSecondary)
                }
                .frame(width: 100)

                Button(action: { if quantity < maxQuantity { quantity += 1 } }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(quantity < maxQuantity ? Color.Compass.textPrimary : Color.Compass.textTertiary)
                }
                .disabled(quantity >= maxQuantity)

                Spacer()

                // Max button
                Button(action: { quantity = maxQuantity }) {
                    Text("MAX")
                        .font(.Compass.captionStrong)
                        .foregroundStyle(Color.Compass.interactivePrimary)
                        .padding(.horizontal, .Compass.md)
                        .padding(.vertical, CGFloat.Compass.xs + CGFloat.Compass.xxs)
                        .background(
                            Capsule()
                                .stroke(Color.Compass.interactivePrimary, lineWidth: 1)
                        )
                }
                .disabled(maxQuantity == 0)
            }

            // Total and Trade button
            HStack {
                VStack(alignment: .leading, spacing: CGFloat.Compass.xxs) {
                    Text("Total")
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textSecondary)
                    Text("$\(totalCost)")
                        .font(.Compass.cardTitle.monospacedDigit())
                        .foregroundStyle(isBuying ? Color.Compass.coral : Color.Compass.olive)
                }

                Spacer()

                Button(action: onTrade) {
                    HStack(spacing: CGFloat.Compass.xs + CGFloat.Compass.xxs) {
                        Image(systemName: isBuying ? "cart.badge.plus" : "banknote")
                            .font(.Compass.body)
                        Text(isBuying ? "Buy" : "Sell")
                            .font(.Compass.body)
                    }
                    .foregroundStyle(Color.Compass.textOnAccent)
                    .padding(.horizontal, .Compass.xl)
                    .padding(.vertical, .Compass.md)
                    .background(
                        Capsule()
                            .fill(canTrade ? (isBuying ? Color.Compass.interactivePrimary : Color.Compass.olive) : Color.Compass.interactiveDisabled)
                    )
                }
                .disabled(!canTrade)
            }
        }
        .padding(.Compass.lg)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.xl)
                .fill(Color.Compass.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: .CompassRadius.xl)
                .stroke(Color.Compass.borderDefault, lineWidth: 1)
        )
        .compassShadow(.sm)
        .padding(.horizontal, .Compass.base)
        .padding(.bottom, .Compass.sm)
    }
}
