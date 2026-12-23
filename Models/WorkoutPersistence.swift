import Foundation
import SwiftData

/// Persistence helpers for the one-record-per-date model.
///
/// Kept separate from the views so the save logic is easy to reason about:
/// each submission upserts that date's selection, including an empty selection.
enum WorkoutPersistence {
    /// Start of day in the device's time zone.
    private static func startOfDay(_ date: Date) -> Date {
        DateHelpers.startOfDay(date)
    }

    /// The record for `date`, or `nil` when nothing has been logged yet.
    static func record(for date: Date, context: ModelContext) -> DailyWorkoutRecord? {
        let start = startOfDay(date)
        let predicate = #Predicate<DailyWorkoutRecord> { $0.date == start }
        var descriptor = FetchDescriptor<DailyWorkoutRecord>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.date)]
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// All records, oldest first.
    static func allRecords(context: ModelContext) -> [DailyWorkoutRecord] {
        let descriptor = FetchDescriptor<DailyWorkoutRecord>(sortBy: [SortDescriptor(\.date)])
        return (try? context.fetch(descriptor)) ?? []
    }

    /// Inserts or replaces the record for `date` with the given workouts.
    @discardableResult
    static func save(_ workouts: [WorkoutType], for date: Date, context: ModelContext) throws -> DailyWorkoutRecord? {
        let start = startOfDay(date)
        let existing = record(for: date, context: context)

        if let existing {
            existing.setWorkoutTypes(workouts)
        } else {
            let record = DailyWorkoutRecord(date: start, workouts: workouts)
            context.insert(record)
        }

        try context.save()
        return existing ?? WorkoutPersistence.record(for: date, context: context)
    }

    /// Removes the record for `date`, if any.
    static func delete(for date: Date, context: ModelContext) throws {
        guard let existing = record(for: date, context: context) else { return }
        context.delete(existing)
        try context.save()
    }

    /// Removes every record.
    static func deleteAll(context: ModelContext) throws {
        let descriptor = FetchDescriptor<DailyWorkoutRecord>()
        let records = try context.fetch(descriptor)
        for record in records {
            context.delete(record)
        }
        try context.save()
    }

    /// Counts how many times each workout type appears within one week
    /// (Monday–Sunday). Used by the weekly summary.
    static func weeklyCounts(
        workouts: [WorkoutType],
        inWeekStarting weekStart: Date,
        records: [DailyWorkoutRecord]
    ) -> [WorkoutType: Int] {
        let weekRangeStart = DateHelpers.startOfDay(weekStart)
        let weekRangeEnd = DateHelpers.addDays(7, to: weekRangeStart)

        var counts: [WorkoutType: Int] = [:]
        for workout in workouts {
            counts[workout] = 0
        }

        for record in records {
            let recordDay = DateHelpers.startOfDay(record.date)
            guard recordDay >= weekRangeStart && recordDay < weekRangeEnd else { continue }
            for workout in record.workoutTypes {
                counts[workout, default: 0] += 1
            }
        }
        return counts
    }

    /// Workouts logged on a specific day, deduplicated and in display order.
    static func workouts(on day: Date, in records: [DailyWorkoutRecord]) -> [WorkoutType] {
        let start = startOfDay(day)
        var result: [WorkoutType] = []
        for record in records where DateHelpers.isSameDay(record.date, start) {
            for workout in record.workoutTypes where !result.contains(workout) {
                result.append(workout)
            }
        }
        return result
    }

    /// Adds an existing record to the array the view is using, or removes the
    /// day's record. Shared by the save/delete paths so the UI list always
    /// matches what SwiftData holds after a write.
    static func upsertIn(_ records: inout [DailyWorkoutRecord], _ saved: DailyWorkoutRecord?, for date: Date) {
        let start = startOfDay(date)
        records.removeAll { DateHelpers.isSameDay($0.date, start) }
        if let saved {
            records.append(saved)
        }
    }
}