//
//  SceneDelegate.swift
//  Aidoku (iOS)
//
//  Created by Skitty on 12/29/21.
//

import UIKit

/// Keeps its name: the scene saved by the installed app asks for this class.
class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    var totalBannerHeight: CGFloat { 0 }

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = SchemaViewController()
        self.window = window
        window.makeKeyAndVisible()
    }
}
