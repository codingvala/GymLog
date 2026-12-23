import Foundation
import SwiftData

/// One record per calendar date.
///
/// `date` is stored at the start of the day in the device's time zone, so a
/// record can be found reliably with a simple equality check.
///
/// Workouts are stored as raw strings (`[String]`) because SwiftData handles
/// arrays of basic value types reliably; the view layer converts them to and
/// from `WorkoutType`.
@Model
final class DailyWorkoutRecord {
    /// Start of the day this record belongs to (midnight, local time).
    @Attribute(.unique) var date: Date
    /// Raw values of the workouts ticked for this date. Records with no
    /// workouts represent an explicitly submitted empty selection.
    var workouts: [String]

    init(date: Date, workouts: [WorkoutType] = []) {
        self.date = date
        self.workouts = workouts.map(\.rawValue)
    }

    /// The parsed workout types for this record, in display order.
    var workoutTypes: [WorkoutType] {
        workouts.compactMap { WorkoutType(rawValue: $0) }
    }

    func setWorkoutTypes(_ types: [WorkoutType]) {
        workouts = types.map(\.rawValue)
    }
}