//
//  SaltAndRustView.swift
//  SwiftUI2048
//
//  Salt and Rust — root view. Title, character creation, the location scene,
//  and the panels hung off it. All styling comes from Compass tokens.
//

import SwiftUI

struct SaltAndRustView: View {

    @State private var game = SRGameLogic()
    @State private var showJournal = false
    @State private var showInventory = false
    @State private var shopkeeper: SRNPC?

    var body: some View {
        ZStack {
            GameBackground()

            if let error = game.loadError {
                contentError(error)
            } else if let ending = game.ending {
                SREndingView(game: game, ending: ending)
            } else if !game.isPlaying {
                titleScreen
            } else if (game.state?.unspentPoints ?? 0) > 0 {
                characterScreen
            } else {
                nodeScreen
            }
        }
        .overlay {
            if let combat = game.combat {
                SRCombatView(game: game, combat: combat)
                    .transition(.opacity)
            } else if game.isInConversation {
                SRDialogueView(game: game)
                    .transition(.opacity)
            }
        }
        .animation(.Compass.smooth, value: game.isInConversation)
        .animation(.Compass.smooth, value: game.isInCombat)
        .sheet(isPresented: $showJournal) {
            SRJournalView(game: game)
        }
        .sheet(isPresented: $showInventory) {
            SRInventoryView(game: game)
        }
        .sheet(item: $shopkeeper) { npc in
            SRShopView(game: game, npc: npc)
        }
        .navigationTitle("Salt and Rust")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Title

    private var titleScreen: some View {
        VStack(spacing: .Compass.lg) {
            Spacer()

            Text("SALT AND RUST")
                .font(.Compass.heroTitle)
                .tracking(2)
                .foregroundStyle(Color.Compass.textPrimary)
                .multilineTextAlignment(.center)

            Text("Cape Vela has one season left.")
                .font(.Compass.body)
                .foregroundStyle(Color.Compass.textSecondary)
                .multilineTextAlignment(.center)

            Spacer()

            VStack(spacing: .Compass.md) {
                if game.hasSavedGame {
                    Button {
                        game.continueGame()
                    } label: {
                        primaryLabel("CONTINUE")
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    game.newGame()
                } label: {
                    secondaryLabel(game.hasSavedGame ? "NEW RUN" : "BEGIN")
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, .Compass.xxl)
            .padding(.bottom, .Compass.xxxl)
        }
        .padding(.horizontal, .Compass.lg)
    }

    private func primaryLabel(_ text: String) -> some View {
        Text(text)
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

    private func secondaryLabel(_ text: String) -> some View {
        Text(text)
            .font(.Compass.captionStrong)
            .tracking(1.5)
            .foregroundStyle(Color.Compass.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, .Compass.md)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .fill(Color.Compass.surfaceElevated)
            )
    }

    // MARK: - Character creation

    private var characterScreen: some View {
        VStack(alignment: .leading, spacing: .Compass.lg) {
            VStack(alignment: .leading, spacing: .Compass.xs) {
                Text("WHAT YOU ARE GOOD AT")
                    .compassEyebrow()
                Text("You cannot be good at everything. That is the point.")
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textSecondary)
            }

            ForEach(SRSkill.allCases) { skill in
                skillRow(skill)
            }

            Spacer()

            Text("\(game.state?.unspentPoints ?? 0) points remaining")
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textTertiary)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(.Compass.lg)
    }

    private func skillRow(_ skill: SRSkill) -> some View {
        let value = game.state?.skill(skill) ?? 1
        let canRaise = (game.state?.unspentPoints ?? 0) > 0 && value < SRSaveState.maxSkill

        return HStack(spacing: .Compass.md) {
            Image(systemName: skill.icon)
                .font(.Compass.body)
                .foregroundStyle(Color.Compass.interactivePrimary)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text(skill.displayName)
                    .font(.Compass.captionStrong)
                    .tracking(1.2)
                    .foregroundStyle(Color.Compass.textPrimary)
                Text(skill.blurb)
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textSecondary)
            }

            Spacer()

            Text("\(value)")
                .font(.Compass.overviewValue)
                .foregroundStyle(Color.Compass.textPrimary)
                .frame(minWidth: 24)

            Button {
                game.spendPoint(on: skill)
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(canRaise
                                     ? Color.Compass.interactivePrimary
                                     : Color.Compass.interactiveDisabled)
            }
            .buttonStyle(.plain)
            .disabled(!canRaise)
        }
        .padding(.Compass.md)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceElevated)
        )
    }

    // MARK: - Location

    private var nodeScreen: some View {
        VStack(spacing: 0) {
            statusBar

            ScrollView {
                VStack(alignment: .leading, spacing: .Compass.lg) {
                    if let node = game.currentNode {
                        VStack(alignment: .leading, spacing: .Compass.xs) {
                            Text(node.area.uppercased())
                                .compassEyebrow()
                            HStack(spacing: .Compass.sm) {
                                Image(systemName: node.icon)
                                    .font(.Compass.cardTitle)
                                    .foregroundStyle(Color.Compass.interactivePrimary)
                                Text(node.name)
                                    .font(.Compass.sectionTitle)
                                    .foregroundStyle(Color.Compass.textPrimary)
                            }
                        }

                        Text(node.body)
                            .font(.Compass.body)
                            .foregroundStyle(Color.Compass.textSecondary)
                            .lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    ForEach(game.visibleNotes) { note in
                        Text(note.text)
                            .font(.Compass.bodySmall)
                            .foregroundStyle(Color.Compass.textTertiary)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.leading, .Compass.md)
                            .overlay(alignment: .leading) {
                                Rectangle()
                                    .fill(Color.Compass.borderStrong)
                                    .frame(width: 2)
                            }
                    }

                    if !game.presentNPCs.isEmpty {
                        sectionLabel("HERE WITH YOU")
                        ForEach(game.presentNPCs) { npc in
                            npcRow(npc)
                        }
                    }

                    if !game.availableActions.isEmpty {
                        sectionLabel("WHAT YOU CAN DO")
                        ForEach(game.availableActions) { action in
                            actionRow(action)
                        }
                    }

                    if !game.availableExits.isEmpty {
                        sectionLabel("WHERE YOU CAN GO")
                        ForEach(game.availableExits) { exit in
                            exitRow(exit)
                        }
                    }

                    Spacer(minLength: .Compass.xxl)
                }
                .padding(.Compass.lg)
            }
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .compassEyebrow()
            .padding(.top, .Compass.xs)
    }

    private func npcRow(_ npc: SRNPC) -> some View {
        HStack(spacing: .Compass.md) {
            Button {
                game.talk(to: npc)
            } label: {
                HStack(spacing: .Compass.md) {
                    Image(systemName: npc.icon)
                        .font(.Compass.cardTitle)
                        .foregroundStyle(Color.Compass.terracotta)
                        .frame(width: 30)

                    VStack(alignment: .leading, spacing: .Compass.xxs) {
                        Text(npc.name)
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.textPrimary)
                        Text(npc.blurb)
                            .font(.Compass.caption)
                            .foregroundStyle(Color.Compass.textSecondary)
                            .multilineTextAlignment(.leading)
                    }

                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(.plain)

            if !npc.stock.isEmpty {
                Button {
                    shopkeeper = npc
                } label: {
                    Image(systemName: "bag")
                        .font(.Compass.bodySmall)
                        .foregroundStyle(Color.Compass.gold)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Trade with \(npc.name)")
            }
        }
        .padding(.Compass.md)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceElevated)
        )
    }

    private func actionRow(_ action: SRAction) -> some View {
        Button {
            game.perform(action)
        } label: {
            HStack(spacing: .Compass.md) {
                Image(systemName: action.symbol)
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.gold)
                    .frame(width: 30)

                Text(action.label)
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 0)
            }
            .padding(.Compass.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .fill(Color.Compass.surfaceElevated)
            )
        }
        .buttonStyle(.plain)
    }

    private func exitRow(_ exit: SRExit) -> some View {
        Button {
            game.travel(to: exit.to)
        } label: {
            HStack(spacing: .Compass.md) {
                Image(systemName: "arrow.forward")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.interactivePrimary)
                    .frame(width: 30)

                Text(exit.label)
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 0)
            }
            .padding(.Compass.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .fill(Color.Compass.surfaceSecondary)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Status

    private var statusBar: some View {
        HStack(spacing: .Compass.base) {
            statusItem("DAY", value: "\(game.state?.day ?? 1)", tint: Color.Compass.textPrimary)
            statusItem("CISTERN", value: "\(game.state?.cistern ?? 0)", tint: cisternTint)
            statusItem("HEALTH",
                       value: "\(game.state?.health ?? 0)",
                       tint: healthTint)

            Spacer()

            Button {
                showJournal = true
            } label: {
                Image(systemName: "book")
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Journal")

            Button {
                showInventory = true
            } label: {
                Image(systemName: "backpack")
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Inventory and standing")
        }
        .padding(.horizontal, .Compass.lg)
        .padding(.vertical, .Compass.md)
        .background(Color.Compass.surfaceElevated)
    }

    private var cisternTint: Color {
        let level = game.state?.cistern ?? 0
        if level > 60 { return Color.Compass.statusSuccess }
        if level > 30 { return Color.Compass.statusWarning }
        return Color.Compass.statusError
    }

    private var healthTint: Color {
        guard let state = game.state else { return Color.Compass.textPrimary }
        return state.health <= state.maxHealth / 3
            ? Color.Compass.statusError
            : Color.Compass.statusSuccess
    }

    private func statusItem(_ label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: .Compass.xxs) {
            Text(label)
                .font(.Compass.tag)
                .tracking(0.8)
                .foregroundStyle(Color.Compass.textTertiary)
            Text(value)
                .font(.Compass.captionStrong)
                .foregroundStyle(tint)
        }
    }

    // MARK: - Failure

    private func contentError(_ message: String) -> some View {
        VStack(spacing: .Compass.md) {
            Image(systemName: "exclamationmark.triangle")
                .font(.Compass.heroTitle)
                .foregroundStyle(Color.Compass.statusWarning)
            Text("The story could not be loaded.")
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
            Text(message)
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.Compass.xl)
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        SaltAndRustView()
    }
}
#endif
