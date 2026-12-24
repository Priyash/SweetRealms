import GameCore
import SwiftUI

@main
struct SweetRealmsApp: App {
    @StateObject private var store = StoreManager()
    @StateObject private var consentManager = ConsentManager()

    /// Hand a downloaded level file to `levelStore.install(_:)`; it is checked, kept and used from the next launch.
    static let levelStore = LevelCatalogStore(folder: URL.applicationSupportDirectory.appendingPathComponent("SweetRealms", isDirectory: true))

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
        // Levels that arrived since the last launch take effect now, before any level opens.
        if !arguments.contains("--uitesting") { LevelDesign.use(Self.levelStore.current()) }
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
