import SwiftUI
import SwiftData
import Photos

/// The journal as one continuous scroll: every day, newest first, each
/// rendered as its full scrapbook. This is the "read the whole book"
/// view — Year is the index (tap a day to open it), Journal is the
/// feed (keep scrolling). Each row loads only its own photos, and the
/// LazyVStack means off-screen days don't load theirs at all.
struct JournalFeedView: View {
    @Query(sort: \DayEntry.date, order: .reverse) var entries: [DayEntry]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 4) {
                        Theme.kicker("Journal").foregroundStyle(Theme.accentText)
                        Text("\(entries.count) days, newest first.")
                            .font(.caption).foregroundStyle(.secondary)
                        Hairline().padding(.top, 4)
                    }
                    if let pick = MemoryLane.pick(from: entries) {
                        NavigationLink { EntryDetailView(entry: pick.entry) } label: {
                            MemoryLaneCard(entry: pick.entry, reason: pick.reason)
                        }.buttonStyle(.plain)
                    }
                    if entries.isEmpty {
                        Text("No entries yet — start in Today tab.")
                            .font(.caption).foregroundStyle(.secondary)
                            .padding(.top, 24)
                    } else {
                        ForEach(entries) { entry in
                            JournalFeedRow(entry: entry)
                        }
                    }
                }
                .padding()
                // Clear the floating tab bar: the last day must not
                // sit underneath it.
                .padding(.bottom, 80)
            }
            .background(Theme.paper)
            .navigationTitle("Journal")
        }
    }
}

/// One day in the feed: serif date, tags as words, then the full
/// scrapbook for that day. The photos resolve from the stored
/// identifiers when the row appears.
private struct JournalFeedRow: View {
    var entry: DayEntry
    @State private var assets: [PHAsset] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(entry.date.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                    .font(Theme.display(22)).foregroundStyle(Theme.ink)
                if entry.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption).foregroundStyle(Theme.accent)
                }
                Spacer()
            }
            if !entry.projectTags.isEmpty || entry.mood != nil {
                TagLine(tags: entry.projectTags, mood: entry.mood)
            }
            ScrapbookView(
                text: entry.polishedText.isEmpty ? entry.rawTranscript : entry.polishedText,
                assets: assets,
                linkURLs: entry.linkURLs,
                placeholders: entry.placeholders,
                heading: "Scrapbook"
            )
            Hairline()
        }
        // The task id is the media list: after editing a day's photos
        // in EntryDetailView and returning, the row re-renders with the
        // new entry but a bare .task would not re-run, so the scrapbook
        // would show the old photos until the row scrolled off-screen.
        .task(id: entry.mediaLocalIds) { assets = AssetMediaLoader.fetchAssets(localIdentifiers: entry.mediaLocalIds) }
    }
}
