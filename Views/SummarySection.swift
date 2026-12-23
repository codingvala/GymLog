import SwiftUI

/// Weekly summary: how many times each muscle group was trained in the
/// displayed week, plus the number of days with any workout.
struct SummarySection: View {
    let counts: [WorkoutType: Int]
    let trainingDays: Int

    private var totalEntries: Int {
        counts.values.reduce(0, +)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Weekly Summary")
                    .font(.headline.weight(.bold)) // Make header bolder
                    .foregroundStyle(Theme.accent)
                Spacer()
                Text("\(trainingDays) \(trainingDays == 1 ? "day" : "days") trained")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if totalEntries == 0 {
                Text("No workouts logged this week yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
            } else {
                VStack(spacing: 10) {
                    ForEach(WorkoutType.allCases) { workout in
                        SummaryRow(
                            workout: workout,
                            count: counts[workout] ?? 0,
                            total: max(totalEntries, 1)
                        )
                    }
                }
            }
        }
        .padding(16)
        .modifier(CardStyle())
        .padding(.horizontal, 16)
    }
}

private struct SummaryRow: View {
    let workout: WorkoutType
    let count: Int
    let total: Int

    private var fraction: CGFloat {
        guard total > 0 else { return 0 }
        return min(max(CGFloat(count) / CGFloat(total), 0), 1)
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                Image(systemName: workout.symbol)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(workout.color)
                    .frame(width: 22, alignment: .center)

                Text(workout.title)
                    .font(.subheadline)
                    .foregroundStyle(.primary)

                Spacer()

                Text(count > 0 ? "\(count)" : "—")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(count > 0 ? .primary : .secondary)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Theme.accent.opacity(0.12))

                    Capsule()
                        .fill(workout.color)
                        .frame(width: proxy.size.width * fraction)
                }
            }
            .frame(height: 7)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(workout.title): \(count) times")
    }
}

#Preview {
    SummarySection(
        counts: [
            .chest: 3,
            .legs: 2,
            .cardio: 1,
            .back: 1
        ],
        trainingDays: 3
    )
}
