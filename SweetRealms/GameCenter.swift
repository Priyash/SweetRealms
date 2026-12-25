import Combine
import Foundation
import GameKit
import UIKit

/// Signing in without a password: Apple's Game Center. It is optional. Everything in the game works
/// without it; with it come leaderboards and achievements.
@MainActor
final class GameCenter: ObservableObject {
    enum Board: String, CaseIterable {
        case stars = "com.priyash.sweetrealms.stars"
        case score = "com.priyash.sweetrealms.score"
        case level = "com.priyash.sweetrealms.level"
    }

    @Published private(set) var isSignedIn = false
    @Published private(set) var playerName = ""
    private var sent: [Board: Int] = [:]
    private var reported: Set<String> = []
    private var latest: Standing?

    /// Shows Apple's own sign-in when it is needed. A player who says no is not asked again by the game.
    func signIn() {
        guard !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
        GKLocalPlayer.local.authenticateHandler = { [weak self] page, _ in
            Task { @MainActor in
                if let page { Self.present(page); return }
                self?.isSignedIn = GKLocalPlayer.local.isAuthenticated
                self?.playerName = GKLocalPlayer.local.isAuthenticated ? GKLocalPlayer.local.displayName : ""
                if let standing = self?.latest { self?.report(standing) }
            }
        }
    }

    /// Sends only what has changed. A result that cannot be sent now goes with the next one.
    func report(_ standing: Standing) {
        latest = standing
        guard isSignedIn else { return }
        for (board, value) in standing.scores where value > (sent[board] ?? 0) {
            Task {
                do {
                    try await GKLeaderboard.submitScore(value, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [board.rawValue])
                    sent[board] = max(value, sent[board] ?? 0)
                } catch {}
            }
        }
        let progress = standing.achievements.filter { !reported.contains("\($0.key) \(Int($0.value))") }
        guard !progress.isEmpty else { return }
        let achievements = progress.map { id, percent -> GKAchievement in
            let achievement = GKAchievement(identifier: id)
            achievement.percentComplete = percent
            achievement.showsCompletionBanner = true
            return achievement
        }
        Task {
            do {
                try await GKAchievement.report(achievements)
                reported.formUnion(progress.map { "\($0.key) \(Int($0.value))" })
            } catch {}
        }
    }

    func showLeaderboards() { GKAccessPoint.shared.trigger(state: .leaderboards) {} }

    private static func present(_ page: UIViewController) {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive }
        var top = scene?.windows.first(where: \.isKeyWindow)?.rootViewController
        while let next = top?.presentedViewController { top = next }
        top?.present(page, animated: true)
    }
}

extension Standing {
    var scores: [GameCenter.Board: Int] { [.stars: stars, .score: score, .level: levels] }
}
