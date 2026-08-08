//
//  PKWorldControls.swift
//  SwiftUI2048
//
//  Thalassa — the d-pad and the buttons under the map.
//
//  Held direction repeats, because tapping once per tile across a twenty-tile
//  map is miserable. The repeat is driven by the same TimelineView clock the
//  world uses rather than a Timer, so nothing outlives the view.
//

import SwiftUI

struct PKWorldControls: View {

    let game: PKGameLogic
    let world: TMWorld

    @State private var held: GridDirection?

    var body: some View {
        VStack(spacing: .Compass.md) {
            HStack(alignment: .center, spacing: .Compass.xl) {
                dpad
                Spacer(minLength: 0)
                actions
            }
        }
        .padding(.Compass.base)
        .background(Color.Compass.surfaceElevated)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.Compass.borderSubtle)
                .frame(height: 1)
        }
        // A held direction keeps stepping as long as the finger is down. Checked
        // on the world's own clock so it can never outpace a step in progress.
        .background {
            TimelineView(.animation(paused: held == nil)) { _ in
                Color.clear
                    .onChange(of: world.isStepping) { _, stepping in
                        if !stepping { continueWalking() }
                    }
            }
        }
    }

    // MARK: - D-pad

    private var dpad: some View {
        VStack(spacing: .Compass.xxs) {
            padButton(.up, "chevron.up", "North")
            HStack(spacing: .Compass.xxs) {
                padButton(.left, "chevron.left", "West")
                Color.clear.frame(width: 44, height: 44)
                padButton(.right, "chevron.right", "East")
            }
            padButton(.down, "chevron.down", "South")
        }
    }

    private func padButton(_ direction: GridDirection, _ icon: String, _ name: String) -> some View {
        Button {
            step(direction)
        } label: {
            Image(systemName: icon)
                .font(.Compass.cardSubtitle)
                .foregroundStyle(blocked(direction) ? Color.Compass.textDisabled
                                                    : Color.Compass.textPrimary)
                .frame(width: 44, height: 44)
                .background(Color.Compass.surfaceSecondary,
                            in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Walk \(name.lowercased())")
        .accessibilityValue(blocked(direction) ? "Blocked" : "Clear")
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in held = direction }
                .onEnded { _ in held = nil }
        )
    }

    private func blocked(_ direction: GridDirection) -> Bool {
        !world.canEnter(world.position.stepped(direction))
    }

    private func step(_ direction: GridDirection) {
        guard world.walk(direction) else { return }
        Haptics.impact(.light)
    }

    private func continueWalking() {
        game.didFinishStep()
        guard let held, world.walk(held) else { return }
    }

    // MARK: - Actions

    private var actions: some View {
        VStack(spacing: .Compass.sm) {
            Button {
                Haptics.impact(.medium)
                world.interact()
            } label: {
                actionLabel("Look", icon: "hand.tap")
            }
            .buttonStyle(.plain)
            .accessibilityHint(interactHint)

            Button {
                game.show(.party)
            } label: {
                actionLabel("Party", icon: "list.bullet")
            }
            .buttonStyle(.plain)
        }
    }

    private var interactHint: String {
        if let ahead = world.map.object(at: world.facedPoint) {
            return "Examine the \(ahead.kind) ahead"
        }
        return "Nothing ahead"
    }

    private func actionLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: .Compass.xs) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.Compass.captionStrong)
        .foregroundStyle(Color.Compass.textPrimary)
        .padding(.horizontal, .Compass.base)
        .padding(.vertical, .Compass.sm)
        .background(Color.Compass.surfaceSecondary,
                    in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
    }
}
