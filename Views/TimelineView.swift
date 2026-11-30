import SwiftUI
import SwiftData
import Photos

/// Groups entries into months, newest month first. Pure, so it is
/// unit-tested (YearGroupingTests) — the Year grid's structure lives
/// here, not in view code.
struct MonthGroup: Identifiable {
    var id: String { key }
    var key: String // "2026-10"
    var title: String // "October 2026"
    var entries: [DayEntry]
}

enum YearGrouping {
    static func group(_ entries: [DayEntry], calendar: Calendar = .current) -> [MonthGroup] {
        let grouped = Dictionary(grouping: entries) { entry -> String in
            let c = calendar.dateComponents([.year, .month], from: entry.date)
            return String(format: "%04d-%02d", c.year ?? 0, c.month ?? 0)
        }
        return grouped.map { key, entries in
            let sorted = entries.sorted { $0.date > $1.date }
            let title = sorted.first.map { $0.date.formatted(.dateTime.month(.wide).year()) } ?? key
            return MonthGroup(key: key, title: title, entries: sorted)
        }.sorted { $0.key > $1.key }
    }
}

struct TimelineView: View {
    @Query(sort: \DayEntry.date, order: .reverse) var entries: [DayEntry]
    let cols = [GridItem(.adaptive(minimum: 150), spacing: 10)]
    var groups: [MonthGroup] { YearGrouping.group(entries) }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    ForEach(groups) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(group.title).font(Theme.display(18)).foregroundStyle(Theme.ink)
                                Spacer()
                                Text("\(group.entries.count) days")
                                    .font(.caption).monospacedDigit().foregroundStyle(.secondary)
                            }
                            Hairline()
                            LazyVGrid(columns: cols, spacing: 10) {
                                ForEach(group.entries) { e in
                                    NavigationLink { EntryDetailView(entry: e) } label: {
                                        YearCard(entry: e)
                                    }.buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }.padding()
                // Clear the floating tab bar: the last month must not
                // sit underneath it.
                .padding(.bottom, 80)
            }
            .background(Theme.paper)
            .navigationTitle("Year")
            .overlay { if entries.isEmpty { ContentUnavailableView("No entries yet", systemImage: "calendar", description: Text("Start in Today tab")) } }
        }
    }
}

/// One day in the index: the photo fills the top, then a serif date,
/// the first line of the entry, and tags as plain words. Favorites get
/// the ink star — the third and last job of the ink accent.
struct YearCard: View {
    var entry: DayEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ZStack(alignment: .topTrailing) {
                TimelineThumbnail(localId: entry.highlightLocalId ?? entry.mediaLocalIds.first)
                    .frame(height: 110)
                    // A portrait photo renders taller than the 110pt
                    // frame (scaledToFill) and would cover the date
                    // and preview below it — the same overflow the
                    // Memory Lane card had. Clip it to the frame.
                    .clipped()
                if entry.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption2)
                        .foregroundStyle(Theme.accent)
                        .shadow(color: .black.opacity(0.4), radius: 2, x: 0, y: 1)
                        .padding(6)
                }
            }
            Text(entry.date, style: .date)
                .font(.system(size: 11, weight: .bold, design: .serif))
                .foregroundStyle(Theme.ink)
            Text(entry.polishedText.isEmpty ? entry.rawTranscript : entry.polishedText)
                .font(.caption2).foregroundStyle(.secondary).lineLimit(2)
            if let mood = entry.mood, !mood.isEmpty {
                Text(mood).font(Theme.display(11)).italic().foregroundStyle(Theme.accentText).lineLimit(1)
            }
            if !entry.projectTags.isEmpty {
                Text(entry.projectTags.joined(separator: " · "))
                    .font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .padding(8)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.hairline, lineWidth: 1))
    }
}

/// Resolves a stored localIdentifier back to a real thumbnail image.
struct TimelineThumbnail: View {
    var localId: String?
    @State private var image: UIImage?
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6).fill(Theme.ink.opacity(0.06))
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: "photo").foregroundStyle(.secondary)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .task(id: localId) {
            guard let localId,
                  let asset = AssetMediaLoader.fetchAssets(localIdentifiers: [localId]).first else { return }
            image = await AssetMediaLoader.image(for: asset, targetSize: CGSize(width: 220, height: 220))
        }
    }
}

/// The Trends range: what the chart, top tags, tag list, and digest
/// all summarize. Week is the last 7 days, Month the last 30, All is
/// everything, Custom is a date range the user picks.
enum TrendRange: String, CaseIterable, Identifiable {
    case week, month, all, custom
    var id: String { rawValue }
    var label: String {
        switch self {
        case .week: return "Week"
        case .month: return "Month"
        case .all: return "All"
        case .custom: return "Custom"
        }
    }
}

struct TrendsView: View {
    @Query(sort: \DayEntry.date, order: .reverse) var entries: [DayEntry]
    @StateObject var summarizer = Summarizer()
    @StateObject var weeklySummaryService = WeeklySummaryService()
    @State var summary = ""
    @State var selectedTag: String?
    @State var isLoadingSummary = false
    @State var weeklyDigest: WeeklyDigest?
    @State var isLoadingWeekly = false
    @State var digestGeneration = 0
    @State var range: TrendRange = .all
    @State var customStart = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
    @State var customEnd = Date()
    @State var showCustomSheet = false

    /// The entries in the selected range. Everything on this page —
    /// the chart, top tags, tag list, and digest — reads from this,
    /// so switching the range re-summarizes the whole page.
    var rangedEntries: [DayEntry] {
        let all = Array(entries)
        let cal = Calendar.current
        switch range {
        case .week:
            let start = cal.date(byAdding: .day, value: -6, to: cal.startOfDay(for: Date())) ?? .distantPast
            return all.filter { $0.date >= start }
        case .month:
            let start = cal.date(byAdding: .day, value: -29, to: cal.startOfDay(for: Date())) ?? .distantPast
            return all.filter { $0.date >= start }
        case .all:
            return all
        case .custom:
            let start = cal.startOfDay(for: customStart)
            let end = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: customEnd)) ?? .distantFuture
            return all.filter { $0.date >= start && $0.date < end }
        }
    }

    var tags: [String] { Summarizer.allTags(in: rangedEntries) }

    var digestTitle: String {
        switch range {
        case .week: return "This week"
        case .month: return "This month"
        case .all: return "All time"
        case .custom: return "Custom range"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Theme.kicker("Trends").foregroundStyle(Theme.accentText)
                        Text("\(rangedEntries.count) days · \(tags.count) tags")
                            .font(.caption).monospacedDigit().foregroundStyle(.secondary)
                        Hairline().padding(.top, 4)
                    }
                    // Range filter: the whole page re-summarizes to
                    // the selected range. Custom opens a date picker.
                    Picker("Range", selection: $range) {
                        ForEach(TrendRange.allCases) { r in
                            Text(r.label).tag(r)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: range) { _, newValue in
                        if newValue == .custom { showCustomSheet = true }
                        Task { await loadDigest() }
                    }
                    // The visual summary first: the month bars and top
                    // tags are the at-a-glance read. The digest sits
                    // below it as the short paragraph, not a wall of
                    // text that buries the chart.
                    TrendsChartView(entries: rangedEntries)
                    // Digest for the selected range (facts always, FM
                    // prose when available). Loads on appear and when
                    // the range changes; cached by content hash, so
                    // most opens do no model work.
                    if isLoadingWeekly {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Reading \(digestTitle.lowercased())…").font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .journalCard()
                    } else if let digest = weeklyDigest {
                        VStack(alignment: .leading, spacing: 8) {
                            Theme.kicker(digestTitle).foregroundStyle(.secondary)
                            Text(digest.text).font(.body)
                        }
                        .journalCard()
                    }
                    if tags.isEmpty {
                        Text("No tags yet — tags appear here once entries are polished.")
                            .font(.caption).foregroundStyle(.secondary)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(tags, id: \.self) { tag in
                                Button {
                                    // The old code showed the previous
                                    // tag's insight until the new one
                                    // loaded — and nothing at all while
                                    // it did. Clear first, show a
                                    // spinner, then the new insight.
                                    selectedTag = tag
                                    summary = ""
                                    isLoadingSummary = true
                                    Task {
                                        // The theme summary upgrades the
                                        // tag insight in place: FM prose
                                        // when available, the deterministic
                                        // trendSummary template as fallback.
                                        // Only apply if the user hasn't
                                        // tapped a different tag since —
                                        // otherwise the slower (older-tag)
                                        // call lands under the wrong kicker.
                                        let theme = await weeklySummaryService.themeSummary(entries: rangedEntries, tag: tag)
                                        guard selectedTag == tag else { return }
                                        summary = theme.text
                                        isLoadingSummary = false
                                    }
                                } label: {
                                    HStack {
                                        if selectedTag == tag {
                                            Circle().fill(Theme.accent).frame(width: 6, height: 6)
                                        }
                                        Text(tag)
                                            .fontWeight(selectedTag == tag ? .semibold : .regular)
                                            .foregroundStyle(Theme.ink)
                                        Spacer()
                                        Text("\(rangedEntries.filter { $0.projectTags.contains(tag) }.count) days")
                                            .font(.caption).monospacedDigit().foregroundStyle(.secondary)
                                    }
                                    .padding(.vertical, 10)
                                }
                                .buttonStyle(.plain)
                                if tag != tags.last { Hairline() }
                            }
                        }
                    }
                    if isLoadingSummary {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Reading your \(selectedTag ?? "") days…").font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .journalCard()
                    } else if !summary.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Theme.kicker("Insight — \(selectedTag ?? "")").foregroundStyle(.secondary)
                            Text(summary).font(.body)
                        }
                        .journalCard()
                    }
                }
                .padding()
                // Clear the floating tab bar: the last section must
                // not sit underneath it.
                .padding(.bottom, 80)
            }
            .background(Theme.paper)
            .navigationTitle("Trends")
            .task { await loadDigest() }
            .onChange(of: entries.count) { _, _ in
                Task { await loadDigest() }
            }
            .onChange(of: customStart) { _, _ in
                Task { await loadDigest() }
            }
            .onChange(of: customEnd) { _, _ in
                Task { await loadDigest() }
            }
            .sheet(isPresented: $showCustomSheet) {
                NavigationStack {
                    Form {
                        DatePicker("From", selection: $customStart, displayedComponents: .date)
                        DatePicker("To", selection: $customEnd, displayedComponents: .date)
                    }
                    .navigationTitle("Custom range")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showCustomSheet = false }
                        }
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }

    /// Loads (or reuses the cached) digest for the selected range.
    /// The service caches by content hash, so re-opens with unchanged
    /// entries do no model work. The full range is passed (not a
    /// capped window): the facts must describe the range the page
    /// shows, and the model prompt is already budgeted by `dayLines`.
    /// A generation counter keeps a stale load from landing under a
    /// newer range's title when the user switches ranges mid-load.
    private func loadDigest() async {
        digestGeneration += 1
        let gen = digestGeneration
        isLoadingWeekly = true
        let digest = await weeklySummaryService.periodSummary(entries: rangedEntries)
        guard gen == digestGeneration else { return }
        weeklyDigest = digest
        isLoadingWeekly = false
    }
}


/// A past day, opened from the Year grid: its full scrapbook, resolved
/// from the stored photo identifiers.
struct EntryDetailView: View {
    var entry: DayEntry
    @Environment(\.modelContext) private var modelContext
    @State private var assets: [PHAsset] = []
    @State private var showDayBrowser = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Theme.kicker("Dayline").foregroundStyle(Theme.accentText)
                    Text(entry.date.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                        .font(Theme.display(22)).foregroundStyle(Theme.ink)
                    if !entry.projectTags.isEmpty || entry.mood != nil {
                        TagLine(tags: entry.projectTags, mood: entry.mood)
                    }
                    Hairline().padding(.top, 4)
                }
                ScrapbookView(text: entry.polishedText.isEmpty ? entry.rawTranscript : entry.polishedText,
                              assets: assets,
                              linkURLs: entry.linkURLs,
                              placeholders: entry.placeholders,
                              heading: "Scrapbook")
                // `updatedAt` was stored on every save and shown nowhere.
                Text("Last edited \(entry.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption2).foregroundStyle(.secondary)
            }
            .padding()
            // Clear the floating tab bar: the "Last edited" line must
            // not sit underneath it.
            .padding(.bottom, 80)
        }
        .background(Theme.paper)
        .navigationTitle(entry.date.formatted(date: .abbreviated, time: .omitted))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // isFavorite finally has a UI: the model field existed
                // since the scaffold and nothing ever set or read it.
                Button {
                    entry.isFavorite.toggle()
                    entry.updatedAt = Date()
                    try? modelContext.save()
                    Log.event("Entry", "favorite \(entry.isFavorite ? "set" : "cleared") for \(entry.date.formatted(date: .abbreviated, time: .omitted))")
                } label: {
                    Label(entry.isFavorite ? "Unfavorite" : "Favorite",
                          systemImage: entry.isFavorite ? "star.fill" : "star")
                        .foregroundStyle(entry.isFavorite ? Theme.accent : Theme.ink)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showDayBrowser = true } label: {
                    Label("Edit photos", systemImage: "photo.on.rectangle.angled")
                }
            }
        }
        .sheet(isPresented: $showDayBrowser) {
            DayMediaBrowserView(date: entry.date,
                                initialSelection: Set(entry.mediaLocalIds)) { chosen in
                entry.mediaLocalIds = chosen.map(\.localIdentifier)
                if let highlight = entry.highlightLocalId, !entry.mediaLocalIds.contains(highlight) {
                    entry.highlightLocalId = entry.mediaLocalIds.first
                }
                entry.updatedAt = Date()
                try? modelContext.save()
                assets = chosen
                Log.event("Browser", "entry media edited via day browser: now \(chosen.count) items")
            }
        }
        .task { assets = AssetMediaLoader.fetchAssets(localIdentifiers: entry.mediaLocalIds) }
    }
}
