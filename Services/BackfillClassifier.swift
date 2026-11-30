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
/// Two modes, one loop:
/// - `classifyUntagged`: only entries with an empty polished text.
///   The first pass over a raw seed or an import.
/// - `reclassifyAll`: every entry with a raw transcript, overwriting
///   polished text, tags, and mood. The point of this one is model
///   tuning: change the polish prompt (or swap the model), re-run it,
///   and the historical entries get re-classified under the new model.
///   The raw transcript is never touched — it's the source of truth,
///   and the AI fields are regenerable from it.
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
        return await run(into: context, summarizer: summarizer, descriptor: descriptor, onProgress: onProgress)
    }

    @MainActor
    static func reclassifyAll(
        into context: ModelContext,
        summarizer: Summarizer,
        onProgress: (Int, Int) -> Void
    ) async -> Result {
        let descriptor = FetchDescriptor<DayEntry>(
            predicate: #Predicate { !$0.rawTranscript.isEmpty },
            sortBy: [SortDescriptor(\.date)]
        )
        return await run(into: context, summarizer: summarizer, descriptor: descriptor, onProgress: onProgress)
    }

    @MainActor
    private static func run(
        into context: ModelContext,
        summarizer: Summarizer,
        descriptor: FetchDescriptor<DayEntry>,
        onProgress: (Int, Int) -> Void
    ) async -> Result {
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
            // One compact line per entry: the date, what the model
            // decided, and which backend ran it. This is how a bad tag
            // gets traced back to the exact call — the totals alone
            // can't do that. 96 entries is 96 lines, fine for a
            // 500-line ring buffer on a test run.
            Log.event("Backfill", "\(entry.date.formatted(date: .abbreviated, time: .omitted)): tags=[\(result.tags.joined(separator: ","))] mood=\(result.mood ?? "-") via \(summarizer.lastBackendUsed)")
            if i % 10 == 9 { try? context.save() }
            onProgress(i + 1, entries.count)
        }
        try? context.save()
        Log.event("Backfill", "classified \(entries.count) entries (\(fm) Foundation Models, \(fb) fallback)")
        return Result(classified: entries.count, foundationModels: fm, fallback: fb)
    }
}
