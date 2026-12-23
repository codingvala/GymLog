import SwiftUI

/// Monday-to-Sunday strip at the top of the main screen.
///
/// - Today is highlighted and selected by default.
/// - Tapping any day selects it.
/// - Colored dots under a day show which workouts were logged that day.
/// - Swiping the date cards moves to the previous / next week.
struct WeekStrip: View {
    @Binding var weekStart: Date
    @Binding var selectedDate: Date
    let records: [DailyWorkoutRecord]

    @GestureState private var dragTranslation: CGFloat = 0
    @State private var weekChangeDirection = 1

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        VStack(spacing: 10) {
            weekLabel
            weekDays
                .id(DateHelpers.startOfDay(weekStart))
                .transition(weekTransition)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .modifier(CardStyle())
        .padding(.horizontal, 16)
    }

    private var weekLabel: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(DateHelpers.weekTitle(for: weekStart))
                .font(.headline)
                .foregroundStyle(Theme.accent)
                .contentTransition(.opacity)
            HStack(spacing: 4) {
                Text(DateHelpers.weekRangeText(for: weekStart))
                    .contentTransition(.opacity)
                Spacer(minLength: 4)
                Label("Swipe", systemImage: "arrow.left.and.right")
                    .labelStyle(.titleAndIcon)
                    .font(.caption2)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .animation(.easeInOut(duration: 0.2), value: weekStart)
    }

    private var weekTransition: AnyTransition {
        let insertionEdge: Edge = weekChangeDirection > 0 ? .trailing : .leading
        let removalEdge: Edge = weekChangeDirection > 0 ? .leading : .trailing
        return .asymmetric(
            insertion: .move(edge: insertionEdge).combined(with: .opacity),
            removal: .move(edge: removalEdge).combined(with: .opacity)
        )
    }

    private var weekDays: some View {
        LazyVGrid(columns: columns, spacing: 4) {
            ForEach(DateHelpers.days(inWeekStarting: weekStart), id: \.self) { day in
                DayCell(
                    day: day,
                    isSelected: DateHelpers.isSameDay(day, selectedDate),
                    workouts: workouts(on: day),
                    onTap: { select(day) }
                )
            }
        }
        .contentShape(Rectangle())
        .offset(x: dragOffset)
        .simultaneousGesture(
            DragGesture(minimumDistance: 12)
                .updating($dragTranslation) { value, state, _ in
                    guard abs(value.translation.width) > abs(value.translation.height) else { return }
                    state = value.translation.width
                }
                .onEnded { value in
                    let horizontal = value.translation.width
                    guard
                        abs(horizontal) > 70,
                        abs(horizontal) > abs(value.translation.height)
                    else {
                        return
                    }

                    changeWeek(by: horizontal < 0 ? 1 : -1)
                }
        )
        .accessibilityAction(named: Text("Previous week")) {
            weekStart = DateHelpers.addWeeks(-1, to: weekStart)
        }
        .accessibilityAction(named: Text("Next week")) {
            changeWeek(by: 1)
        }
    }

    private var dragOffset: CGFloat {
        min(max(dragTranslation * 0.25, -48), 48)
    }

    /// Workouts logged on a specific day, in display order.
    private func workouts(on day: Date) -> [WorkoutType] {
        WorkoutStore.workouts(on: day, in: records)
    }

    private func select(_ day: Date) {
        withAnimation(.snappy(duration: 0.2)) {
            selectedDate = day
        }
    }

    private func changeWeek(by offset: Int) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.88)) {
            weekChangeDirection = offset
            weekStart = DateHelpers.addWeeks(offset, to: weekStart)
        }
    }
}

/// One day column in the strip.
struct DayCell: View {
    let day: Date
    let isSelected: Bool
    let workouts: [WorkoutType]
    let onTap: () -> Void

    private var isToday: Bool {
        DateHelpers.isSameDay(day, Date())
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                Text(DateHelpers.shortWeekday(for: day))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(dayTextColor)

                Text(DateHelpers.dayNumber(for: day))
                    .font(.system(size: 17, weight: isToday || isSelected ? .bold : .medium, design: .rounded))
                    .foregroundStyle(dayNumberColor)

                WorkoutDots(workouts: workouts)
                    .opacity(isSelected ? 1 : 0.9)
            }
            .frame(maxWidth: .infinity, minHeight: 76)
            .background(dayBackground)
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(dayBorder, lineWidth: isSelected ? 2 : 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
    }

    private var dayTextColor: Color {
        if isSelected { return .white }
        if isToday { return Theme.accent }
        return .secondary
    }

    private var dayNumberColor: Color {
        if isSelected { return .white }
        if isToday { return Theme.accent }
        return .primary
    }

    private var dayBackground: Color {
        if isSelected { return Theme.accent.opacity(0.92) }
        if isToday { return Theme.accent.opacity(0.16) }
        return Color.primary.opacity(0.04)
    }

    private var dayBorder: Color {
        if isSelected { return Theme.accent }
        return Color.primary.opacity(0.08)
    }

    private var accessibilityText: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.timeStyle = .none
        let parts = formatter.string(from: day).components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        let dayName = parts.first ?? ""
        let datePart = parts.dropFirst().joined(separator: ",")
        var text = "\(dayName), \(datePart)"
        if isToday { text += ", today" }
        if isSelected { text += ", selected" }
        if !workouts.isEmpty {
            text += ", \(workouts.map(\.title).joined(separator: ", "))"
        } else {
            text += ", no workouts"
        }
        if DateHelpers.isFutureDay(day) {
            text += ", future date, view only"
        }
        return text
    }
}

#Preview {
    WeekStrip(
        weekStart: .constant(DateHelpers.weekStart(for: Date())),
        selectedDate: .constant(Date()),
        records: []
    )
}
