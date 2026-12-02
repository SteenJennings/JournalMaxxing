import SwiftUI
import UIKit

/// Quick-capture dictation (BACKLOG 5, "Build D" from
/// DICTATION_KEYBOARD_FEASIBILITY.md): dictate from anywhere via the
/// App Intent / Action Button, get cleaned-up text on the clipboard,
/// paste it where you were.
///
/// The flow is deliberately clunky — Steen accepts that: there is no
/// API to return to the previous app programmatically, so iOS's own
/// back link ("‹ Notes", top left) is the return path, and the screen
/// says so. Auto-copy on cleanup, Copy button to re-copy.
///
/// Engine seam: the view only uses TranscriptionEngine's surface
/// (transcript / isRecording / errorMessage / statusMessage / start /
/// stop / clearAll). The concrete engine is named in exactly one
/// place — the @StateObject below — so a WhisperKit engine
/// conforming to the same protocol drops in there (BACKLOG 9).
struct DictationView: View {
    enum Phase { case recording, polishing, done, empty }

    @StateObject private var engine = SpeechTranscriberService()
    @StateObject private var summarizer = Summarizer()
    @Environment(\.dismiss) private var dismiss

    @State private var phase: Phase = .recording
    @State private var cleanedText = ""
    @State private var copied = false

    private var wordCount: Int { engine.transcript.split(whereSeparator: { $0.isWhitespace }).count }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Theme.kicker("Dictate").foregroundStyle(Theme.accentText)
                        Text("Say it, paste it.")
                            .font(Theme.display(24)).foregroundStyle(Theme.ink)
                        Text("Record, clean up, copy — then go back to the app you were in and paste.")
                            .font(.caption).foregroundStyle(.secondary)
                        Hairline().padding(.top, 4)
                    }

                    switch phase {
                    case .recording: recordingSection
                    case .polishing: polishingSection
                    case .done: doneSection
                    case .empty: emptySection
                    }
                }
                .padding()
                .padding(.bottom, 80)
            }
            .navigationTitle("Dictate")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        Log.event("Dictation", "tap Done (dismiss)")
                        if engine.isRecording { engine.stop() }
                        dismiss()
                    }
                }
            }
        }
        .onAppear { startRecording() }
        .onDisappear { if engine.isRecording { engine.stop() } }
    }

    // MARK: - Recording

    private var recordingSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let err = engine.errorMessage {
                HStack(alignment: .top, spacing: 6) {
                    Text(err).font(.caption).foregroundStyle(.red)
                    Spacer()
                    Button { engine.clearAll() } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Dismiss")
                }
            }

            if engine.isRecording || engine.isStarting {
                HStack(spacing: 8) {
                    Circle().fill(.red).frame(width: 9, height: 9)
                        .symbolEffect(.pulse, options: .repeating, isActive: engine.isRecording)
                    Text(engine.isStarting
                         ? (engine.statusMessage ?? "Starting...")
                         : "Listening…")
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    if wordCount > 0 { Text("\(wordCount) words").font(.caption2).foregroundStyle(.secondary) }
                }
            }

            // Live transcript, same mirror as the journal: what the
            // engine hears is what you see, nothing typed over it.
            Text(engine.transcript.isEmpty ? "Speak now…" : engine.transcript)
                .font(.body)
                .foregroundStyle(engine.transcript.isEmpty ? .secondary : Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 180, alignment: .topLeading)
                .padding(12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.ink.opacity(0.08)))

            Button {
                Log.event("Dictation", "tap Stop & clean up")
                Task { await stopAndPolish() }
            } label: {
                Label("Stop & clean up", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(Theme.ink)
            .disabled(!engine.isRecording && !engine.isStarting)
            .accessibilityLabel("Stop recording and clean up")

            Button("Start again") {
                Log.event("Dictation", "tap Start again")
                engine.clearAll()
                startRecording()
            }
            .font(.caption).foregroundStyle(Theme.ink)
            .disabled(engine.isRecording || engine.isStarting)
        }
    }

    // MARK: - Polishing

    private var polishingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                ProgressView()
                Text("Cleaning up…").font(.caption).foregroundStyle(.secondary)
            }
            Text("Removing fillers, fixing punctuation — your words stay yours.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    // MARK: - Done

    private var doneSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Cleaned with: \(summarizer.lastBackendUsed)")
                .font(.caption).foregroundStyle(.secondary)

            Text(cleanedText)
                .font(.body)
                .foregroundStyle(Theme.ink)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.ink.opacity(0.08)))

            Button {
                copyToClipboard()
            } label: {
                Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark.circle.fill" : "doc.on.doc.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(Theme.ink)

            if copied {
                Text("Copied to clipboard — tap the back link at the top left (‹ the app you were in) to go back, then paste.")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text("Tap Copy, then go back to the app you were in and paste.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Button("Dictate again") {
                Log.event("Dictation", "tap Dictate again")
                engine.clearAll()
                cleanedText = ""
                copied = false
                phase = .recording
                startRecording()
            }
            .font(.caption).foregroundStyle(Theme.ink)
        }
    }

    // MARK: - Empty

    private var emptySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Nothing transcribed — the mic didn't pick anything up.")
                .font(.body).foregroundStyle(Theme.ink)
            Button("Dictate again") {
                Log.event("Dictation", "tap Dictate again (empty)")
                engine.clearAll()
                phase = .recording
                startRecording()
            }
            .buttonStyle(.borderedProminent).tint(Theme.ink)
        }
    }

    // MARK: - Flow

    private func startRecording() {
        Log.event("Dictation", "auto-start recording")
        Task { await engine.start() }
    }

    private func stopAndPolish() async {
        engine.stop()
        phase = .polishing
        let raw = await waitForFinalTranscript()
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            phase = .empty
            Log.event("Dictation", "stopped with no transcript")
            return
        }
        let cleaned = await summarizer.cleanupDictation(trimmed)
        if summarizer.lastBackendUsed.hasPrefix("Local rules") {
            ToastCenter.shared.show("Dictation cleanup fell back to local rules")
        }
        cleanedText = cleaned
        phase = .done
        // Auto-copy: the whole point is the text landing on the
        // clipboard. The Copy button re-copies if the paste is ever
        // clobbered before he gets to it.
        copyToClipboard()
        Log.event("Dictation", "cleaned \(trimmed.count) chars -> \(cleaned.count) chars, backend=\(summarizer.lastBackendUsed)")
    }

    private func copyToClipboard() {
        UIPasteboard.general.string = cleanedText
        copied = true
        Log.event("Dictation", "copied \(cleanedText.count) chars to clipboard")
    }

    /// After stop(), the results task drains remaining finals (up to
    /// the 2s watchdog). Wait until the transcript is unchanged for
    /// 0.8s, max 5s, so the cleanup sees the full text — not a
    /// truncated tail.
    private func waitForFinalTranscript() async -> String {
        var last = engine.transcript
        var stableSince = Date()
        let deadline = Date().addingTimeInterval(5)
        while Date() < deadline {
            try? await Task.sleep(for: .milliseconds(200))
            let current = engine.transcript
            if current == last {
                if Date().timeIntervalSince(stableSince) >= 0.8 { return current }
            } else {
                last = current
                stableSince = Date()
            }
        }
        return engine.transcript
    }
}

#Preview { DictationView() }
