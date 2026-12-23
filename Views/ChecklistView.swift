import SwiftUI

/// The checklist for the selected day.
///
/// Shows all eight workout types as rows with checkboxes. Ticks are a local
/// draft; tapping Submit writes them to SwiftData for the selected date.
/// Reopening an already-saved day shows those ticks and allows edits.
struct ChecklistView: View {
    @Bindable var uiState: WorkoutUIState
    let records: [DailyWorkoutRecord]
    let onSave: ([WorkoutType]) -> Void
    let onDelete: () -> Void

    private var savedWorkouts: [WorkoutType] {
        WorkoutStore.workouts(on: uiState.selectedDate, in: records)
    }

    private var isEditingSavedDay: Bool {
        records.contains { DateHelpers.isSameDay($0.date, uiState.selectedDate) }
    }

    private var isFutureDate: Bool {
        DateHelpers.isFutureDay(uiState.selectedDate)
    }

    private var hasChanges: Bool {
        Set(uiState.draftWorkouts) != Set(savedWorkouts)
    }

    var body: some View {
        VStack(spacing: 12) {
            header

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(WorkoutType.allCases) { workout in
                        WorkoutRow(
                            workout: workout,
                            isTicked: Binding(
                                get: { uiState.draftWorkouts.contains(workout) },
                                set: { newValue in
                                    if newValue {
                                        if !uiState.draftWorkouts.contains(workout) {
                                            uiState.draftWorkouts.append(workout)
                                        }
                                    } else {
                                        uiState.draftWorkouts.removeAll { $0 == workout }
                                    }
                                }
                            ),
                            isEnabled: !isFutureDate
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
            }
            .scrollDismissesKeyboard(.interactively)
            .frame(minHeight: 240, maxHeight: .infinity)

            footer
        }
        .padding(.top, 4)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                Text(DateHelpers.longDayTitle(for: uiState.selectedDate))
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.primary)

                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if isEditingSavedDay && !isFutureDate {
                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("Clear day", systemImage: "trash")
                        .font(.footnote.weight(.semibold))
                }
                .buttonStyle(.borderless)
                .foregroundStyle(Theme.accent.opacity(0.9))
                .accessibilityLabel("Delete this day's workouts")
            }
        }
        .padding(.horizontal, 16)
    }

    private var subtitle: String {
        let count = uiState.draftWorkouts.count
        if count == 0 {
            return "No workouts ticked yet"
        }
        let list = uiState.draftWorkouts.map(\.title).joined(separator: ", ")
        return "\(count) \(count == 1 ? "workout" : "workouts"): \(list)"
    }

    private var footer: some View {
        VStack(spacing: 8) {
            if isFutureDate {
                Label("Future dates are view-only", systemImage: "eye")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            } else {
                Button {
                    onSave(uiState.draftWorkouts)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                        Text(isEditingSavedDay ? "Update Workouts" : "Submit Workouts")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .foregroundStyle(.white)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .transition(AnyTransition.opacity)
                .accessibilityLabel(
                    uiState.draftWorkouts.isEmpty
                        ? "Submit workouts"
                        : "Submit \(uiState.draftWorkouts.count) workouts"
                )

                if !hasChanges && isEditingSavedDay {
                    Label("Saved", systemImage: "checkmark.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Changes saved")
                }

                Text("Saved on this phone; GitHub sync is optional.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }
}

#Preview {
    ChecklistView(
        uiState: WorkoutUIState(),
        records: [],
        onSave: { _ in },
        onDelete: {}
    )
}
