import SwiftData
import SwiftUI

struct GitHubSettingsView: View {
    @Bindable var controller: GitHubSyncController
    let records: [DailyWorkoutRecord]

    @Environment(\.dismiss) private var dismiss
    @State private var token = ""
    @State private var errorMessage: String?
    @State private var isShowingError = false

    var body: some View {
        NavigationStack {
            Form {
                Section("GitHub repository") {
                    TextField("Account or organization", text: $controller.owner)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Repository name", text: $controller.repository)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Fine-grained token", text: $token)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Text("Limit the token to this repository with Contents read and write access. The token is stored in this iPhone's Keychain, not in the app's files.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button("Save Settings and Sync") {
                        Task {
                            do {
                                try controller.saveSettings(token: token)
                                token = ""
                                try await controller.sync(records: records)
                            } catch {
                                errorMessage = error.localizedDescription
                                isShowingError = true
                            }
                        }
                    }
                    .disabled(controller.isSyncing)

                    Button("Sync Now") {
                        Task {
                            do {
                                try await controller.sync(records: records)
                            } catch {
                                errorMessage = error.localizedDescription
                                isShowingError = true
                            }
                        }
                    }
                    .disabled(controller.isSyncing || !controller.isConfigured)

                    if controller.isConfigured {
                        Button("Remove GitHub Token", role: .destructive) {
                            do {
                                try controller.removeToken()
                            } catch {
                                errorMessage = error.localizedDescription
                                isShowingError = true
                            }
                        }
                    }
                }

                Section("Sync status") {
                    if controller.isSyncing {
                        ProgressView(controller.statusMessage)
                    } else {
                        Text(controller.statusMessage)
                            .foregroundStyle(.secondary)
                    }
                    Text("Workout changes are saved on this phone first. If GitHub sync fails, the local data stays intact; use Sync Now to retry.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("GitHub Sync")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("GitHub sync failed", isPresented: $isShowingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "Please check your settings and try again.")
            }
        }
    }
}
