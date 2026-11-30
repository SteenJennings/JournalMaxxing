import SwiftUI
import SwiftData

/// The visual Trends section: entries per month as thin ink bars, and
/// the top tags as pills (a chip per tag with its day count). Ink on
/// paper only — no color, no gridlines, no chart chrome. The bars stand
/// on a single hairline, which is the whole "axis".
///
/// This is the at-a-glance summary. It does NOT replace the tag list
/// in TrendsView — the list stays the interactive surface (tap a tag
/// for its insight); this section sits above it and shows the shape of
/// the year first.
///
/// Empty states, by design:
/// - No entries at all: this view renders nothing. TrendsView already
///   says "No tags yet" in that case; a second empty caption here
///   would just repeat it.
/// - Entries but no tags: the month bars still render (there are days
///   to count) and the top-tags line reads "No tags yet".
///
/// Integration: in TrendsView (Views/TimelineView.swift), place
/// `TrendsChartView(entries: Array(entries))` directly under the
/// header (the kicker + "N days · M tags" line + Hairline) and above
/// the existing `if tags.isEmpty` tag list. No other change to
/// TrendsView is needed.
struct TrendsChartView: View {
    var entries: [DayEntry]

    /// Month groups, oldest first, so the bars read left to right in
    /// time. Reuses YearGrouping (the Year grid's own grouping) — no
    /// new data model, and the month boundaries already match the
    /// rest of the app.
    private var months: [MonthGroup] {
        Array(YearGrouping.group(entries).reversed())
    }

    private var maxCount: Int {
        months.map(\.entries.count).max() ?? 0
    }

    /// True when the chart spans more than one calendar year. Month
    /// labels are then "Nov '26" instead of bare "Nov", so two
    /// Novembers can't collide.
    private var spansMultipleYears: Bool {
        let years = Set(months.compactMap { $0.entries.first?.date }
            .map { Calendar.current.component(.year, from: $0) })
        return years.count > 1
    }

    /// The tags that actually appear, most days first. Reuses
    /// Summarizer.allTags for the set, then counts days per tag.
    /// Capped at six — this is a summary, not the full list.
    private var topTags: [(tag: String, days: Int)] {
        // Broken into explicit steps: the chained map/sorted/prefix
        // was too much for the type-checker (CI: "unable to type-check
        // this expression in reasonable time").
        let counted: [(tag: String, days: Int)] = Summarizer.allTags(in: entries).map { tag in
            (tag: tag, days: entries.filter { $0.projectTags.contains(tag) }.count)
        }
        let sorted = counted.sorted { a, b in
            if a.days != b.days { return a.days > b.days }
            return a.tag < b.tag
        }
        return Array(sorted.prefix(6))
    }

    var body: some View {
        if entries.isEmpty {
            // See the header comment: TrendsView already carries the
            // empty message, so this view stays silent here.
            EmptyView()
        } else {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Theme.kicker("By month").foregroundStyle(Theme.accentText)
                    // The bars scroll horizontally when a year of
                    // months won't fit the width; with only a few
                    // months the content fits and nothing scrolls.
                    ScrollView(.horizontal, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 0) {
                            HStack(alignment: .bottom, spacing: 10) {
                                ForEach(months) { group in
                                    barColumn(for: group)
                                }
                            }
                            Hairline()
                            HStack(spacing: 10) {
                                ForEach(months) { group in
                                    Text(shortLabel(for: group))
                                        .font(.caption2).foregroundStyle(.secondary)
                                        .frame(width: columnWidth)
                                }
                            }
                            .padding(.top, 6)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Theme.kicker("Top tags").foregroundStyle(Theme.accentText)
                    topTagsLine
                }
            }
        }
    }

    // MARK: - Bars

    private let columnWidth: CGFloat = 40
    private let barWidth: CGFloat = 22
    private let maxBarHeight: CGFloat = 120

    /// Bar height, scaled to the busiest month. A one-day month still
    /// gets a 4pt bar so it reads as a bar, not a missing month.
    private func barHeight(for count: Int) -> CGFloat {
        guard maxCount > 0 else { return 0 }
        return max(CGFloat(count) / CGFloat(maxCount) * maxBarHeight, 4)
    }

    /// One bar: the day count above it, the ink bar itself, and the
    /// month label below the baseline. The count and the bar are
    /// centered in the column so the label row underneath lines up.
    private func barColumn(for group: MonthGroup) -> some View {
        VStack(spacing: 4) {
            Text("\(group.entries.count)")
                .font(.caption2).monospacedDigit().foregroundStyle(.secondary)
            Rectangle()
                .fill(Theme.ink)
                .frame(width: barWidth, height: barHeight(for: group.entries.count))
        }
        .frame(width: columnWidth)
        .accessibilityLabel("\(shortLabel(for: group)): \(group.entries.count) days")
    }

    private func shortLabel(for group: MonthGroup) -> String {
        guard let date = group.entries.first?.date else { return group.key }
        let month = date.formatted(.dateTime.month(.abbreviated))
        if spansMultipleYears {
            return "\(month) '\(date.formatted(.dateTime.year(.twoDigits)))"
        }
        return month
    }

    // MARK: - Top tags

    /// Top tags as pills — a chip per tag with its day count, in a
    /// horizontal scroll. Reads as a tag cloud at a glance: the most
    /// frequent tags come first. The full tappable list with "N days"
    /// per tag still lives below this section in TrendsView; this row
    /// is the summary.
    private var topTagsLine: some View {
        Group {
            if topTags.isEmpty {
                Text("No tags yet — tags appear once entries are polished.")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(topTags, id: \.tag) { item in
                            Text("\(item.tag) \(item.days)")
                                .font(.caption).monospacedDigit()
                                .foregroundStyle(Theme.ink)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Theme.card)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
    }
}
