//
//  DataWarsView.swift
//  SwiftUI2048
//
//  Main view for the Data Wars trading simulation game.
//

import SwiftUI

struct DataWarsView: View {
    @State private var game = DataWarsGameLogic()
    /// Guards the one button on this screen that destroys a run.
    @State private var isConfirmingStartOver = false

    var body: some View {
        ZStack {
            Color.Compass.surfacePrimary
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
        VStack(spacing: .Compass.xxl) {
            Spacer()

            // Title
            VStack(spacing: .Compass.sm) {
                Text("DATA WARS")
                    .font(.system(size: 48, weight: .black, design: .serif))
                    .foregroundStyle(Color.Compass.textPrimary)
                    .compassShadow(.xl)

                Text("Trade Data. Evade Auditors. Get Rich.")
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.textSecondary)
            }

            Spacer()

            // Stats
            VStack(spacing: .Compass.md) {
                HStack {
                    Text("High Score:")
                        .foregroundStyle(Color.Compass.textSecondary)
                    Text(formatCurrency(game.highScore))
                        .foregroundStyle(Color.Compass.olive)
                        .fontWeight(.bold)
                }
                HStack {
                    Text("Games Played:")
                        .foregroundStyle(Color.Compass.textSecondary)
                    Text("\(DataWarsGameLogic.gamesPlayed)")
                        .foregroundStyle(Color.Compass.textPrimary)
                        .fontWeight(.bold)
                }
            }
            .font(.Compass.body)

            Spacer()

            // A run left part-way through is offered back first, and is the
            // prominent choice — somebody who put thirty days into a game and
            // came back is here to continue it, not to throw it away.
            if game.hasSavedRun {
                Button(action: {
                    withAnimation(.Compass.standard) {
                        game.resumeSavedRun()
                    }
                }) {
                    HStack(spacing: .Compass.sm) {
                        Image(systemName: "arrow.uturn.forward")
                            .font(.Compass.cardTitle)
                        Text("Continue")
                            .font(.Compass.body)
                    }
                    .foregroundStyle(Color.Compass.textPrimary)
                    .padding(.horizontal, .Compass.xxxl)
                    .padding(.vertical, .Compass.base)
                }
                .buttonStyle(.glass)
                .accessibilityLabel("Continue the run in progress")
            }

            // New Game Button
            Button(action: {
                // Starting fresh throws away a run somebody may be many days
                // into, so it asks first. With nothing saved there is nothing
                // to lose and the game begins straight away.
                if game.hasSavedRun {
                    isConfirmingStartOver = true
                } else {
                    withAnimation(.Compass.standard) { game.newGame() }
                }
            }) {
                HStack(spacing: .Compass.sm) {
                    Image(systemName: "play.fill")
                        .font(.Compass.cardTitle)
                    Text(game.hasSavedRun ? "Start Over" : "New Game")
                        .font(.Compass.body)
                }
                .foregroundStyle(game.hasSavedRun ? Color.Compass.textSecondary
                                                  : Color.Compass.textPrimary)
                .padding(.horizontal, .Compass.xxxl)
                .padding(.vertical, .Compass.base)
            }
            .buttonStyle(.glass)
            .accessibilityLabel(game.hasSavedRun
                                ? "Start over, abandoning the run in progress"
                                : "New game")
            .confirmationDialog("Start over?",
                                isPresented: $isConfirmingStartOver,
                                titleVisibility: .visible) {
                Button("Start Over", role: .destructive) {
                    withAnimation(.Compass.standard) {
                        game.discardSavedRun()
                        game.newGame()
                    }
                }
                Button("Keep Playing", role: .cancel) { }
            } message: {
                Text("This ends the run in progress. It cannot be recovered.")
            }

            Spacer()

            // Instructions
            VStack(spacing: .Compass.sm) {
                Text("Buy low, sell high across 6 industries")
                Text("Survive 30 days and maximize net worth")
                Text("Watch out for Data Auditors!")
            }
            .font(.Compass.label)
            .foregroundStyle(Color.Compass.textTertiary)

            Spacer()
        }
        .padding(.horizontal, .Compass.xl)
    }

    // MARK: - Game Playing View

    private var gamePlayingView: some View {
        VStack(spacing: 0) {
            // Header
            headerView
                .padding(.top, .Compass.sm)
                .padding(.bottom, .Compass.sm)

            // Status bar
            statusBar
                .padding(.horizontal, .Compass.base)
                .padding(.bottom, .Compass.md)

            // Location header
            locationHeader
                .padding(.horizontal, .Compass.base)
                .padding(.bottom, .Compass.base)

            // Main content
            DataWarsMarketView(game: game)

            // Bottom action bar
            bottomActionBar
                .padding(.top, .Compass.md)
                .padding(.bottom, .Compass.base)
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Day counter
            VStack(alignment: .leading, spacing: CGFloat.Compass.xxs) {
                Text("DAY")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(game.day)/\(DataWarsGameLogic.maxDays)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("Data Wars")
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .compassShadow(.lg)

            Spacer()

            // Net worth
            VStack(alignment: .trailing, spacing: CGFloat.Compass.xxs) {
                Text("NET")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text(formatCurrency(game.netWorth))
                    .font(.Compass.cardTitle)
                    .foregroundStyle(game.netWorth >= 0 ? Color.Compass.olive : Color.Compass.coral)
                    .compassShadow(.md)
            }
            .frame(width: 90, alignment: .trailing)
        }
        .padding(.horizontal, .Compass.base)
    }

    // MARK: - Status Bar

    private var statusBar: some View {
        HStack(spacing: .Compass.md) {
            // Cash
            StatusItem(
                icon: "dollarsign.circle.fill",
                label: "Cash",
                value: formatCurrency(game.cash),
                color: Color.Compass.interactivePrimary
            )

            // Debt
            StatusItem(
                icon: "exclamationmark.triangle.fill",
                label: "Debt",
                value: formatCurrency(game.debt),
                color: game.debt > DataWarsGameLogic.startingDebt * 5 ? Color.Compass.coral : Color.Compass.gold
            )

            // Health
            StatusItem(
                icon: "heart.fill",
                label: "HP",
                value: "\(game.health)",
                color: game.health > 50 ? Color.Compass.olive : (game.health > 25 ? Color.Compass.gold : Color.Compass.coral)
            )

            // Storage
            StatusItem(
                icon: "externaldrive.fill",
                label: "Storage",
                value: "\(game.inventoryCount)/\(game.storageCapacity)",
                color: Color.Compass.textSecondary
            )
        }
    }

    // MARK: - Location Header

    private var locationHeader: some View {
        VStack(spacing: .Compass.sm) {
            HStack {
                Text(game.currentLocation.emoji)
                    .font(.system(size: 24))
                Text(game.currentLocation.rawValue)
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
            }

            if let service = game.currentLocation.specialService {
                HStack(spacing: CGFloat.Compass.xs + CGFloat.Compass.xxs) {
                    Image(systemName: service.icon)
                        .font(.Compass.label)
                    Text(service.rawValue)
                        .font(.Compass.label)
                }
                .foregroundStyle(Color.Compass.interactivePrimary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, .Compass.md)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .stroke(Color.Compass.borderDefault, lineWidth: 1)
        )
    }

    // MARK: - Bottom Action Bar

    private var bottomActionBar: some View {
        HStack(spacing: .Compass.md) {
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
        .padding(.horizontal, .Compass.base)
    }

    // MARK: - Game Over View

    private func gameOverView(won: Bool, finalScore: Int) -> some View {
        VStack(spacing: .Compass.xl) {
            Spacer()

            // Result
            Text(won ? "SUCCESS!" : "GAME OVER")
                .font(.system(size: 42, weight: .black, design: .serif))
                .foregroundStyle(won ? Color.Compass.olive : Color.Compass.coral)
                .compassShadow(.xl)

            // Message
            Text(won ? "You survived 30 days!" : game.health <= 0 ? "Your health reached zero!" : "Debt exceeded limits!")
                .font(.Compass.body)
                .foregroundStyle(Color.Compass.textSecondary)

            Spacer()

            // Score breakdown
            VStack(spacing: .Compass.base) {
                ScoreRow(label: "Final Cash", value: formatCurrency(game.cash))
                ScoreRow(label: "Bank Balance", value: formatCurrency(game.bank))
                ScoreRow(label: "Inventory Value", value: formatCurrency(game.inventoryValue))
                ScoreRow(label: "Debt", value: "-\(formatCurrency(game.debt))", isNegative: true)

                Divider()
                    .background(Color.Compass.borderDefault)

                HStack {
                    Text("Net Worth")
                        .font(.Compass.body)
                        .foregroundStyle(Color.Compass.textPrimary)
                    Spacer()
                    Text(formatCurrency(finalScore))
                        .font(.Compass.cardTitle)
                        .foregroundStyle(finalScore >= 0 ? Color.Compass.olive : Color.Compass.coral)
                }

                if finalScore >= game.highScore && finalScore > 0 {
                    Text("NEW HIGH SCORE!")
                        .font(.Compass.captionStrong)
                        .foregroundStyle(Color.Compass.interactivePrimary)
                        .padding(.top, .Compass.sm)
                }
            }
            .padding(.Compass.lg)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.lg)
                    .fill(Color.Compass.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: .CompassRadius.lg)
                    .stroke(Color.Compass.borderDefault, lineWidth: 1)
            )
            .padding(.horizontal, .Compass.xl)

            Spacer()

            // Buttons
            VStack(spacing: .Compass.md) {
                Button(action: {
                    withAnimation(.Compass.standard) {
                        game.newGame()
                    }
                }) {
                    HStack(spacing: .Compass.sm) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.Compass.body)
                        Text("Play Again")
                            .font(.Compass.body)
                    }
                    .foregroundStyle(Color.Compass.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, .Compass.md + .Compass.xxs)
                }
                .buttonStyle(.glass)

                Button(action: {
                    withAnimation(.Compass.standard) {
                        game.showMenu()
                    }
                }) {
                    Text("Main Menu")
                        .font(.Compass.caption)
                        .foregroundStyle(Color.Compass.textSecondary)
                }
            }
            .padding(.horizontal, .Compass.xxxl)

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
        VStack(spacing: .Compass.xs) {
            Image(systemName: icon)
                .font(.Compass.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.Compass.label.monospacedDigit())
                .foregroundStyle(Color.Compass.textPrimary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, .Compass.sm)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.sm)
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
            VStack(spacing: .Compass.xs) {
                Image(systemName: icon)
                    .font(.Compass.cardTitle)
                Text(label)
                    .font(.Compass.eyebrow)
            }
            .foregroundStyle(Color.Compass.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, .Compass.md)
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
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textSecondary)
            Spacer()
            Text(value)
                .font(.Compass.body.monospacedDigit())
                .foregroundStyle(isNegative ? Color.Compass.coral : Color.Compass.textPrimary)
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
