//
//  BlockView.swift
//  SwiftUI2048
//
//  Created by Hongyu on 6/5/19.
//  Copyright © 2019 Cyandev. All rights reserved.
//

import SwiftUI

struct BlockView : View {

    // Mediterranean-inspired gradient color scheme using Compass tokens: (gradientStart, gradientEnd, textColor)
    fileprivate let colorScheme: [(Color, Color, Color)] = [
        // 2 - Aegean sky
        (Color.Compass.aegeanLight, Color.Compass.skyPale, Color.Compass.textPrimary),
        // 4 - Terracotta warmth
        (Color.Compass.terracottaLight, Color.Compass.terracotta, Color.Compass.textOnAccent),
        // 8 - Coral sunset
        (Color.Compass.coral, Color.Compass.terracotta, Color.Compass.textOnAccent),
        // 16 - Gold sand
        (Color.Compass.gold, Color.Compass.goldLight, Color.Compass.textOnGold),
        // 32 - Olive grove
        (Color.Compass.oliveLight, Color.Compass.olive, Color.Compass.textOnAccent),
        // 64 - Deep terracotta
        (Color.Compass.terracotta, Color.Compass.terracottaDeep, Color.Compass.textOnAccent),
        // 128 - Bright gold
        (Color.Compass.goldLight, Color.Compass.gold, Color.Compass.textOnGold),
        // 256 - Warm amber
        (Color.Compass.gold, Color.Compass.terracottaLight, Color.Compass.textOnAccent),
        // 512 - Deep olive
        (Color.Compass.olive, Color.Compass.oliveDeep, Color.Compass.textOnAccent),
        // 1024 - Aegean deep
        (Color.Compass.aegean, Color.Compass.navy, Color.Compass.textOnAccent),
        // 2048 - Navy victory
        (Color.Compass.navy, Color.Compass.navyDeep, Color.Compass.textOnAccent),
    ]

    fileprivate let number: Int?

    // This is required to make the Text element be a different
    // instance every time the block is updated. Otherwise, the
    // text will be incorrectly rendered.
    //
    // TODO: File a bug.
    fileprivate let textId: String?

    init(block: IdentifiedBlock) {
        self.number = block.number
        self.textId = "\(block.id):\(block.number)"
    }

    fileprivate init() {
        self.number = nil
        self.textId = ""
    }

    static func blank() -> Self {
        return self.init()
    }

    fileprivate var numberText: String {
        guard let number = number else {
            return ""
        }
        return String(number)
    }

    fileprivate var numberFont: Font {
        let textLength = numberText.count
        if textLength < 3 {
            return .Compass.sectionTitle
        } else if textLength < 4 {
            return .Compass.body
        } else {
            return .Compass.caption
        }
    }

    fileprivate var colorPair: (Color, Color, Color) {
        guard let number = number else {
            // Blank tile
            return (Color.Compass.surfaceElevated,
                    Color.Compass.surfaceElevated,
                    Color.Compass.textSecondary)
        }
        // Clamp instead of crashing: tiles beyond 2048 (4096, 8192, …) reuse the top color.
        let index = max(0, min(Int(log2(Double(number))) - 1, colorScheme.count - 1))
        return colorScheme[index]
    }

    // MARK: Body

    var body: some View {
        ZStack {
            // Vibrant gradient background
            LinearGradient(
                gradient: Gradient(colors: [colorPair.0, colorPair.1]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .zIndex(1)

            Text(numberText)
                .font(numberFont.bold())
                .foregroundStyle(colorPair.2)
                .id(textId!)
                // zIndex is important for removal transition
                .zIndex(1000)
                .transition(AnyTransition.opacity.combined(with: .scale).animation(.Compass.micro))
        }
        .clipped()
        .cornerRadius(.CompassRadius.sm)
        .compassShadow(.sm)
    }

}

// MARK: - Previews

#if DEBUG
struct BlockView_Previews : PreviewProvider {

    static var previews: some View {
        Group {
            ForEach((1...11).map { Int(pow(2, Double($0))) }, id: \.self) { i in
                BlockView(block: IdentifiedBlock(id: 0, number: i))
                    .previewLayout(.sizeThatFits)
            }

            BlockView.blank()
                .previewLayout(.sizeThatFits)
        }
    }

}
#endif
