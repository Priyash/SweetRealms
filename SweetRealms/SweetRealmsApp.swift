import SwiftUI

@main
struct SweetRealmsApp: App {
    @StateObject private var store = StoreManager()

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--uitesting-first-launch") {
            UserDefaults.standard.removeObject(forKey: "sr.tutorial.completed")
        } else if arguments.contains("--uitesting-complete-tutorial") {
            UserDefaults.standard.set(true, forKey: "sr.tutorial.completed")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
