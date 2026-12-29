import SwiftUI
#if canImport(UserNotifications)
import UserNotifications
#endif

/// A friendly note from the realms. Off until the player asks for it, at most two at a time, never at night and never repeated.
struct ReminderNote: Equatable {
    let id: String
    let title: String
    let words: String
    let date: Date

    static let hearts = "sr.note.hearts", treasure = "sr.note.treasure"

    /// What is worth telling when the player leaves now.
    static func plan(at now: Date, missingHearts: Int, secondsToNextHeart: Int, hasEndlessLives: Bool, treasureIsWaiting: Bool, calendar: Calendar = .current) -> [ReminderNote] {
        var notes: [ReminderNote] = []
        // One heart is back soon anyway; a note is only for a player who is running out.
        if missingHearts > 1, !hasEndlessLives {
            let full = now.addingTimeInterval(TimeInterval(secondsToNextHeart + (missingHearts - 1) * 1_800))
            notes.append(ReminderNote(id: hearts, title: "Your hearts are full", words: "The road goes on whenever you like.", date: awake(full, calendar)))
        }
        // Tomorrow evening, once. If the treasure stays there, nobody asks again.
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now), let evening = calendar.date(bySettingHour: 18, minute: 30, second: 0, of: tomorrow) {
            notes.append(ReminderNote(id: treasure, title: treasureIsWaiting ? "Your treasure is still waiting" : "A new treasure has arrived", words: "Nothing is lost if you come another day.", date: evening))
        }
        return notes
    }

    /// Between nine in the evening and nine in the morning phones stay quiet; the note waits for the morning.
    static func awake(_ date: Date, _ calendar: Calendar) -> Date {
        let hour = calendar.component(.hour, from: date)
        guard hour >= 21 || hour < 9 else { return date }
        let day = hour >= 21 ? calendar.date(byAdding: .day, value: 1, to: date) ?? date : date
        return calendar.date(bySettingHour: 9, minute: 10, second: 0, of: day) ?? date
    }
}

@MainActor
final class Reminders: ObservableObject {
    static let shared = Reminders()
    static let key = "sr.reminders"

    @Published private(set) var isOn = UserDefaults.standard.bool(forKey: Reminders.key)
    /// iOS said no, or the player did, in the system's own question or settings.
    @Published private(set) var isRefused = false

    /// iOS is asked for permission only here, right after the player has switched the reminders on.
    func set(_ wanted: Bool) async {
        guard wanted else { keep(false); clear(); return }
        #if canImport(UserNotifications)
        let allowed = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
        isRefused = !allowed
        keep(allowed)
        #else
        keep(true)
        #endif
    }

    private func keep(_ value: Bool) {
        isOn = value
        UserDefaults.standard.set(value, forKey: Self.key)
    }

    /// The player may have changed his mind in the settings of iOS. The switch always tells the truth.
    func check() async {
        #if canImport(UserNotifications)
        guard isOn || isRefused else { return }
        let answer = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        if answer == .denied { isRefused = true; keep(false) } else { isRefused = false }
        #endif
    }

    /// The player is here: old notes go away.
    func clear() {
        #if canImport(UserNotifications)
        let centre = UNUserNotificationCenter.current(), notes = [ReminderNote.hearts, ReminderNote.treasure]
        centre.removePendingNotificationRequests(withIdentifiers: notes)
        centre.removeDeliveredNotifications(withIdentifiers: notes)
        #endif
    }

    /// The player leaves.
    func leave(_ game: GameSession) {
        guard isOn else { return }
        clear()
        #if canImport(UserNotifications)
        for note in ReminderNote.plan(at: .now, missingHearts: game.maxLives - game.lives, secondsToNextHeart: game.nextLifeSeconds, hasEndlessLives: game.hasEndlessLives, treasureIsWaiting: game.canClaimDailyReward) {
            let content = UNMutableNotificationContent()
            content.title = note.title
            content.body = note.words
            content.sound = .default
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: note.date)
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: note.id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: time, repeats: false)))
        }
        #endif
    }
}

/// The switch for the reminders, on the Daily Reward page and in the settings.
struct ReminderSwitch: View {
    @ObservedObject private var reminders = Reminders.shared
    var identifier = "reminders.toggle"
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            GameHaptics.impact(.light)
            // iOS asks only once. After a no, only its own settings can change the answer.
            if reminders.isRefused, let settings = URL(string: UIApplication.openSettingsURLString) { openURL(settings) } else { Task { await reminders.set(!reminders.isOn) } }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: reminders.isOn ? "bell.fill" : "bell.slash")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(reminders.isOn ? Color(red: 0.86, green: 0.52, blue: 0.08) : StoryPalette.inkSoft)
                Text(reminders.isRefused ? "Allow notifications in iOS Settings" : reminders.isOn ? "Reminders are on" : "Remind me")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(StoryPalette.ink)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(StoryRowSurface())
            .contentShape(Rectangle())
        }
        .buttonStyle(StoryPressStyle())
        .accessibilityLabel("Reminders")
        .accessibilityValue(reminders.isOn ? "On" : "Off")
        .accessibilityHint("A note when your hearts are full or a treasure waits. Never at night.")
        .accessibilityIdentifier(identifier)
    }
}
