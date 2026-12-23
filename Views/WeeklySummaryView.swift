import SwiftUI
import SwiftData

/// Calendar view used by the Weekly Summary screen.
///
/// Tapping a day opens a popup with the workouts saved for that date.
struct WeeklySummaryView: View {
    let records: [DailyWorkoutRecord]

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedDate: Date
    @State private var calendarMonthStart: Date
    @State private var showingWorkoutPopup = false

    init(records: [DailyWorkoutRecord], initialDate: Date) {
        self.records = records
        _selectedDate = State(initialValue: initialDate)
        _calendarMonthStart = State(initialValue: initialDate)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header

                    calendar

                    if weekSummaryCounts.values.reduce(0, +) == 0 {
                        Text("No workouts logged in this week yet.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.bottom, 8)
                    } else {
                        weeklySection
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .background(darkBackground)
            .navigationTitle("Weekly Summary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.headline)
                }
            }
            .alert(DateHelpers.longDayTitle(for: selectedDate), isPresented: $showingWorkoutPopup) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(workoutPopupMessage)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Data

    private var darkBackground: Color {
        colorScheme == .dark ? Theme.darkBackground : Theme.background
    }

    /// All records whose start-of-day falls inside the selected date's week.
    private var weekRecords: [DailyWorkoutRecord] {
        let weekStart = DateHelpers.weekStart(for: selectedDate)
        let rangeStart = DateHelpers.startOfDay(weekStart)
        let rangeEnd = DateHelpers.addDays(7, to: rangeStart)
        return records
            .filter {
                let day = DateHelpers.startOfDay($0.date)
                return day >= rangeStart && day < rangeEnd
            }
            .sorted { $0.date < $1.date }
    }

    private var weekSummaryCounts: [WorkoutType: Int] {
        WorkoutStore.weeklyCounts(
            workouts: WorkoutType.allCases,
            inWeekStarting: DateHelpers.weekStart(for: selectedDate),
            records: records
        )
    }

    private var savedWorkoutsOnSelectedDay: [WorkoutType] {
        WorkoutStore.workouts(on: selectedDate, in: records)
    }

    private var trainingDays: Int {
        Set(weekRecords.filter { !$0.workoutTypes.isEmpty }.map { DateHelpers.startOfDay($0.date) }).count
    }

    private var workoutPopupMessage: String {
        guard !savedWorkoutsOnSelectedDay.isEmpty else {
            return "No workouts saved for this date."
        }
        return savedWorkoutsOnSelectedDay.map(\.title).joined(separator: "\n")
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(DateHelpers.weekRangeText(for: selectedDate))
                .font(.title3.weight(.bold))
                .foregroundStyle(.primary)

            Text("Tap any day in the calendar to see what you logged.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }

    // MARK: - Calendar

    private var calendar: some View {
        VStack(spacing: 12) {
            HStack {
                Button {
                    moveMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.accent)
                .accessibilityLabel("Previous month")

                Spacer()

                Text(monthTitle(for: calendarMonthStart))
                    .font(.headline.weight(.semibold))

                Spacer()

                Button {
                    moveMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.headline)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.accent)
                .accessibilityLabel("Next month")
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                ForEach(weekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                ForEach(daysInMonth(), id: \.self) { day in
                    dayCell(day)
                }
            }
        }
        .padding(16)
        .modifier(CardStyle())
    }

    private var weekdaySymbols: [String] {
        ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    }

    private func monthTitle(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }

    /// Every day in the month that contains `calendarMonthStart`, padded to
    /// whole weeks so the grid lines up with Monday.
    private func daysInMonth() -> [Date] {
        let calendar = DateHelpers.calendar
        let monthStart = monthStart(for: calendarMonthStart)

        let gridStart = calendar.date(
            byAdding: .day,
            value: -DateHelpers.weekdayIndex(of: monthStart),
            to: monthStart
        ) ?? monthStart

        return (0..<42).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: gridStart)
        }
    }

    private func isInSameMonth(_ day: Date) -> Bool {
        let calendar = DateHelpers.calendar
        let dayComponents = calendar.dateComponents([.year, .month], from: day)
        let monthComponents = calendar.dateComponents([.year, .month], from: calendarMonthStart)
        return dayComponents.year == monthComponents.year && dayComponents.month == monthComponents.month
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = DateHelpers.isSameDay(day, selectedDate)
        let isInMonth = isInSameMonth(day)
        let workouts = WorkoutStore.workouts(on: day, in: records)
        let hasWorkout = !workouts.isEmpty

        return Button {
            selectedDate = day
            if !isInMonth {
                calendarMonthStart = monthStart(for: day)
            }
            showingWorkoutPopup = true
        } label: {
            VStack(spacing: 3) {
                Text(DateHelpers.dayNumber(for: day))
                    .font(.subheadline.weight(isSelected ? .bold : .medium))
                    .foregroundStyle(dayNumberColor(isSelected: isSelected, isInMonth: isInMonth))

                if hasWorkout {
                    Circle()
                        .fill(Theme.accent)
                        .frame(width: 5, height: 5)
                } else {
                    Color.clear.frame(width: 5, height: 5)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 40)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? Theme.accent.opacity(0.25) : Color.clear)
            )
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Theme.accent, lineWidth: 1.5)
                }
            }
        }
        .buttonStyle(.plain)
        .opacity(isInMonth ? 1 : 0.35)
        .accessibilityLabel(dayAccessibilityLabel(day, hasWorkout: hasWorkout, isSelected: isSelected))
    }

    private func dayNumberColor(isSelected: Bool, isInMonth: Bool) -> Color {
        if isSelected { return .white }
        if isInMonth { return .primary }
        return .secondary
    }

    private func dayAccessibilityLabel(_ day: Date, hasWorkout: Bool, isSelected: Bool) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.timeStyle = .none
        var text = formatter.string(from: day)
        if isSelected { text += ", selected" }
        if hasWorkout {
            text += ", \(WorkoutStore.workouts(on: day, in: records).map(\.title).joined(separator: ", "))"
        } else {
            text += ", no workouts"
        }
        return text
    }

    // MARK: - Weekly roll-up

    private var weeklySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Week totals")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Theme.accent)
                Spacer()
                Text("\(trainingDays) \(trainingDays == 1 ? "day" : "days") trained")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            ForEach(WorkoutType.allCases) { workout in
                let count = weekSummaryCounts[workout] ?? 0
                if count > 0 {
                    HStack(spacing: 10) {
                        Image(systemName: workout.symbol)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(workout.color)
                            .frame(width: 22, alignment: .center)

                        Text(workout.title)
                            .font(.subheadline)

                        Spacer()

                        Text("\(count)")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                    }
                }
            }
        }
        .padding(16)
        .modifier(CardStyle())
    }

    private func monthStart(for date: Date) -> Date {
        let calendar = DateHelpers.calendar
        let components = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: components) ?? date
    }

    private func moveMonth(by offset: Int) {
        let newDate = DateHelpers.addMonths(offset, to: calendarMonthStart)
        calendarMonthStart = monthStart(for: newDate)
        selectedDate = calendarMonthStart
    }
}

#Preview {
    WeeklySummaryView(
        records: [
            DailyWorkoutRecord(date: DateHelpers.startOfDay(Date()), workouts: [.chest, .legs])
        ],
        initialDate: Date()
    )
}