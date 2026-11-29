import Foundation
import Photos
import SwiftData
import UIKit

/// A week of sample entries with photos, so the scrapbook, Year, and
/// Trends can be seen with real content before the user has journaled
/// for a week — and so design checks in Appetize don't need the ranking
/// pipeline (the seed sets the picks directly, which sidesteps the
/// Appetize ranking crash entirely).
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
    @MainActor
    static func seed(into context: ModelContext) async throws -> Int {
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
        var ids: [UUID] = []
        for spec in specs {
            let entry = DayEntry(date: spec.date, rawTranscript: spec.raw)
            entry.polishedText = spec.polished
            entry.mood = spec.mood
            entry.projectTags = spec.tags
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
        Log.event("SampleJournal", "seeded \(ids.count) entries")
        return ids.count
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

    private static func noon(daysAgo: Int) -> Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: -daysAgo, to: Date()) ?? Date()
        return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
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

    /// Seven days, newest first. Four days carry a photo; three are
    /// text-only. The words are written to read like a real week, not a
    /// lorem ipsum — the point is to judge the scrapbook and the feed
    /// with content that feels lived in.
    private static func sampleEntries(photoIDs: [String: String]) -> [Spec] {
        let dog = photoIDs["seed-dog"].map { [$0] } ?? []
        let brunch = photoIDs["seed-brunch"].map { [$0] } ?? []
        let sunset = photoIDs["seed-sunset"].map { [$0] } ?? []
        let mountain = photoIDs["seed-mountain"].map { [$0] } ?? []
        return [
            Spec(
                date: noon(daysAgo: 0),
                raw: "Took the dog out to the park this morning, he was all over the place, chasing everything. Felt good to get out before the day started.",
                polished: "Morning at the park with the dog, who was all over the place chasing everything. A good way to start the day before it filled up.",
                mood: "calm",
                tags: ["dog", "park"],
                media: dog
            ),
            Spec(
                date: noon(daysAgo: 1),
                raw: "Brunch at the cafe, eggs and avocado and black coffee, sat outside for a while. Slow morning, good food.",
                polished: "Brunch at the cafe — eggs, avocado, black coffee — sitting outside for a while. A slow morning and good food.",
                mood: "easy",
                tags: ["brunch", "food"],
                media: brunch
            ),
            Spec(
                date: noon(daysAgo: 2),
                raw: "Walked up to the ridge at sunset, sky went pink and orange, city below. Quiet, just me and the dog.",
                polished: "Up to the ridge at sunset, the sky going pink and orange over the city below. Quiet — just me and the dog.",
                mood: "quiet",
                tags: ["sunset", "walk"],
                media: sunset
            ),
            Spec(
                date: noon(daysAgo: 3),
                raw: "First day on the mountain, fresh powder, cold air, legs were burning by the last run but it was worth it.",
                polished: "First day on the mountain. Fresh powder, cold air, legs burning by the last run — worth every bit of it.",
                mood: "alive",
                tags: ["skiing", "mountain"],
                media: mountain,
                favorite: true
            ),
            Spec(
                date: noon(daysAgo: 4),
                raw: "Coffee and the notebook this morning, wrote for a bit, thoughts were scattered but it helped to get them down.",
                polished: "Coffee and the notebook this morning. Wrote for a bit — thoughts scattered, but getting them down helped.",
                mood: "focused",
                tags: ["writing", "morning"],
                media: []
            ),
            Spec(
                date: noon(daysAgo: 5),
                raw: "Gym after work, leg day, knees felt okay today. Then a quiet evening, early night.",
                polished: "Gym after work — leg day, and the knees felt okay today. A quiet evening after, and an early night.",
                mood: "steady",
                tags: ["gym", "work"],
                media: []
            ),
            Spec(
                date: noon(daysAgo: 6),
                raw: "Slow day, read for a while, went for a short walk, nothing much happened and that was kind of the point.",
                polished: "A slow day. Read for a while, took a short walk. Nothing much happened, and that was kind of the point.",
                mood: "slow",
                tags: ["reading", "rest"],
                media: []
            ),
        ]
    }
}
