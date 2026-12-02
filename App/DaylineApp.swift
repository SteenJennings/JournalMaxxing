
import SwiftUI
import SwiftData
import UIKit

@main
struct DaylineApp: App {
    // The container is built explicitly (not via the modifier) so a
    // store that fails to open gets the move-aside-and-retry fallback in
    // JournalStore instead of crashing the launch.
    private let container: ModelContainer = {
        let c = JournalStore.makeContainer()
        JournalMaintenance.dedupeDuplicates(in: c.mainContext)
        return c
    }()

    init() {
        Log.event("App", "launched on iOS \(UIDevice.current.systemVersion)")
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
    }
}

struct ContentView: View {
    @StateObject private var toastCenter = ToastCenter.shared
    @Environment(\.scenePhase) private var scenePhase
    /// Dictation (BACKLOG 5): presented when the Dictate App Intent
    /// runs — from Shortcuts, the Action Button, or anywhere else.
    @State private var showDictation = false

    var body: some View {
        TabView {
            TodayView()
                .onAppear { Log.event("UI", "tab Today") }
                .tabItem { Label("Today", systemImage: "mic.fill") }
            JournalFeedView()
                .onAppear { Log.event("UI", "tab Journal") }
                .tabItem { Label("Journal", systemImage: "book.pages") }
            TimelineView()
                .onAppear { Log.event("UI", "tab Year") }
                .tabItem { Label("Year", systemImage: "calendar") }
            TrendsView()
                .onAppear { Log.event("UI", "tab Trends") }
                .tabItem { Label("Trends", systemImage: "chart.line.uptrend.xyaxis") }
            DataView()
                .onAppear { Log.event("UI", "tab Data") }
                .tabItem { Label("Data", systemImage: "externaldrive") }
        }
        // Ink only: the tab bar is chrome, and ink marks the thing
        // that matters (mic, selected day, favorite mark).
        .tint(Theme.ink)
        // Debug toast overlay: failures surface on screen the moment
        // they happen (Debug builds only — ToastCenter.show is a
        // no-op in Release). Never intercepts taps.
        .overlay(alignment: .top) {
            DebugToastView(center: toastCenter)
        }
        .fullScreenCover(isPresented: $showDictation) {
            DictationView()
        }
        // The intent requests the screen two ways: a notification when
        // the app is already running, and a persisted timestamp when
        // the app cold-launches after the intent ran. Both funnel
        // through consumeIfPending, so one request never presents
        // the screen twice.
        .onReceive(NotificationCenter.default.publisher(for: .dictationRequested)) { _ in
            presentDictationIfRequested()
        }
        .onAppear {
            presentDictationIfRequested()
        }
        .onChange(of: scenePhase) { _, newValue in
            if newValue == .active { presentDictationIfRequested() }
        }
    }

    private func presentDictationIfRequested() {
        if DictationLaunchRequest.shared.consumeIfPending() {
            showDictation = true
            Log.event("Dictation", "opened dictation screen (intent)")
        }
    }
}
