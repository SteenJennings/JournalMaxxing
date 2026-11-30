import Foundation
import SwiftData

/// Classifies entries that have a raw transcript but no polished text —
/// the backfill for the AI. This runs the same `polishFull` pipeline
/// live polish uses (Foundation Models first, local rules fallback),
/// over stored entries instead of a fresh dictation. So a raw seeded
/// journal — or an imported one — gets real on-device tags, mood, and
/// polished text without re-dictating anything, and the result is the
/// honest test of whether the model categorizes well: compare the tags
/// it assigns against what the entry actually says.
///
/// Runs on the main actor because `Summarizer` is one, and saves every
/// 10 entries so a long run (a five-month raw seed is ~96 entries)
/// doesn't lose work if it's interrupted. Progress is reported per
/// entry so the UI can show "Classified 12 of 96…".
enum BackfillClassifier {
    struct Result {
        var classified: Int
        var foundationModels: Int
        var fallback: Int
    }

    @MainActor
    static func classifyUntagged(
        into context: ModelContext,
        summarizer: Summarizer,
        onProgress: (Int, Int) -> Void
    ) async -> Result {
        let descriptor = FetchDescriptor<DayEntry>(
            predicate: #Predicate { $0.polishedText.isEmpty && !$0.rawTranscript.isEmpty },
            sortBy: [SortDescriptor(\.date)]
        )
        guard let entries = try? context.fetch(descriptor), !entries.isEmpty else {
            return Result(classified: 0, foundationModels: 0, fallback: 0)
        }
        var fm = 0
        var fb = 0
        for (i, entry) in entries.enumerated() {
            let result = await summarizer.polishFull(transcript: entry.rawTranscript)
            entry.polishedText = result.polished
            entry.projectTags = result.tags
            entry.mood = result.mood
            entry.updatedAt = Date()
            if summarizer.lastBackendUsed.hasPrefix("FoundationModels") { fm += 1 } else { fb += 1 }
            if i % 10 == 9 { try? context.save() }
            onProgress(i + 1, entries.count)
        }
        try? context.save()
        Log.event("Backfill", "classified \(entries.count) entries (\(fm) Foundation Models, \(fb) fallback)")
        return Result(classified: entries.count, foundationModels: fm, fallback: fb)
    }
}
