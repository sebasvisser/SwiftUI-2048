//
//  WordleKeyboardView.swift
//  SwiftUI2048
//
//  Virtual keyboard for Wordle game input.
//

import SwiftUI

struct WordleKeyboardView: View {
    @ObservedObject var gameLogic: WordleGameLogic

    private let topRow = ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"]
    private let middleRow = ["A", "S", "D", "F", "G", "H", "J", "K", "L"]
    private let bottomRow = ["ENTER", "Z", "X", "C", "V", "B", "N", "M", "⌫"]

    var body: some View {
        VStack(spacing: 8) {
            keyboardRow(topRow)
            keyboardRow(middleRow)
            keyboardRow(bottomRow)
        }
        .padding(.horizontal, 6)
    }

    private func keyboardRow(_ keys: [String]) -> some View {
        HStack(spacing: 6) {
            ForEach(keys, id: \.self) { key in
                KeyboardKeyView(
                    key: key,
                    state: keyState(for: key),
                    action: { gameLogic.handleKeyPress(key) }
                )
            }
        }
    }

    private func keyState(for key: String) -> LetterState? {
        guard key.count == 1, let char = key.first else {
            return nil
        }
        return gameLogic.keyboardStates[char]
    }
}

struct KeyboardKeyView: View {
    let key: String
    let state: LetterState?
    let action: () -> Void

    @State private var isPressed = false

    private var isSpecialKey: Bool {
        key == "ENTER" || key == "⌫"
    }

    private var keyWidth: CGFloat {
        switch key {
        case "ENTER": return 56
        case "⌫": return 44
        default: return 32
        }
    }

    var body: some View {
        Button(action: {
            action()
        }) {
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(backgroundColor)

                if key == "⌫" {
                    Image(systemName: "delete.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                } else {
                    Text(key)
                        .font(.system(size: isSpecialKey ? 11 : 16, weight: .semibold))
                        .foregroundColor(.white)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(width: keyWidth, height: 50)
        }
        .buttonStyle(KeyboardButtonStyle())
    }

    private var backgroundColor: Color {
        if let state = state {
            return Color.forLetterState(state)
        }
        return Color.wordleKeyDefault
    }
}

struct KeyboardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

#if DEBUG
struct WordleKeyboardView_Previews: PreviewProvider {
    static var previews: some View {
        WordleKeyboardView(gameLogic: WordleGameLogic())
            .padding()
            .background(Color.black)
            .previewLayout(.sizeThatFits)
    }
}
#endif
