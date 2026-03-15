//
//  DataWarsView.swift
//  SwiftUI2048
//
//  Main view for the Data Wars trading simulation game.
//

// TODO: [Compass] Migrate to Compass Design System (Mediterranean-inspired)
// ─── Colors ───
// - Background gradient (0.10/0.12/0.16 → 0.15/0.17/0.22) → Color.Compass.surfacePrimary
// - .dataWarsAccent (teal) → Color.Compass.interactivePrimary (Mediterranean blue)
// - .dataWarsProfit (green) → Color.Compass.olive (olive grove success)
// - .dataWarsLoss (pink/red) → Color.Compass.coral (warm coral loss)
// - .dataWarsWarning (orange) → Color.Compass.gold (golden warning)
// - .white.opacity(0.5/.6) labels → Color.Compass.textSecondary
// - .white text → Color.Compass.textPrimary
// - .white.opacity(0.05) card fills → Color.Compass.surfaceElevated
// - .white.opacity(0.1) borders → Color.Compass.borderDefault
// - .white.opacity(0.3) divider → Color.Compass.borderDefault
// - .white.opacity(0.4) instructions → Color.Compass.textSecondary
// - Score breakdown panel Color.white.opacity(0.05) → Color.Compass.surfaceElevated
// - Location header border .dataWarsAccent.opacity(0.3) → Color.Compass.borderDefault
// ─── Typography ───
// - .system(size: 48).weight(.black) menu title → custom large, or 2x Font.Compass.sectionTitle
// - .system(size: 28).weight(.black) header title → Font.Compass.sectionTitle
// - .system(size: 22).weight(.black) net worth → Font.Compass.cardTitle
// - .system(size: 20, weight: .bold) location name → Font.Compass.cardTitle
// - .system(size: 18, weight: .bold) button text → Font.Compass.body
// - .system(size: 16, weight: .bold/.medium/.semibold) → Font.Compass.body
// - .system(size: 14, weight: .bold/.medium) → Font.Compass.caption
// - .system(size: 12, weight: .bold/.medium) → Font.Compass.caption
// - .system(size: 11, weight: .medium) → Font.Compass.eyebrow
// - .system(size: 10, weight: .bold) labels → Font.Compass.eyebrow
// ─── Spacing ───
// - padding(.top, 8) → .padding(.top, CGFloat.Compass.sm)
// - padding(.bottom, 8) → .padding(.bottom, CGFloat.Compass.sm)
// - padding(.bottom, 12) → .padding(.bottom, CGFloat.Compass.md)
// - padding(.bottom, 16) → .padding(.bottom, CGFloat.Compass.base)
// - padding(.horizontal, 16) → .padding(.horizontal, CGFloat.Compass.base)
// - padding(.horizontal, 24) → .padding(.horizontal, CGFloat.Compass.xl)
// - padding(.horizontal, 40) → custom
// - padding(.top, 12) → .padding(.top, CGFloat.Compass.md)
// - padding(.vertical, 12) → .padding(.vertical, CGFloat.Compass.md)
// - padding(.vertical, 14) → CGFloat.Compass.md + CGFloat.Compass.xxs
// - padding(.vertical, 16) → .padding(.vertical, CGFloat.Compass.base)
// - padding(20) → CGFloat.Compass.lg
// - VStack spacing: 32 → CGFloat.Compass.xl + CGFloat.Compass.sm
// - VStack spacing: 24 → CGFloat.Compass.xl
// - VStack spacing: 16 → CGFloat.Compass.base
// - VStack spacing: 12 → CGFloat.Compass.md
// - VStack spacing: 8 → CGFloat.Compass.sm
// - HStack spacing: 12 → CGFloat.Compass.md
// - HStack spacing: 8 → CGFloat.Compass.sm
// - HStack spacing: 6 → CGFloat.Compass.xs + CGFloat.Compass.xxs
// ─── Radii ───
// - cornerRadius: 8 → CGFloat.CompassRadius.sm
// - cornerRadius: 12 → CGFloat.CompassRadius.md
// - cornerRadius: 16 → CGFloat.CompassRadius.lg
// ─── Shadows ───
// - .shadow(color: .dataWarsAccent.opacity(0.6), radius: 15) → .compassShadow(.xl) with interactivePrimary
// - .shadow(color: .dataWarsAccent.opacity(0.5), radius: 10) → .compassShadow(.lg)
// - .shadow(color: .dataWarsProfit.opacity(0.5), radius: 8) → .compassShadow(.md) with olive
// - .shadow(color: .dataWarsLoss.opacity(0.5), radius: 15) → .compassShadow(.xl) with coral
// ─── Animations ───
// - .spring() → Animation.Compass.standard
// ─── Haptics ───
// - Add .sensoryFeedback(.success, trigger:) on successful trade
// - Add .sensoryFeedback(.error, trigger:) on game over (lost)
// - Add .sensoryFeedback(.success, trigger:) on game over (won)
// - Add .sensoryFeedback(.impact(.medium), trigger:) on travel
// - Add .sensoryFeedback(.warning, trigger:) on auditor encounter

import SwiftUI

struct DataWarsView: View {
    @State private var game = DataWarsGameLogic()

    var body: some View {
        ZStack {
            // Background (matching other games)
            // TODO: [Compass] → Color.Compass.surfacePrimary gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.10, green: 0.12, blue: 0.16),
                    Color(red: 0.15, green: 0.17, blue: 0.22)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .edgesIgnoringSafeArea(.all)

            VStack(spacing: 0) {
                switch game.gameState {
                case .menu:
                    menuView
                case .playing:
                    gamePlayingView
                case .event(let event):
                    gamePlayingView
                        .overlay(
                            DataWarsEventOverlay(event: event, game: game)
                        )
                case .encounter(let encounter):
                    gamePlayingView
                        .overlay(
                            DataWarsEncounterOverlay(encounter: encounter, game: game)
                        )
                case .gameOver(let won, let finalScore):
                    gameOverView(won: won, finalScore: finalScore)
                }
            }
        }
    }

    // MARK: - Menu View

    private var menuView: some View {
        VStack(spacing: 32) {
            Spacer()

            // Title
            VStack(spacing: 8) {
                Text("DATA WARS")
                    .font(Font.system(size: 48).weight(.black)) // TODO: [Compass] → large display font (2x Font.Compass.sectionTitle)
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color.dataWarsAccent.opacity(0.6), radius: 15) // TODO: [Compass] → Color.Compass.interactivePrimary, .compassShadow(.xl)

                Text("Trade Data. Evade Auditors. Get Rich.")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
            }

            Spacer()

            // Stats
            VStack(spacing: 12) {
                HStack {
                    Text("High Score:")
                        .foregroundColor(.white.opacity(0.5))
                    Text(formatCurrency(game.highScore))
                        .foregroundColor(.dataWarsProfit)
                        .fontWeight(.bold)
                }
                HStack {
                    Text("Games Played:")
                        .foregroundColor(.white.opacity(0.5))
                    Text("\(DataWarsGameLogic.gamesPlayed)")
                        .foregroundColor(.white)
                        .fontWeight(.bold)
                }
            }
            .font(.system(size: 16))

            Spacer()

            // New Game Button
            Button(action: {
                withAnimation(.spring()) {
                    game.newGame()
                }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 20, weight: .bold))
                    Text("New Game")
                        .font(.system(size: 18, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 40)
                .padding(.vertical, 16)
            }
            .buttonStyle(.glass)

            Spacer()

            // Instructions
            VStack(spacing: 8) {
                Text("Buy low, sell high across 6 industries")
                Text("Survive 30 days and maximize net worth")
                Text("Watch out for Data Auditors!")
            }
            .font(.system(size: 12))
            .foregroundColor(.white.opacity(0.4))

            Spacer()
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Game Playing View

    private var gamePlayingView: some View {
        VStack(spacing: 0) {
            // Header
            headerView
                .padding(.top, 8)
                .padding(.bottom, 8)

            // Status bar
            statusBar
                .padding(.horizontal, 16)
                .padding(.bottom, 12)

            // Location header
            locationHeader
                .padding(.horizontal, 16)
                .padding(.bottom, 16)

            // Main content
            DataWarsMarketView(game: game)

            // Bottom action bar
            bottomActionBar
                .padding(.top, 12)
                .padding(.bottom, 16)
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Day counter
            VStack(alignment: .leading, spacing: 2) {
                Text("DAY")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(game.day)/\(DataWarsGameLogic.maxDays)")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(.white)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("Data Wars")
                .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] → Font.Compass.sectionTitle
                .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                .shadow(color: Color.dataWarsAccent.opacity(0.5), radius: 10) // TODO: [Compass] → Color.Compass.interactivePrimary, .compassShadow(.lg)

            Spacer()

            // Net worth
            VStack(alignment: .trailing, spacing: 2) {
                Text("NET")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text(formatCurrency(game.netWorth))
                    .font(Font.system(size: 22).weight(.black))
                    .foregroundColor(game.netWorth >= 0 ? .dataWarsProfit : .dataWarsLoss)
                    .shadow(color: (game.netWorth >= 0 ? Color.dataWarsProfit : Color.dataWarsLoss).opacity(0.5), radius: 8)
            }
            .frame(width: 90, alignment: .trailing)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Status Bar

    private var statusBar: some View {
        HStack(spacing: 12) {
            // Cash
            StatusItem(
                icon: "dollarsign.circle.fill",
                label: "Cash",
                value: formatCurrency(game.cash),
                color: .dataWarsAccent
            )

            // Debt
            StatusItem(
                icon: "exclamationmark.triangle.fill",
                label: "Debt",
                value: formatCurrency(game.debt),
                color: game.debt > DataWarsGameLogic.startingDebt * 5 ? .dataWarsLoss : .dataWarsWarning
            )

            // Health
            StatusItem(
                icon: "heart.fill",
                label: "HP",
                value: "\(game.health)",
                color: game.health > 50 ? .dataWarsProfit : (game.health > 25 ? .dataWarsWarning : .dataWarsLoss)
            )

            // Storage
            StatusItem(
                icon: "externaldrive.fill",
                label: "Storage",
                value: "\(game.inventoryCount)/\(game.storageCapacity)",
                color: .white.opacity(0.7)
            )
        }
    }

    // MARK: - Location Header

    private var locationHeader: some View {
        VStack(spacing: 8) {
            HStack {
                Text(game.currentLocation.emoji)
                    .font(.system(size: 24))
                Text(game.currentLocation.rawValue)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
            }

            if let service = game.currentLocation.specialService {
                HStack(spacing: 6) {
                    Image(systemName: service.icon)
                        .font(.system(size: 12))
                    Text(service.rawValue)
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundColor(.dataWarsAccent)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.dataWarsAccent.opacity(0.3), lineWidth: 1)
        )
    }

    // MARK: - Bottom Action Bar

    private var bottomActionBar: some View {
        HStack(spacing: 12) {
            // Travel button
            NavigationButton(
                icon: "airplane",
                label: "Travel",
                action: {}
            )
            .overlay(
                DataWarsTravelSheet(game: game)
            )

            // Bank/Service button (context-sensitive)
            if let service = game.currentLocation.specialService {
                NavigationButton(
                    icon: service.icon,
                    label: service.rawValue,
                    action: {}
                )
                .overlay(
                    DataWarsServiceSheet(game: game, service: service)
                )
            }

            // Inventory button
            NavigationButton(
                icon: "bag.fill",
                label: "Bag (\(game.inventoryCount))",
                action: {}
            )
            .overlay(
                DataWarsInventorySheet(game: game)
            )
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Game Over View

    private func gameOverView(won: Bool, finalScore: Int) -> some View {
        VStack(spacing: 24) {
            Spacer()

            // Result
            Text(won ? "SUCCESS!" : "GAME OVER")
                .font(Font.system(size: 42).weight(.black)) // TODO: [Compass] → large display font
                .foregroundColor(won ? .dataWarsProfit : .dataWarsLoss) // TODO: [Compass] → Color.Compass.olive / Color.Compass.coral
                .shadow(color: (won ? Color.dataWarsProfit : Color.dataWarsLoss).opacity(0.5), radius: 15) // TODO: [Compass] → .compassShadow(.xl)

            // Message
            Text(won ? "You survived 30 days!" : game.health <= 0 ? "Your health reached zero!" : "Debt exceeded limits!")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.white.opacity(0.7))

            Spacer()

            // Score breakdown
            VStack(spacing: 16) {
                ScoreRow(label: "Final Cash", value: formatCurrency(game.cash))
                ScoreRow(label: "Bank Balance", value: formatCurrency(game.bank))
                ScoreRow(label: "Inventory Value", value: formatCurrency(game.inventoryValue))
                ScoreRow(label: "Debt", value: "-\(formatCurrency(game.debt))", isNegative: true)

                Divider()
                    .background(Color.white.opacity(0.3))

                HStack {
                    Text("Net Worth")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Text(formatCurrency(finalScore))
                        .font(.system(size: 24, weight: .black))
                        .foregroundColor(finalScore >= 0 ? .dataWarsProfit : .dataWarsLoss)
                }

                if finalScore >= game.highScore && finalScore > 0 {
                    Text("NEW HIGH SCORE!")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.dataWarsAccent)
                        .padding(.top, 8)
                }
            }
            .padding(20) // TODO: [Compass] → CGFloat.Compass.lg
            .background(
                RoundedRectangle(cornerRadius: 16) // TODO: [Compass] → CGFloat.CompassRadius.lg
                    .fill(Color.white.opacity(0.05)) // TODO: [Compass] → Color.Compass.surfaceElevated
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16) // TODO: [Compass] → CGFloat.CompassRadius.lg
                    .stroke(Color.white.opacity(0.1), lineWidth: 1) // TODO: [Compass] → Color.Compass.borderDefault
            )
            .padding(.horizontal, 24) // TODO: [Compass] → CGFloat.Compass.xl

            Spacer()

            // Buttons
            VStack(spacing: 12) {
                Button(action: {
                    withAnimation(.spring()) {
                        game.newGame()
                    }
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 18, weight: .bold))
                        Text("Play Again")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.glass)

                Button(action: {
                    withAnimation(.spring()) {
                        game.showMenu()
                    }
                }) {
                    Text("Main Menu")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .padding(.horizontal, 40)

            Spacer()
        }
    }

    // MARK: - Helpers

    private func formatCurrency(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "$\(value)"
    }
}

// MARK: - Supporting Views

struct StatusItem: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 12, weight: .bold).monospacedDigit())
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(color.opacity(0.1))
        )
    }
}

struct NavigationButton: View {
    let icon: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                Text(label)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
        .buttonStyle(.glass)
    }
}

struct ScoreRow: View {
    let label: String
    let value: String
    var isNegative: Bool = false

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.6))
            Spacer()
            Text(value)
                .font(.system(size: 16, weight: .semibold).monospacedDigit())
                .foregroundColor(isNegative ? .dataWarsLoss : .white)
        }
    }
}

// MARK: - Preview

#if DEBUG
struct DataWarsView_Previews: PreviewProvider {
    static var previews: some View {
        DataWarsView()
    }
}
#endif
