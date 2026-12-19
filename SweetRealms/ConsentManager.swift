import Foundation
import Combine
import UserMessagingPlatform

@MainActor
final class ConsentManager: ObservableObject {
    private static let GoogleTestApplicationID = "ca-app-pub-3940256099942544~1458002511"

    @Published private(set) var isReady = false
    @Published private(set) var canRequestAds = false
    @Published private(set) var isPrivacyOptionsRequired = false
    @Published private(set) var lastError: String?

    private var didGatherConsent = false
    private var hasStartedGatheringConsent = false

    /// Refresh consent on every app launch and present any required form before
    /// an ad adapter is allowed to initialize or request an ad.
    func gatherConsent() async {
        guard !hasStartedGatheringConsent else { return }
        hasStartedGatheringConsent = true

        // UI automation must not present a live UMP web form over the app.
        // Consent remains fail-closed: no ad requests are permitted in tests.
        if ProcessInfo.processInfo.arguments.contains("--uitesting") {
            canRequestAds = false
            isPrivacyOptionsRequired = false
            isReady = true
            didGatherConsent = true
            return
        }

        guard hasConfiguredPublisherApplicationID else {
            // Fail closed: the repository currently contains Google's test app ID.
            // Release ads remain disabled until a real publisher app ID is supplied.
            refreshStatus()
            isReady = true
            return
        }

        let parameters = RequestParameters()
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--uitesting-ump-eea") {
            let debugSettings = DebugSettings()
            debugSettings.geography = .EEA
            parameters.debugSettings = debugSettings
        }
        #endif

        await withCheckedContinuation { continuation in
            ConsentInformation.shared.requestConsentInfoUpdate(with: parameters) { [weak self] error in
                Task { @MainActor in
                    guard let self else {
                        continuation.resume()
                        return
                    }

                    if let error {
                        self.lastError = error.localizedDescription
                    } else {
                        do {
                            try await ConsentForm.loadAndPresentIfRequired(from: nil)
                            self.lastError = nil
                        } catch {
                            self.lastError = error.localizedDescription
                        }
                    }

                    self.refreshStatus()
                    self.isReady = true
                    self.didGatherConsent = true
                    continuation.resume()
                }
            }
        }
    }

    func presentPrivacyOptionsForm() async {
        guard didGatherConsent, isPrivacyOptionsRequired else { return }
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from: nil)
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
        refreshStatus()
    }

    private var hasConfiguredPublisherApplicationID: Bool {
        guard let applicationID = Bundle.main.object(
            forInfoDictionaryKey: "GADApplicationIdentifier"
        ) as? String, !applicationID.isEmpty else {
            return false
        }

        #if DEBUG
        return true
        #else
        return applicationID != Self.GoogleTestApplicationID
        #endif
    }

    private func refreshStatus() {
        canRequestAds = hasConfiguredPublisherApplicationID
            && ConsentInformation.shared.canRequestAds
        isPrivacyOptionsRequired = hasConfiguredPublisherApplicationID
            && ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }
}
