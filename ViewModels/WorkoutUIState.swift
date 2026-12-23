import Foundation

/// UI state for the main screen: the displayed week, the selected day and
/// the checklist draft.
///
/// Persisted data lives in SwiftData (`WorkoutPersistence`); this type never
/// touches the database, which keeps SwiftUI updates simple and avoids
/// observer setup issues.
@Observable
final class WorkoutUIState {
    /// Monday of the week currently shown.
    var displayedWeekStart: Date
    /// The day selected in the week strip.
    var selectedDate: Date
    /// Ticks in the checklist for `selectedDate`.
    var draftWorkouts: [WorkoutType]

    init(initialSelectedDate: Date = Date()) {
        self.selectedDate = initialSelectedDate
        self.displayedWeekStart = DateHelpers.weekStart(for: initialSelectedDate)
        self.draftWorkouts = []
    }

    /// Loads the saved ticks for `date` into the checklist.
    func loadDraft(for date: Date, records: [DailyWorkoutRecord]) {
        selectedDate = date
        displayedWeekStart = DateHelpers.weekStart(for: date)
        draftWorkouts = WorkoutPersistence.workouts(on: date, in: records)
    }

    /// Reloads the checklist draft from storage for the currently selected day.
    /// Used whenever the selection changes so a stale draft can never leak
    /// into a different day.
    func refreshDraft(records: [DailyWorkoutRecord]) {
        draftWorkouts = WorkoutPersistence.workouts(on: selectedDate, in: records)
    }

    /// Moves the displayed week by `weeks` and keeps the selection inside it.
    func shiftWeek(by weeks: Int, records: [DailyWorkoutRecord]) {
        displayedWeekStart = DateHelpers.addWeeks(weeks, to: displayedWeekStart)
        let days = DateHelpers.days(inWeekStarting: displayedWeekStart)
        if days.contains(where: { DateHelpers.isSameDay($0, selectedDate) }) {
            loadDraft(for: selectedDate, records: records)
        } else {
            let fallback = days.first ?? displayedWeekStart
            loadDraft(for: fallback, records: records)
        }
    }

    /// Sets the displayed week directly (used by the strip's week nav) and
    /// keeps the selected day inside it.
    func shiftWeekByDisplaying(_ newWeekStart: Date, records: [DailyWorkoutRecord]) {
        displayedWeekStart = newWeekStart
        let days = DateHelpers.days(inWeekStarting: newWeekStart)
        if days.contains(where: { DateHelpers.isSameDay($0, selectedDate) }) {
            loadDraft(for: selectedDate, records: records)
        } else {
            let fallback = days.first ?? newWeekStart
            loadDraft(for: fallback, records: records)
        }
    }

    /// Selects `day` and loads its ticks. The draft is always replaced with
    /// the saved ticks for the new day, so a draft left over from a previous
    /// selection can never be shown or saved for a different date.
    func selectDay(_ day: Date, records: [DailyWorkoutRecord]) {
        displayedWeekStart = DateHelpers.weekStart(for: day)
        draftWorkouts = WorkoutPersistence.workouts(on: day, in: records)
        selectedDate = day
    }

    /// Ticks or unticks one workout in the draft.
    func toggle(_ workout: WorkoutType) {
        if draftWorkouts.contains(workout) {
            draftWorkouts.removeAll { $0 == workout }
        } else {
            draftWorkouts.append(workout)
        }
    }
}