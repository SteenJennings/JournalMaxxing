import AppIntents
import Foundation

/// Quick capture (BACKLOG 5) as an App Intent — "Build D" from
/// DICTATION_KEYBOARD_FEASIBILITY.md.
///
/// DECISION (2026-12-02): built INSIDE Dayline, not as a standalone
/// app — Dayline already has the transcription + polish pipeline and
/// working free-Provisioning signing, and this is literally BACKLOG
/// item 5. If Steen later wants it standalone, the intent + services
/// move cleanly: nothing here depends on the journal.
///
/// Why an App Intent and not a Widget/extension: intents live in the
/// main app target, need NO extension target and NO new entitlement,
/// so there is no free-provisioning extension-signing question. The
/// intent appears in Shortcuts automatically, so Steen can assign it
/// to the Action Button and run it from anywhere. A Widget Extension
/// / Lock Screen control is the parked follow-up (BACKLOG 5) — it
/// needs a separate extension target and the extension-signing
/// question is still open.
///
/// The intent opens the app (`openAppWhenRun`) because recording
/// audio needs the app in the foreground — a background intent cannot
/// reliably record. It only requests the dictation screen; the screen
/// itself starts recording.
struct DictateIntent: AppIntent {
    static var title: LocalizedStringResource = "Dictate with Dayline"
    static var description = IntentDescription("Open Dayline and start dictating. The cleaned-up text is copied to the clipboard so you can paste it anywhere.")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        // With openAppWhenRun the intent runs in the app process, so
        // this reaches ContentView directly — and the UserDefaults
        // timestamp is the durable half: if the app cold-launches,
        // ContentView picks the pending request up on appear / scene
        // activation instead.
        DictationLaunchRequest.shared.request()
        return .result()
    }
}

/// Makes the intent discoverable: it shows up in the Shortcuts app
/// (and therefore in the Action Button picker) with spoken phrases.
struct DaylineShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: DictateIntent(),
            phrases: ["Dictate in \(.applicationName)", "Start dictating with \(.applicationName)"],
            shortTitle: "Dictate",
            systemImageName: "mic.fill"
        )
    }
}

extension Notification.Name {
    static let dictationRequested = Notification.Name("dayline.dictationRequested")
}

/// Routes an intent run to the dictation screen. Two halves: the
/// in-memory notification (the app is already running) and a
/// UserDefaults timestamp (the app cold-launches after the intent
/// ran — ContentView consumes the pending request on appear and on
/// scene activation). `consumeIfPending` clears it so one request
/// never presents the screen twice.
///
/// Deliberately not @MainActor / ObservableObject: the intent calls
/// `request()` from whatever context `perform()` runs in, and
/// ContentView calls `consumeIfPending()` from UI event handlers.
/// The lock keeps the flag race-free; the notification is posted
/// AFTER unlocking — posting while locked would deadlock, because
/// the observer (ContentView) consumes inside the handler.
final class DictationLaunchRequest {
    static let shared = DictationLaunchRequest()

    private let defaultsKey = "dayline.dictateRequestedAt"
    private let lock = NSLock()
    private var pending = false

    private init() {
        pending = UserDefaults.standard.object(forKey: defaultsKey) != nil
    }

    func request() {
        lock.lock()
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: defaultsKey)
        pending = true
        lock.unlock()
        NotificationCenter.default.post(name: .dictationRequested, object: nil)
    }

    @discardableResult
    func consumeIfPending() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard pending else { return false }
        UserDefaults.standard.removeObject(forKey: defaultsKey)
        pending = false
        return true
    }
}
