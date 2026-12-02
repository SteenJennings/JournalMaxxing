import Foundation
import Photos
import SwiftData
import UIKit

/// Five months of sample entries (July 1, 2026 to today), so the
/// scrapbook, Year, and Trends can be seen with real volume before the
/// user has journaled for months — and so design checks in Appetize
/// don't need the ranking pipeline (the seed sets the picks directly,
/// which sidesteps the Appetize ranking crash entirely).
///
/// The photos are bundled in `App/SampleData/` and saved to the photo
/// library on seed, so they come back as real PHAssets and flow through
/// the same loading code as the user's own photos. The seeded entries
/// are tracked by id in UserDefaults, so "Clear sample journal" removes
/// exactly those entries and never touches real ones.
enum SampleJournal {
    /// Bundled photo names (in App/SampleData, .jpg). Four photos across
    /// seven days; three days are text-only, which is realistic.
    static let photoNames = ["seed-dog", "seed-brunch", "seed-sunset", "seed-mountain"]

    private static let idsKey = "dayline.sampleEntryIDs"

    static var isSeeded: Bool {
        !(UserDefaults.standard.stringArray(forKey: idsKey) ?? []).isEmpty
    }

    private static var seededIDs: [UUID] {
        (UserDefaults.standard.stringArray(forKey: idsKey) ?? []).compactMap(UUID.init(uuidString:))
    }

    private static func storeSeededIDs(_ ids: [UUID]) {
        UserDefaults.standard.set(ids.map(\.uuidString), forKey: idsKey)
    }

    enum SeedError: LocalizedError {
        case photosDenied
        case photoMissing(String)
        case saveFailed(String)

        var errorDescription: String? {
            switch self {
            case .photosDenied:
                return "Photos access is needed to save the sample photos. Grant it in Settings, then try again."
            case .photoMissing(let name):
                return "Sample photo '\(name)' is missing from the app bundle."
            case .saveFailed(let detail):
                return "Could not save a sample photo: \(detail)"
            }
        }
    }

    /// Loads the sample journal. Returns the number of entries created.
    /// Throws if Photos access is denied, a bundled photo is missing, or
    /// a photo can't be saved. Safe to call twice: if a seed already
    /// exists, it clears it first so the journal never duplicates.
    /// - Parameter raw: when true, writes only the raw transcript (plus
    ///   the day's photos and favorite flag) and leaves polished text,
    ///   tags, and mood empty — the input for `BackfillClassifier`, so
    ///   the on-device model can be tested on realistic dictation
    ///   instead of hand-written tags.
    @MainActor
    static func seed(into context: ModelContext, raw: Bool = false) async throws -> Int {
        if isSeeded { _ = clearSeeded(into: context) }

        // The seed writes photos to the library, so it needs add-only
        // access. (Full read/write access also satisfies this.)
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        if status == .notDetermined {
            let granted = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard granted == .authorized else { throw SeedError.photosDenied }
        } else if status != .authorized {
            throw SeedError.photosDenied
        }

        // Save each bundled photo to the library and keep its identifier.
        var photoIDs: [String: String] = [:]
        for name in photoNames {
            guard let url = Bundle.main.url(forResource: name, withExtension: "jpg") else {
                throw SeedError.photoMissing(name)
            }
            guard let image = UIImage(contentsOfFile: url.path) else {
                throw SeedError.photoMissing(name)
            }
            photoIDs[name] = try await saveToLibrary(image)
        }

        let specs = sampleEntries(photoIDs: photoIDs)
        // Skip days that already have an entry (real journaling): the
        // launch dedupe keeps only the newest same-day row and drops
        // the other's text, so seeding over a real entry could eat it.
        // A fresh phone has no real entries, so this changes nothing
        // for the normal seed; it only protects a day already written.
        let existingDays: Set<String> = {
            let descriptor = FetchDescriptor<DayEntry>()
            let all = (try? context.fetch(descriptor)) ?? []
            return Set(all.map { DraftStore.dayKey(for: $0.date) })
        }()
        var ids: [UUID] = []
        var skipped = 0
        for spec in specs {
            if existingDays.contains(DraftStore.dayKey(for: spec.date)) {
                skipped += 1
                continue
            }
            let entry = DayEntry(date: spec.date, rawTranscript: spec.raw)
            // Raw mode writes only the transcript, photos, and favorite —
            // polished text, tags, and mood are what the classifier fills
            // in. Tagged mode fills them from the hand-written template.
            if !raw {
                entry.polishedText = spec.polished
                entry.mood = spec.mood
                entry.projectTags = spec.tags
            }
            entry.mediaLocalIds = spec.media
            entry.highlightLocalId = spec.media.first
            entry.isFavorite = spec.favorite
            entry.createdAt = spec.date
            entry.updatedAt = spec.date
            context.insert(entry)
            ids.append(entry.id)
        }
        try context.save()
        storeSeededIDs(ids)
        Log.event("SampleJournal", "seeded \(ids.count) entries (raw: \(raw))" + (skipped > 0 ? ", skipped \(skipped) days with existing entries" : ""))
        return ids.count
    }

    /// Loads the raw (untagged) sample journal: realistic spoken
    /// transcripts with no polished text, tags, or mood. Pair it with
    /// `BackfillClassifier` to watch the on-device model classify them.
    @MainActor
    static func seedRaw(into context: ModelContext) async throws -> Int {
        try await seed(into: context, raw: true)
    }

    /// Deletes exactly the seeded entries. Returns how many were removed.
    @MainActor
    @discardableResult
    static func clearSeeded(into context: ModelContext) -> Int {
        let ids = seededIDs
        guard !ids.isEmpty else { return 0 }
        var removed = 0
        for id in ids {
            let descriptor = FetchDescriptor<DayEntry>(predicate: #Predicate { $0.id == id })
            if let entry = try? context.fetch(descriptor).first {
                context.delete(entry)
                removed += 1
            }
        }
        try? context.save()
        storeSeededIDs([])
        Log.event("SampleJournal", "cleared \(removed) seeded entries")
        return removed
    }

    // MARK: - Private

    private static func saveToLibrary(_ image: UIImage) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            var localID: String?
            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetChangeRequest.creationRequestForAsset(from: image)
                localID = request.placeholderForCreatedAsset?.localIdentifier
            }) { success, error in
                if success, let id = localID {
                    continuation.resume(returning: id)
                } else {
                    continuation.resume(throwing: SeedError.saveFailed(error?.localizedDescription ?? "unknown error"))
                }
            }
        }
    }

    private static func noon(on day: Date) -> Date {
        Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
    }

    private struct Spec {
        var date: Date
        var raw: String
        var polished: String
        var mood: String
        var tags: [String]
        var media: [String]
        var favorite: Bool = false
    }

    /// Deterministic hash of a day, so the seed is the same every time
    /// it runs. Two hashes from one value: the low bits pick whether
    /// the day is a journal day, the shifted bits pick the template,
    /// photo, and favorite. No randomness, no state.
    private static func dayHash(_ day: Date) -> Int {
        let cal = Calendar.current
        let doy = cal.ordinality(of: .day, in: .year, for: day) ?? 0
        let year = cal.component(.year, from: day)
        var h = (doy &* 2654435761) & 0x7fffffff
        h ^= year &* 97
        return h
    }

    /// Mock entries back to July 1, 2026 — about five months, so the
    /// Trends chart has real shape (multiple months, tags that recur
    /// with counts above one) instead of a single week. The words are
    /// written to read like a real five months, not lorem ipsum.
    /// ~65% of days are journal days; ~35% of those carry a photo
    /// (cycling the four bundled photos); ~5% are favorites.
    private static func sampleEntries(photoIDs: [String: String]) -> [Spec] {
        let photos = photoNames.compactMap { photoIDs[$0] }
        let cal = Calendar.current
        let start = cal.date(from: DateComponents(year: 2026, month: 7, day: 1)) ?? Date()
        let today = cal.startOfDay(for: Date())
        var specs: [Spec] = []
        var day = start
        while day <= today {
            let h = dayHash(day)
            if h % 100 < 65 {
                let template = templates[(h >> 4) % templates.count]
                var media: [String] = []
                if !photos.isEmpty && h % 100 < 35 {
                    media = [photos[(h >> 8) % photos.count]]
                }
                specs.append(Spec(
                    date: noon(on: day),
                    raw: template.raw,
                    polished: template.polished,
                    mood: template.mood,
                    tags: template.tags,
                    media: media,
                    favorite: h % 100 < 5
                ))
            }
            guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return specs
    }

    /// The mock week: realistic daily-life entries with recurring tags
    /// (dog, gym, run, food, cooking, walk, coffee, reading) so counts
    /// build up over five months instead of every tag sitting at one.
    /// Each template has a `raw` spoken version — the messy dictation
    /// the user would actually say, filler and all — and a `polished`
    /// clean version. The raw seed uses only `raw`; the classifier is
    /// what turns it into polished text, tags, and mood.
    private static let templates: [(raw: String, polished: String, mood: String, tags: [String])] = [
        ("okay so this morning took the dog to the park and he was just all over the place chasing everything, like literally everything, but it was a good way to start the day before it got busy", "Morning at the park with the dog, who was all over the place chasing everything. A good way to start the day before it filled up.", "calm", ["dog", "park"]),
        ("brunch at the cafe, eggs and avocado and black coffee, sat outside for a while, slow morning, good food", "Brunch at the cafe — eggs, avocado, black coffee — sitting outside for a while. A slow morning and good food.", "easy", ["brunch", "food"]),
        ("went up to the ridge for sunset, the sky was going all pink and orange over the city, it was really quiet, just me and the dog", "Up to the ridge at sunset, the sky going pink and orange over the city below. Quiet — just me and the dog.", "quiet", ["sunset", "walk"]),
        ("first day on the mountain today, fresh powder, cold air, legs were burning by the last run but honestly worth it", "First day on the mountain. Fresh powder, cold air, legs burning by the last run — worth every bit of it.", "alive", ["skiing", "mountain"]),
        ("coffee and the notebook this morning, wrote for a bit, thoughts were kind of scattered but getting them down helped", "Coffee and the notebook this morning. Wrote for a bit — thoughts scattered, but getting them down helped.", "focused", ["writing", "morning"]),
        ("gym after work, leg day, knees felt okay today which is good, quiet evening after, early night", "Gym after work — leg day, and the knees felt okay today. A quiet evening after, and an early night.", "steady", ["gym", "work"]),
        ("slow day today, read for a while, took a short walk, nothing much really happened and that was kind of the point", "A slow day. Read for a while, took a short walk. Nothing much happened, and that was kind of the point.", "slow", ["reading", "rest"]),
        ("ran along the water this morning, cool air, legs felt light for once, coffee after and then a proper breakfast", "Ran along the water this morning, cool air, legs felt light for once. Coffee after, then a proper breakfast.", "energized", ["run", "morning"]),
        ("cooked dinner tonight, pasta garlic tomatoes glass of wine, simple and exactly right", "Cooked dinner tonight — pasta, garlic, tomatoes, a glass of wine. Simple and exactly right.", "content", ["cooking", "food"]),
        ("long day at work, deadline pressure, stayed late, tired but the thing shipped so", "Long day at work, deadline pressure, stayed late. Tired but the thing shipped.", "tired", ["work", "late"]),
        ("farmers market this morning, tomatoes peaches flowers, came home and made a big salad", "Farmers market this morning — tomatoes, peaches, flowers. Came home and made a big salad.", "easy", ["food", "market"]),
        ("dinner with friends, laughed a lot, stayed too late, needed that", "Dinner with friends, laughed a lot, stayed too late. Needed that.", "warm", ["friends", "food"]),
        ("rainy day stayed in, read most of the afternoon, made tea, didn't do much of anything", "Rainy day, stayed in. Read most of the afternoon, made tea, did nothing in particular.", "cozy", ["reading", "rain"]),
        ("hiked with the dog, up through the trees to the lookout, legs tired, head clear", "Hiked with the dog, up through the trees to the lookout. Legs tired, head clear.", "alive", ["hiking", "dog"]),
        ("stretched properly this morning for once, hips hamstrings calves, everything feels looser", "Stretched properly this morning for once — hips, hamstrings, calves. Everything feels looser.", "loose", ["stretch", "morning"]),
        ("bike ride after work, down to the water and back, wind in my face, easy pace", "Bike ride after work, down to the water and back. Wind in my face, easy pace.", "free", ["bike", "morning"]),
        ("movie night, couch blanket, something dumb and fun, didn't think about work once", "Movie night, couch, blanket, something dumb and fun. Didn't think about work once.", "relaxed", ["movie", "rest"]),
        ("called mom, caught up for like an hour, she's doing well, the house stuff is moving along", "Called Mom, caught up for an hour. She's doing well, the house stuff is moving along.", "warm", ["family", "call"]),
        ("sunday meal prep, roasted a tray of vegetables, made rice, portioned it all out, week is sorted", "Sunday meal prep — roasted a tray of vegetables, made rice, portioned it all out. Week sorted.", "steady", ["cooking", "food"]),
        ("walked the beach at low tide, dog chasing the waves, cold and bright and good", "Walked the beach at low tide, dog chasing the waves. Cold and bright and good.", "calm", ["walk", "beach"]),
        ("tried a new recipe, the sauce actually worked on the first try, small win", "Tried a new recipe — the sauce actually worked on the first try. Small win.", "proud", ["cooking", "food"]),
        ("long run today, further than last week, slow and steady, no knee complaints", "Long run today, further than last week. Slow and steady, no knee complaints.", "strong", ["run", "fitness"]),
        ("worked from the coffee shop, got through the backlog, two coffees one pastry zero meetings", "Worked from the coffee shop, got through the backlog. Two coffees, one pastry, zero meetings.", "focused", ["work", "coffee"]),
        ("evening walk after dinner, streets quiet, lights coming on, cleared my head", "Evening walk after dinner, streets quiet, lights coming on. Cleared my head.", "quiet", ["walk", "evening"]),
        ("bought flowers at the market, sunflowers, bright yellow, they make the kitchen feel different", "Bought flowers at the market — sunflowers, bright yellow. They make the kitchen feel different.", "bright", ["market", "flowers"]),
        ("game night with friends, cards and snacks, lost badly and didn't care", "Game night with friends, cards and snacks, lost badly and didn't care.", "fun", ["friends", "games"]),
        ("early gym, in and out before the day started, felt disciplined for once", "Early gym, in and out before the day started. Felt disciplined for once.", "disciplined", ["gym", "morning"]),
        ("drove out to watch the sunset, parked and just sat there for a while, peaceful", "Drove out to watch the sunset, parked and just sat there for a while. Peaceful.", "peaceful", ["sunset", "drive"]),
    ]
}
