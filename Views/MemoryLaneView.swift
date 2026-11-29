import SwiftUI
import SwiftData
import Photos

/// Memory Lane — one past day, resurfaced.
///
/// A card, not a page: the resurface reason ("A year ago today") in
/// serif, the entry's date, one line of its own words, and its
/// highlight photo if it has one. Tapping opens the full day.
///
/// The pick is deterministic (DISCOVERY.md's scoring order, reduced to
/// what the stored data can answer today): same calendar day in a
/// prior year first, then a day sharing a tag with today, then a
/// favorite. No randomness — a card that changes on every render is a
/// bug. See `MemoryLane.pick` for the rule and the Foundation Models
/// seam.
///
/// Where it lives (proposal — wire it in, don't bake it in here):
/// at the top of the Journal feed, above the first day, and the same
/// card at the top of Today once Today has a scroll. One memory a day,
/// in-app only, no notifications — the page rewards opening, it never
/// nags (DISCOVERY.md). If `pick` returns nil (a week-old journal has
/// no anniversary and no old favorite), the parent shows nothing —
/// the card never renders an empty state.
///
///     // JournalFeedView, at the top of the LazyVStack:
///     if let pick = MemoryLane.pick(from: entries) {
///         NavigationLink { EntryDetailView(entry: pick.entry) } label: {
///             MemoryLaneCard(entry: pick.entry, reason: pick.reason)
///         }.buttonStyle(.plain)
///     }
struct MemoryLaneCard: View {
    var entry: DayEntry
    var reason: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Theme.kicker("Memory Lane").foregroundStyle(Theme.accentText)
            Text(reason)
                .font(Theme.display(18))
                .foregroundStyle(Theme.ink)
            Text(entry.date.formatted(.dateTime.weekday(.wide).month(.wide).day().year()))
                .font(.caption)
                .foregroundStyle(.secondary)
            if let localId = entry.highlightLocalId ?? entry.mediaLocalIds.first {
                TimelineThumbnail(localId: localId)
                    .frame(height: 180)
                    // The thumbnail's image is larger than the frame and
                    // overflows it (it covered the date above and the
                    // first line below in Appetize). Clip to the frame.
                    .clipped()
            }
            Text(MemoryLane.firstLine(of: entry))
                .font(.body)
                .foregroundStyle(Theme.ink)
                .lineLimit(2)
            if !entry.projectTags.isEmpty || entry.mood != nil {
                TagLine(tags: entry.projectTags, mood: entry.mood)
            }
        }
        .journalCard()
    }
}

/// The resurfacing rule, as a pure function so it stays testable (like
/// YearGrouping) and so a Foundation Models judge can replace it later
/// without touching the card: the judge would take the same candidate
/// list and return a ranked pick; the card only ever renders a Pick.
enum MemoryLane {
    struct Pick {
        var entry: DayEntry
        var reason: String
    }

    /// Picks one past entry to resurface, or nil when nothing qualifies.
    /// Deterministic: same entries + same day = same pick.
    /// `excluding` is the seam for ResurfaceState (DISCOVERY.md): the
    /// parent passes ids already shown in the last 60 days or hidden
    /// via "Not this memory", and they are never picked.
    static func pick(
        from entries: [DayEntry],
        today: Date = Date(),
        excluding: Set<UUID> = [],
        calendar: Calendar = .current
    ) -> Pick? {
        // Guardrail first (DISCOVERY.md, non-negotiable): a sensitive
        // entry is never the cheerful postcard. It stays findable in
        // the river — it just never gets heroed here.
        let eligible = entries.filter { entry in
            !excluding.contains(entry.id)
                && !isSensitive(entry)
                && !displayText(of: entry).isEmpty
                && !calendar.isDate(entry.date, inSameDayAs: today)
        }
        guard !eligible.isEmpty else { return nil }

        // 1. Anniversaries — same calendar day, prior years first.
        //    The strongest rail in a journal app, and the cheapest to
        //    compute. Most recent prior year wins.
        let anniversary = eligible
            .filter { entry in
                let entryMD = calendar.dateComponents([.month, .day], from: entry.date)
                let todayMD = calendar.dateComponents([.month, .day], from: today)
                return entryMD.month == todayMD.month
                    && entryMD.day == todayMD.day
                    && calendar.component(.year, from: entry.date) < calendar.component(.year, from: today)
            }
            .sorted { $0.date > $1.date }
            .first
        if let anniversary {
            let years = calendar.dateComponents([.year], from: anniversary.date, to: today).year ?? 1
            let reason = years == 1 ? "A year ago today" : "\(years) years ago today"
            return Pick(entry: anniversary, reason: reason)
        }

        // 2. A day sharing a tag with today (or the most recent day when
        //    today has no entry yet). At least a week old, so it reads
        //    as a memory instead of an echo of yesterday.
        let anchor = entries.first { calendar.isDate($0.date, inSameDayAs: today) }
            ?? eligible.max { $0.date < $1.date }
        if let anchor {
            let anchorTags = Set(anchor.projectTags.map { $0.lowercased() })
            let weekAgo = calendar.date(byAdding: .day, value: -7, to: today) ?? today
            let shared = eligible
                .filter { $0.date <= weekAgo && $0.id != anchor.id }
                .filter { !$0.projectTags.isEmpty }
                .sorted { $0.date > $1.date }
                .first { entry in
                    !Set(entry.projectTags.map { $0.lowercased() }).isDisjoint(with: anchorTags)
                }
            if let shared {
                let tag = shared.projectTags
                    .sorted()
                    .first { anchorTags.contains($0.lowercased()) } ?? shared.projectTags.first ?? ""
                return Pick(entry: shared, reason: "Another \(tag) day")
            }
        }

        // 3. A favorite. Starring means "show me this again", so no age
        //    floor beyond "not today". Most recent favorite wins.
        if let favorite = eligible.filter(\.isFavorite).sorted(by: { $0.date > $1.date }).first {
            return Pick(entry: favorite, reason: "A favorite day")
        }

        return nil
    }

    /// The text the card shows: polished when it exists, raw otherwise
    /// (same fallback as EntryDetailView and YearCard).
    static func displayText(of entry: DayEntry) -> String {
        entry.polishedText.isEmpty ? entry.rawTranscript : entry.polishedText
    }

    /// The first sentence of the entry, for the card's one line.
    static func firstLine(of entry: DayEntry) -> String {
        let single = displayText(of: entry)
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespaces)
        guard let end = single.firstIndex(of: ".") else { return single }
        return String(single[...end]).trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Guardrails

    /// True when an entry must never be heroed. DISCOVERY.md names the
    /// concepts (Sick, Pain / Injury, Therapy, Doctor, Dentist) and
    /// negative mood; the concept taxonomy isn't built yet, so this is
    /// the tag + mood heuristic over what the model already stores.
    /// When entry-time concept classification lands (DISCOVERY.md
    /// phase 1), check the stored concepts here instead — the call
    /// site doesn't change.
    static func isSensitive(_ entry: DayEntry) -> Bool {
        let mood = (entry.mood ?? "").lowercased()
        if negativeMoods.contains(mood) { return true }
        let tags = entry.projectTags.map { $0.lowercased() }
        return tags.contains { medicalTags.contains($0) }
    }

    /// Moods that read as a bad day. A "sad" or "anxious" day stays in
    /// the journal and in the river — it just never gets the postcard.
    private static let negativeMoods: Set<String> = [
        "sad", "anxious", "stressed", "angry", "down", "low",
        "tired", "sick", "hurt", "bad", "awful", "grief", "lonely",
    ]

    /// Tags that mark a medical or injury day. Kept deliberately
    /// narrow: a leg-day entry that mentions knees feeling okay is a
    /// gym day, not a medical day — it only trips when the entry is
    /// actually tagged as one of these.
    private static let medicalTags: Set<String> = [
        "sick", "ill", "illness", "injury", "pain", "hurt",
        "therapy", "doctor", "dentist", "hospital", "clinic",
        "surgery", "recovery", "pt", "physio", "physical therapy",
    ]
}
