import SwiftUI
import GoogleMobileAds

@main
struct SweetRealmsApp: App {
    init() { MobileAds.shared.start() }

    @StateObject private var store = StoreManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
