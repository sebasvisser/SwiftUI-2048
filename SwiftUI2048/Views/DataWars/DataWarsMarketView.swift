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
                    .fill(isSelected ? asset.accentColor.opacity(0.15) : Color.white.opacity(0.05))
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
                            .fill(canTrade ? (isBuying ? Color.dataWarsAccent : Color.dataWarsProfit) : Color.gray)
                    )
                }
                .disabled(!canTrade)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(red: 0.12, green: 0.14, blue: 0.18))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(asset.accentColor.opacity(0.3), lineWidth: 1)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
}
