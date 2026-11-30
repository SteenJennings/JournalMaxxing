import SwiftUI

/// A debug-only on-screen toast: when something breaks during field
/// testing, the failure shows up on the phone the second it happens
/// instead of hiding in the diagnostics log until someone shares it.
///
/// Debug only by design (`#if DEBUG`): Steen runs the app from Xcode,
/// which is a Debug build, so he sees them; a Release build never
/// shows them. The log is still the durable record — the toast is just
/// the immediate signal, and every toast site also writes a Log.event.
///
/// The toast never intercepts taps (`.allowsHitTesting(false)` in the
/// overlay) and clears itself after 4 seconds. A newer toast replaces
/// an older one; the generation counter keeps a stale clear from
/// wiping a fresh message.
@MainActor
final class ToastCenter: ObservableObject {
    static let shared = ToastCenter()

    @Published private(set) var message: String?

    private var generation = 0

    func show(_ message: String) {
        #if DEBUG
        generation += 1
        let gen = generation
        self.message = message
        Task {
            try? await Task.sleep(for: .seconds(4))
            if generation == gen { self.message = nil }
        }
        #endif
    }
}

/// The toast view itself: a small ink-on-paper pill at the top of the
/// screen. Kept deliberately quiet — it's a debug signal, not chrome.
struct DebugToastView: View {
    @ObservedObject var center: ToastCenter

    var body: some View {
        if let message = center.message {
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Theme.card, in: Capsule())
                .overlay(Capsule().stroke(Theme.ink.opacity(0.15)))
                .shadow(color: .black.opacity(0.12), radius: 6, x: 0, y: 2)
                .padding(.top, 8)
                .allowsHitTesting(false)
        }
    }
}
