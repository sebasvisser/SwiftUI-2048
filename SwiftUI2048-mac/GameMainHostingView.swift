//
//  GameMainHostingView.swift
//  2048
//
//  Created by Hongyu on 6/9/19.
//  Copyright © 2019 Cyandev. All rights reserved.
//

import SwiftUI

struct GameViewWrapper : View {

    let gameLogic: GameLogic

    var body: some View {
        GameView()
            .environmentObject(gameLogic)
    }

}

class GameMainHostingView: NSHostingView<GameViewWrapper> {

    private let gameLogic: GameLogic

    init() {
        let gameLogic = GameLogic()
        self.gameLogic = gameLogic
        super.init(rootView: GameViewWrapper(gameLogic: gameLogic))
    }
    
    @objc required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    required init(rootView: GameViewWrapper) {
        fatalError("init(rootView:) should not be called directly")
    }
    
    override var acceptsFirstResponder: Bool {
        return true
    }
    
    override var mouseDownCanMoveWindow: Bool {
        return true
    }
    
    override func keyDown(with event: NSEvent) {
        guard !event.isARepeat else {
            return
        }
        
        // ANSI keyboard arrow-key codes.
        let direction: GameLogic.Direction?
        switch event.keyCode {
        case 123:
            direction = .left
        case 124:
            direction = .right
        case 125:
            direction = .down
        case 126:
            direction = .up
        default:
            direction = nil
        }

        guard let resolved = direction else {
            // Preserve the responder chain for keys we don't own.
            super.keyDown(with: event)
            return
        }

        withTransaction(Transaction(animation: .spring())) {
            gameLogic.move(resolved)
        }
    }
    
    func newGame() {
        withTransaction(Transaction(animation: .spring())) {
            gameLogic.newGame()
        }
    }
    
}
