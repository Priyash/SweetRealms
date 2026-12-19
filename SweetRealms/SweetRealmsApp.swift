import SwiftUI

@main
struct SweetRealmsApp: App {
    @StateObject private var store = StoreManager()
    @StateObject private var consentManager = ConsentManager()

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--uitesting-reset-state") {
            // Each UI journey starts from a clean game save. Keep this scoped to
            // automation so normal player progress is never affected.
            UserDefaults.standard.dictionaryRepresentation().keys
                .filter { $0.hasPrefix("sr.") }
                .forEach { UserDefaults.standard.removeObject(forKey: $0) }
        }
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
                .environmentObject(consentManager)
                .preferredColorScheme(.dark)
                .task { await consentManager.gatherConsent() }
        }
    }
}
