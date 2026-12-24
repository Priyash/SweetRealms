import Foundation

/// The pages App Review expects to open from the shop and from Help. The two that belong to the
/// publisher come from build settings, so they can change without touching code.
enum LegalLinks {
    /// Apple's standard licence, which applies unless a custom one is entered in App Store Connect.
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")
    static let manageSubscription = URL(string: "https://apps.apple.com/account/subscriptions")
    static var privacy: URL? { configured("SweetRealmsPrivacyPolicyURL") }
    static var support: URL? { configured("SweetRealmsSupportURL") }

    private static func configured(_ key: String) -> URL? {
        guard let text = Bundle.main.object(forInfoDictionaryKey: key) as? String,
              let url = URL(string: text), url.scheme == "https" else { return nil }
        return url
    }
}
