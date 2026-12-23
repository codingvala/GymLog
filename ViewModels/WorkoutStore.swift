import Foundation
import SwiftData

/// Owns all data access for the app.
///
/// SwiftData provides the local `ModelContext`; records live in a private
/// SQLite store on the device. Optional GitHub sync is handled separately
/// after local writes.
///
/// All mutations go through `WorkoutPersistence` so save/delete rules live in
/// one place. This type is intentionally thin and `MainActor`-isolated.
@MainActor
enum WorkoutStore {
    /// The saved record for `date`, if one exists.
    static func record(for date: Date, context: ModelContext) -> DailyWorkoutRecord? {
        WorkoutPersistence.record(for: date, context: context)
    }

    /// All records, oldest first.
    static func allRecords(context: ModelContext) -> [DailyWorkoutRecord] {
        WorkoutPersistence.allRecords(context: context)
    }

    /// Saves (or replaces) the selected workouts for `date`.
    /// An empty selection is saved as an empty record for that date.
    @discardableResult
    static func save(_ workouts: [WorkoutType], for date: Date, context: ModelContext) throws -> DailyWorkoutRecord? {
        try WorkoutPersistence.save(workouts, for: date, context: context)
    }

    /// Deletes the record for `date`, if any.
    static func delete(for date: Date, context: ModelContext) throws {
        try WorkoutPersistence.delete(for: date, context: context)
    }

    /// Clears every record.
    static func deleteAll(context: ModelContext) throws {
        try WorkoutPersistence.deleteAll(context: context)
    }

    /// Counts how many times each workout type appears within one week
    /// (Monday–Sunday). Used by the weekly summary.
    static func weeklyCounts(
        workouts: [WorkoutType],
        inWeekStarting weekStart: Date,
        records: [DailyWorkoutRecord]
    ) -> [WorkoutType: Int] {
        WorkoutPersistence.weeklyCounts(
            workouts: workouts,
            inWeekStarting: weekStart,
            records: records
        )
    }

    /// Workouts logged on a specific day, deduplicated and in display order.
    static func workouts(on day: Date, in records: [DailyWorkoutRecord]) -> [WorkoutType] {
        WorkoutPersistence.workouts(on: day, in: records)
    }
}