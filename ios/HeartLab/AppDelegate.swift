import UIKit
import SwiftUI

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        let hosting = UIHostingController(rootView: ContentView())
        hosting.view.backgroundColor = UIColor(red: 0.965, green: 0.969, blue: 0.984, alpha: 1)
        window.rootViewController = hosting
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}
