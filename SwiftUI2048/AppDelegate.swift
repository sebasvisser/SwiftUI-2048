//
//  AppDelegate.swift
//  SwiftUI2048
//
//  Created by Hongyu on 6/5/19.
//  Copyright © 2019 Cyandev. All rights reserved.
//

import UIKit
import SwiftUI

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {

    let gameLogic = GameLogic()
    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        return true
    }

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func applicationWillTerminate(_ application: UIApplication) {
        // Called when the application is about to terminate. Save data if appropriate. See also applicationDidEnterBackground:.
    }
    
    @objc func newGame(_ sender: AnyObject?) {
        withTransaction(Transaction(animation: .spring())) {
            gameLogic.newGame()
        }
    }
    
    override func buildMenu(with builder: UIMenuBuilder) {
        builder.remove(menu: .edit)
        builder.remove(menu: .format)
        builder.remove(menu: .view)
        
        builder.replaceChildren(ofMenu: .file) { oldChildren in
            var newChildren = oldChildren
            let newGameItem = UIKeyCommand(input: "N", modifierFlags: .command, action: #selector(newGame(_:)))
            newGameItem.title = "New Game"
            newChildren.insert(newGameItem, at: 0)
            return newChildren
        }
    }
    
#if targetEnvironment(macCatalyst)
    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        guard let key = presses.first?.key else {
            super.pressesBegan(presses, with: event)
            return
        }

        let direction: GameLogic.Direction?
        switch key.keyCode {
        case .keyboardDownArrow:
            direction = .down
        case .keyboardLeftArrow:
            direction = .left
        case .keyboardRightArrow:
            direction = .right
        case .keyboardUpArrow:
            direction = .up
        default:
            direction = nil
        }

        guard let resolved = direction else {
            // Let the responder chain handle everything we don't own.
            super.pressesBegan(presses, with: event)
            return
        }

        withTransaction(Transaction(animation: .spring())) {
            gameLogic.move(resolved)
        }
    }
#endif

}

