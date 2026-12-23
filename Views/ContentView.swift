import SwiftData
import SwiftUI
#if os(iOS)
import UIKit
#endif

struct ContentView: View {
    init() {}

    @Environment(\.modelContext) private var context
    @Query(sort: \DailyWorkoutRecord.date) private var records: [DailyWorkoutRecord]

    @State private var uiState = WorkoutUIState()
    @State private var showWeeklySummary = false
    @State private var showResetConfirmation = false
    @State private var showSaveError = false
    @State private var saveErrorTitle = "Couldn't update data"
    @State private var saveErrorMessage = "Your data could not be updated in the phone's local store. Please try again."
    @State private var showSavedToast = false
    @State private var showGitHubSettings = false
    @State private var githubSync = GitHubSyncController()
    @AppStorage("darkMode") private var darkMode = true

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                WeekStrip(
                    weekStart: Binding(
                        get: { uiState.displayedWeekStart },
                        set: { newValue in
                            uiState.displayedWeekStart = newValue
                            // Keep the selection inside the new week.
                            uiState.shiftWeekByDisplaying(newValue, records: records)
                        }
                    ),
                    selectedDate: Binding(
                        get: { uiState.selectedDate },
                        set: { newValue in
                            uiState.selectDay(newValue, records: records)
                        }
                    ),
                    records: records
                )

                ChecklistView(
                    uiState: uiState,
                    records: records,
                    onSave: save,
                    onDelete: deleteSelectedDay
                )
                .layoutPriority(1)

                Button {
                    showWeeklySummary = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                        Text("Weekly Summary")
                            .font(.headline)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent.opacity(0.12))
                .padding(.horizontal, 16)

                Spacer(minLength: 0)
            }
            .padding(.top, 8)
            .background(darkMode ? Theme.darkBackground : Theme.background)
            .navigationTitle("Gym Log")
            .navigationBarTitleDisplayMode(.inline)
            .tint(Theme.accent)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        darkMode.toggle()
                    } label: {
                        Image(systemName: darkMode ? "sun.max" : "moon")
                            .foregroundStyle(Theme.accent)
                    }
                    .accessibilityLabel("Switch light or dark mode")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showGitHubSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundStyle(Theme.accent)
                    }
                    .accessibilityLabel("GitHub sync settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        showResetConfirmation = true
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(Theme.accent)
                    }
                    .accessibilityLabel("Clear all data")
                    .disabled(records.isEmpty)
                }
            }
            .alert("Clear all data?", isPresented: $showResetConfirmation) {
                Button("Clear", role: .destructive) {
                    do {
                        try WorkoutStore.deleteAll(context: context)
                        uiState.loadDraft(for: uiState.selectedDate, records: [])
                        syncToGitHub(records: [])
                    } catch {
                        saveErrorTitle = "Couldn't update data"
                        saveErrorMessage = "Your data could not be cleared from the phone's local store. Please try again."
                        showSaveError = true
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This deletes every logged workout on this phone and cannot be undone.")
            }
            .alert(saveErrorTitle, isPresented: $showSaveError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(saveErrorMessage)
            }
            .sheet(isPresented: $showWeeklySummary) {
                WeeklySummaryView(
                    records: records,
                    initialDate: uiState.selectedDate
                )
            }
            .sheet(isPresented: $showGitHubSettings) {
                GitHubSettingsView(controller: githubSync, records: records)
            }
            .onAppear {
                // Default to today when opening the app.
                uiState.selectDay(Date(), records: records)
            }
            .task {
                // @Query can lag behind the first fetch on the first run.
                // Re-sync the draft and summary once the store has data.
                if !records.isEmpty {
                    uiState.refreshDraft(records: records)
                }
            }
            .overlay(alignment: .bottom) {
                if showSavedToast {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.white)
                        Text("Saved for \(DateHelpers.longDayTitle(for: DateHelpers.startOfDay(uiState.selectedDate)))")
                            .foregroundStyle(.white)
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(
                        Capsule(style: .continuous)
                            .fill(Theme.accent)
                    )
                    .padding(.bottom, 20)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    /// Saves the current checklist for the selected date.
    private func save(_ workouts: [WorkoutType]) {
        do {
            let day = DateHelpers.startOfDay(uiState.selectedDate)
            let savedRecord = try WorkoutStore.save(workouts, for: day, context: context)

            // Reflect the save immediately. The @Query `records` array may not
            // have refreshed yet inside the same runloop, so build the array
            // with the just-saved record included instead of re-reading the
            // stale one (which could wipe the ticks we just saved).
            var updatedRecords = records
            WorkoutPersistence.upsertIn(&updatedRecords, savedRecord, for: day)
            uiState.loadDraft(for: day, records: updatedRecords)
            syncToGitHub(records: updatedRecords)

#if os(iOS)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
#endif
            showSavedToast = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                withAnimation(.easeOut(duration: 0.25)) {
                    showSavedToast = false
                }
            }
        } catch {
            saveErrorTitle = "Couldn't update data"
            saveErrorMessage = "Your data could not be saved in the phone's local store. Please try again."
            showSaveError = true
        }
    }

    /// Removes the selected day's record and clears the checklist.
    private func deleteSelectedDay() {
        do {
            let day = DateHelpers.startOfDay(uiState.selectedDate)
            try WorkoutStore.delete(for: day, context: context)
            var updatedRecords = records
            WorkoutPersistence.upsertIn(&updatedRecords, nil, for: day)
            uiState.loadDraft(for: day, records: updatedRecords)
            syncToGitHub(records: updatedRecords)
        } catch {
            saveErrorTitle = "Couldn't update data"
            saveErrorMessage = "Your data could not be deleted from the phone's local store. Please try again."
            showSaveError = true
        }
    }

    private func syncToGitHub(records: [DailyWorkoutRecord]) {
        guard githubSync.isConfigured else { return }
        Task {
            do {
                try await githubSync.sync(records: records)
            } catch {
                saveErrorTitle = "Saved locally, but GitHub sync failed"
                saveErrorMessage = error.localizedDescription
                showSaveError = true
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: DailyWorkoutRecord.self, inMemory: true)
}
