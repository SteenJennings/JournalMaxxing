import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Weekly digest + per-theme summary, built on the existing
/// Summarizer/Foundation Models path (Services/AI/Summarizer.swift).
///
/// What each summary contains
/// ---------------------------
/// Weekly digest (past 7 days, newest first):
///   - Deterministic facts, always present and always checkable:
///     days logged, top tags with counts, moods seen, the favorite
///     day if there is one.
///   - Prose, 2–3 sentences, only when Foundation Models is available:
///     what the week was about, what recurred, how it felt (from the
///     moods). Grounded in the entries; never invented.
///   - Fallback (model unavailable): a structured digest instead of
///     fake prose — day count, top tags, moods, one line per day.
/// Theme summary (one tag, last 30 days — the same window and tag as
/// Trends' `trendSummary`, so it upgrades that card in place):
///   - Deterministic facts: day count, date span, moods.
///   - Prose, 2 sentences: what those days had in common, the most
///     notable one.
///   - Fallback: the existing `trendSummary` template (count + most
///     recent quote), unchanged.
///
/// Where they surface (UI note — no view code here)
/// ------------------------------------------------
/// - Weekly digest: top of Trends, first journalCard above the tag
///   list, kicker "This week". Loads on Trends appear with the same
///   pattern as the tag insight (spinner while generating, cached
///   after). Alternative home if Trends gets crowded: a "This week"
///   section at the top of the Journal feed.
/// - Theme summary: the existing Trends tag-insight card, unchanged
///   interaction (tap a tag → spinner → card). The FM prose replaces
///   the template count+quote when available; the template remains
///   the fallback. Same 30-day window, same tag.
///
/// Caching
/// -------
/// In-memory only, keyed by a content hash of the exact entries that
/// went into the summary (id + updatedAt + polished text + tags,
/// FNV-1a — stable across launches, unlike `Hasher`). If the entries
/// haven't changed, the summary is never re-run: most Trends opens do
/// zero model work. Facts are recomputed fresh every call (cheap,
/// deterministic); only the generated prose is cached. Max 20 cached
/// summaries; the oldest is evicted. A persistent SwiftData-backed
/// cache is the follow-up if reopening the app and re-running one
/// short model call per week/tag ever becomes noticeable — it
/// shouldn't, the call is seconds.
///
/// On-device AI: is Foundation Models enough?
/// ------------------------------------------
/// Yes, for these two summaries. The evidence is in the code this file
/// reuses: `Summarizer.polishFull` already asks the model for a harder
/// job (rewrite + tags + mood in one call) and works on-device, and it
/// designs around a ~4k-token context (chunked polish above 8000 chars,
/// ~6000-char chunks). A week of polished entries is typically
/// 1,000–3,000 characters (~250–750 tokens); a 30-day theme slice is
/// smaller (only entries carrying that tag, usually a handful). Both fit
/// comfortably, and `dayLines` budgets the prompt to ~5000 chars
/// anyway, dropping the oldest days first.
///   - Speed: one short call, seconds — same envelope as polish, same
///     30s timeout.
///   - Privacy/cost: on-device, $0, consistent with the app's rules.
///   - Availability: the availability guard + local-rules fallback
///     already in Summarizer apply here too; summaries degrade to the
///     structured digest, never to nothing.
///   - Quality limit: the on-device model is small and can go generic
///     ("you had a good week") or drop specifics. The antidote is in
///     the design: the deterministic facts sit next to the prose, so a
///     vague summary is still checkable, and the prompts forbid
///     inventing details, advice, coaching, and streak language.
///   - What is NOT needed for summaries: embeddings / semantic search.
///     Selection here is by date window and tag — both stored facets —
///     so no MobileCLIP and no text embeddings are required. Those
///     belong to open-vocabulary search ("that cozy cabin weekend"),
///     which DISCOVERY.md already parks as phase 7, only with evidence
///     the taxonomy search misses. Likewise, anything needing the whole
///     journal at once (a yearly memoir, judging a trip chain) needs
///     the hierarchical evidence-card pattern from DISCOVERY.md; these
///     two summaries are small enough to skip it.
///
/// Refactor note: `respond(prompt:instructions:)` below mirrors
/// `Summarizer.polishWithFoundationModels` line for line (availability
/// guard, LanguageModelSession, 30s timeout). It is duplicated
/// deliberately — this file was written without editing existing
/// files. The follow-up is to extract a shared
/// `FoundationModelsClient.respond(prompt:instructions:)` and have
/// both call sites use it.
enum SummaryBackend { case foundationModels, localRules }

struct WeeklyFacts {
    var daysLogged: Int
    var windowDays: Int
    var startDate: Date
    var endDate: Date
    var topTags: [(tag: String, count: Int)]
    var moods: [String]
    var favoriteDate: Date?
}

struct WeeklyDigest {
    var text: String
    var facts: WeeklyFacts
    var backend: SummaryBackend
    var generatedAt: Date
    /// True when this came from the cache rather than a fresh model call.
    var cached: Bool
}

struct ThemeFacts {
    var tag: String
    var count: Int
    var firstDate: Date?
    var lastDate: Date?
    var moods: [String]
}

struct ThemeSummary {
    var text: String
    var facts: ThemeFacts
    var backend: SummaryBackend
    var generatedAt: Date
    var cached: Bool
}

@MainActor
final class WeeklySummaryService: ObservableObject {
    private let summarizer = Summarizer()
    private struct Cached { var text: String; var backend: SummaryBackend; var generatedAt: Date }
    private var cache: [String: Cached] = [:]
    private let maxCached = 20

    /// One short summary of the past 7 days. Empty week → a plain
    /// "no entries" digest, no model call.
    func weeklySummary(entries: [DayEntry]) async -> WeeklyDigest {
        let window = Self.weeklyWindow(entries)
        let facts = Self.weeklyFacts(window)
        let hash = Self.contentHash(entries: window, scope: "weekly")
        let key = "weekly:\(hash)"
        if let hit = cache[key] {
            return WeeklyDigest(text: hit.text, facts: facts, backend: hit.backend, generatedAt: hit.generatedAt, cached: true)
        }
        let text: String
        let backend: SummaryBackend
        if window.isEmpty {
            text = "No entries this week yet."
            backend = .localRules
        } else if let prose = await respond(prompt: Self.weeklyPrompt(window), instructions: Self.weeklyInstructions), !prose.isEmpty {
            text = prose
            backend = .foundationModels
        } else {
            text = Self.fallbackWeeklyText(window)
            backend = .localRules
        }
        store(key: key, text: text, backend: backend)
        return WeeklyDigest(text: text, facts: facts, backend: backend, generatedAt: Date(), cached: false)
    }

    /// One short summary for an arbitrary period (a Trends range). The
    /// caller passes the window — already filtered to the range and
    /// capped at the most recent 30 entries, so the model prompt stays
    /// bounded. Same shape as weeklySummary: facts + FM prose when
    /// available, the facts paragraph as fallback.
    func periodSummary(entries: [DayEntry]) async -> WeeklyDigest {
        let window = entries.sorted { $0.date > $1.date }
        let facts = Self.weeklyFacts(window)
        let hash = Self.contentHash(entries: window, scope: "period")
        let key = "period:\(hash)"
        if let hit = cache[key] {
            return WeeklyDigest(text: hit.text, facts: facts, backend: hit.backend, generatedAt: hit.generatedAt, cached: true)
        }
        let text: String
        let backend: SummaryBackend
        if window.isEmpty {
            text = "No entries in this range yet."
            backend = .localRules
        } else if let prose = await respond(prompt: Self.periodPrompt(window), instructions: Self.periodInstructions), !prose.isEmpty {
            text = prose
            backend = .foundationModels
        } else {
            text = Self.fallbackWeeklyText(window)
            backend = .localRules
        }
        store(key: key, text: text, backend: backend)
        return WeeklyDigest(text: text, facts: facts, backend: backend, generatedAt: Date(), cached: false)
    }

    /// One short summary for a tag over the last 30 days — the same
    /// window `Summarizer.trendSummary` uses, so this upgrades the
    /// Trends tag-insight card in place. Empty → the trendSummary
    /// "No days tagged …" line, no model call.
    func themeSummary(entries: [DayEntry], tag: String) async -> ThemeSummary {
        let window = Self.themeWindow(entries, tag: tag)
        let facts = Self.themeFacts(window, tag: tag)
        let hash = Self.contentHash(entries: window, scope: "theme:\(tag)")
        let key = "theme:\(tag):\(hash)"
        if let hit = cache[key] {
            return ThemeSummary(text: hit.text, facts: facts, backend: hit.backend, generatedAt: hit.generatedAt, cached: true)
        }
        let text: String
        let backend: SummaryBackend
        if window.isEmpty {
            text = await summarizer.trendSummary(entries: entries, tag: tag)
            backend = .localRules
        } else if let prose = await respond(prompt: Self.themePrompt(window, tag: tag), instructions: Self.themeInstructions), !prose.isEmpty {
            text = prose
            backend = .foundationModels
        } else {
            text = await summarizer.trendSummary(entries: entries, tag: tag)
            backend = .localRules
        }
        store(key: key, text: text, backend: backend)
        return ThemeSummary(text: text, facts: facts, backend: backend, generatedAt: Date(), cached: false)
    }

    func clearCache() { cache.removeAll() }

    // MARK: - Model call (mirrors Summarizer.polishWithFoundationModels)

    private func respond(prompt: String, instructions: String) async -> String? {
        #if canImport(FoundationModels)
        guard SystemLanguageModel.default.availability == .available else { return nil }
        do {
            let session = LanguageModelSession(instructions: instructions)
            let content = try await withThrowingTaskGroup(of: String.self) { group in
                group.addTask { try await session.respond(to: prompt).content }
                group.addTask {
                    try await Task.sleep(for: .seconds(30))
                    throw SummaryError.timeout
                }
                guard let first = try await group.next() else { throw SummaryError.timeout }
                group.cancelAll()
                return first
            }
            let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        } catch {
            Log.event("Summary", "FoundationModels summary FAILED: \(error.localizedDescription)")
            return nil
        }
        #else
        return nil
        #endif
    }

    // MARK: - Cache

    private func store(key: String, text: String, backend: SummaryBackend) {
        if cache.count >= maxCached, let oldest = cache.min(by: { $0.value.generatedAt < $1.value.generatedAt })?.key {
            cache.removeValue(forKey: oldest)
        }
        cache[key] = Cached(text: text, backend: backend, generatedAt: Date())
    }

    // MARK: - Pure helpers (unit-testable)

    static func weeklyWindow(_ entries: [DayEntry], now: Date = Date()) -> [DayEntry] {
        let start = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: now)) ?? .distantPast
        return entries.filter { $0.date >= start }.sorted { $0.date > $1.date }
    }

    static func themeWindow(_ entries: [DayEntry], tag: String, now: Date = Date()) -> [DayEntry] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -30, to: now) ?? .distantPast
        return entries.filter { $0.projectTags.contains(tag) && $0.date >= cutoff }.sorted { $0.date > $1.date }
    }

    /// Stable content hash (FNV-1a) over the exact entries in the
    /// summary: id + updatedAt + polished text + tags. Any edit, retag,
    /// or re-polish changes the hash and invalidates the cache.
    static func contentHash(entries: [DayEntry], scope: String) -> String {
        var canonical = scope + "\n"
        for e in entries.sorted(by: { $0.date < $1.date }) {
            canonical += "\(e.id.uuidString)|\(e.updatedAt.timeIntervalSince1970)|\(e.polishedText)|\(e.projectTags.joined(separator: ","))\n"
        }
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in canonical.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return String(format: "%016llx", hash)
    }

    static func weeklyFacts(_ window: [DayEntry]) -> WeeklyFacts {
        var tagCounts: [String: Int] = [:]
        var moodCounts: [String: Int] = [:]
        var favoriteDate: Date?
        for e in window {
            for t in e.projectTags { tagCounts[t, default: 0] += 1 }
            if let m = e.mood, !m.isEmpty { moodCounts[m, default: 0] += 1 }
            if e.isFavorite { favoriteDate = e.date }
        }
        let topTags = tagCounts.sorted {
            if $0.value != $1.value { return $0.value > $1.value }
            return $0.key < $1.key
        }.prefix(3).map { (tag: $0.key, count: $0.value) }
        // Moods by frequency, top 3 — the old code listed every distinct
        // mood in appearance order, which over five months was a 21-word
        // wall that said nothing. The dominant moods are the summary.
        let moods = moodCounts.sorted {
            if $0.value != $1.value { return $0.value > $1.value }
            return $0.key < $1.key
        }.prefix(3).map(\.key)
        let sorted = window.sorted { $0.date < $1.date }
        return WeeklyFacts(
            daysLogged: window.count,
            windowDays: 7,
            startDate: sorted.first?.date ?? Date(),
            endDate: sorted.last?.date ?? Date(),
            topTags: topTags,
            moods: moods,
            favoriteDate: favoriteDate
        )
    }

    static func themeFacts(_ window: [DayEntry], tag: String) -> ThemeFacts {
        let sorted = window.sorted { $0.date < $1.date }
        var moods: [String] = []
        for e in window {
            if let m = e.mood, !m.isEmpty, !moods.contains(m) { moods.append(m) }
        }
        return ThemeFacts(tag: tag, count: window.count, firstDate: sorted.first?.date, lastDate: sorted.last?.date, moods: moods)
    }

    /// One line per day for the model prompt, newest first, dropping
    /// the oldest days once the prompt passes ~5000 chars — the
    /// ~4k-token context in Summarizer never sees more than that.
    static func dayLines(for entries: [DayEntry], maxChars: Int = 5000) -> [String] {
        var lines: [String] = []
        var total = 0
        for e in entries.sorted(by: { $0.date > $1.date }) {
            let text = (e.polishedText.isEmpty ? e.rawTranscript : e.polishedText)
            let snippet = String(text.prefix(300)).replacingOccurrences(of: "\n", with: " ")
            var line = "\(e.date.formatted(date: .abbreviated, time: .omitted)): \(snippet)"
            if let m = e.mood, !m.isEmpty { line += " [mood: \(m)]" }
            if !e.projectTags.isEmpty { line += " [tags: \(e.projectTags.joined(separator: ", "))]" }
            if total + line.count > maxChars && !lines.isEmpty { break }
            lines.append(line)
            total += line.count
        }
        return lines.reversed() // chronological for the model
    }

    static let weeklyInstructions = """
        You summarize a personal journal week. Use only the entries given. \
        Never invent details that are not in them. Write 2-3 plain sentences: \
        what the week was about, what recurred, and how it felt (from the moods). \
        No advice, no coaching, no streaks, no goals, no scores.
        """

    static func weeklyPrompt(_ window: [DayEntry]) -> String {
        "Summarize this week in 2-3 plain sentences:\n" + dayLines(for: window).joined(separator: "\n")
    }

    static let periodInstructions = """
        You summarize a personal journal period. Use only the entries given. \
        Never invent details that are not in them. Write 2-3 plain sentences: \
        what the period was about, what recurred, and how it felt (from the moods). \
        No advice, no coaching, no streaks, no goals, no scores.
        """

    static func periodPrompt(_ window: [DayEntry]) -> String {
        "Summarize this period in 2-3 plain sentences:\n" + dayLines(for: window).joined(separator: "\n")
    }

    static let themeInstructions = """
        You summarize journal days about one theme. Use only the entries given. \
        Never invent details that are not in them. Write 2 plain sentences: \
        what those days had in common, and the most notable one. \
        No advice, no coaching, no streaks, no goals.
        """

    static func themePrompt(_ window: [DayEntry], tag: String) -> String {
        "Summarize these days about '\(tag)' in 2 plain sentences:\n" + dayLines(for: window).joined(separator: "\n")
    }

    /// Structured digest, not fake prose: day count, span, and the
    /// dominant moods. This is what the period card shows when the
    /// model is unavailable — honest and still useful. Deliberately
    /// short: the top tags already sit in the pills directly above
    /// this card, so repeating them here was pure duplication, and
    /// listing every mood that ever appeared was a wall that said
    /// nothing. The days themselves are one tab away, in Journal.
    static func fallbackWeeklyText(_ window: [DayEntry]) -> String {
        let facts = weeklyFacts(window)
        let span = "\(facts.startDate.formatted(date: .abbreviated, time: .omitted)) – \(facts.endDate.formatted(date: .abbreviated, time: .omitted))"
        var head = "\(facts.daysLogged) day\(facts.daysLogged == 1 ? "" : "s") logged, \(span)."
        if !facts.moods.isEmpty {
            head += " Most days felt " + facts.moods.joined(separator: ", ") + "."
        }
        return head
    }
}

enum SummaryError: Error { case timeout }
