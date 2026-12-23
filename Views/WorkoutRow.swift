import SwiftUI

/// A single checklist row: checkbox on the left, workout name in the middle,
/// colored dot preview on the right.
///
/// The whole row is a large tap target (roughly 56 pt tall).
struct WorkoutRow: View {
    let workout: WorkoutType
    @Binding var isTicked: Bool
    var isEnabled = true

    var body: some View {
        Button {
            isTicked.toggle()
        } label: {
            HStack(spacing: 14) {
                // Custom checkbox so it matches the theme and animates.
                CheckboxIndicator(isTicked: isTicked, color: workout.color)

                Text(workout.title)
                    .font(.body.weight(.bold)) // Added bold weight
                    .foregroundStyle(.primary)
                    .accessibilityLabel("\(workout.title), \(isTicked ? "selected" : "not selected")")

                Spacer(minLength: 8)

                // A colored preview dot shows when the item is ticked.
                if isTicked {
                    Circle()
                        .fill(workout.color)
                        .frame(width: 10, height: 10)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.55)
        .accessibilityHint(isEnabled ? "" : "Future dates are view-only")
        .animation(.easeOut(duration: 0.15), value: isTicked)
    }
}

/// A round checkbox with a checkmark when ticked.
struct CheckboxIndicator: View {
    let isTicked: Bool
    let color: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(isTicked ? color : Color.primary.opacity(0.08))
                .overlay {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(isTicked ? Color.clear : Color.primary.opacity(0.25), lineWidth: 1.5)
                }

            if isTicked {
                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: 26, height: 26)
        .accessibilityHidden(true) // the row itself provides the label
    }
}

/// Small colored dots shown under a day in the week strip.
/// Up to four dots are drawn; extra workouts are summarized as "+N".
struct WorkoutDots: View {
    let workouts: [WorkoutType]
    var maxDots: Int = 4

    var body: some View {
        HStack(spacing: 4) {
            ForEach(workouts.prefix(maxDots), id: \.self) { workout in
                Circle()
                    .fill(workout.color)
                    .frame(width: 7, height: 7)
            }

            if workouts.count > maxDots {
                // "+N" keeps the overflow visible instead of hiding data.
                Text("+\(workouts.count - maxDots)")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(height: 10)
        .accessibilityLabel(
            workouts.isEmpty
                ? "No workouts logged"
                : workouts.map(\.title).joined(separator: ", ")
        )
    }
}