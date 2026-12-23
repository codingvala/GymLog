import Foundation
import Observation

@MainActor
@Observable
final class GitHubSyncController {
    private enum Keys {
        static let owner = "githubRepositoryOwner"
        static let repository = "githubRepositoryName"
    }

    var owner: String
    var repository: String
    private(set) var isConfigured = false
    private(set) var isSyncing = false
    private(set) var statusMessage = "GitHub sync is not configured."

    private let client = GitHubRepositoryClient()
    private var pendingBackup: WorkoutBackup?

    init() {
        owner = UserDefaults.standard.string(forKey: Keys.owner) ?? ""
        repository = UserDefaults.standard.string(forKey: Keys.repository) ?? ""
        do {
            isConfigured = try KeychainTokenStore.load() != nil && !owner.isEmpty && !repository.isEmpty
        } catch {
            statusMessage = "Couldn't read the saved GitHub token."
        }
        if isConfigured {
            statusMessage = "Ready to sync."
        }
    }

    func saveSettings(token: String) throws {
        let cleanOwner = owner.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanRepository = repository.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Self.isValidRepositoryComponent(cleanOwner),
              Self.isValidRepositoryComponent(cleanRepository) else {
            throw GitHubSyncError.invalidConfiguration
        }

        let cleanToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanToken.isEmpty {
            try KeychainTokenStore.save(cleanToken)
        }
        guard try KeychainTokenStore.load() != nil else {
            throw GitHubSyncError.missingToken
        }

        owner = cleanOwner
        repository = cleanRepository
        UserDefaults.standard.set(cleanOwner, forKey: Keys.owner)
        UserDefaults.standard.set(cleanRepository, forKey: Keys.repository)
        isConfigured = true
        statusMessage = "Settings saved. Sync your workouts when ready."
    }

    func removeToken() throws {
        try KeychainTokenStore.delete()
        isConfigured = false
        statusMessage = "GitHub token removed. Workouts remain on this phone."
    }

    func sync(records: [DailyWorkoutRecord]) async throws {
        guard isConfigured else {
            throw GitHubSyncError.missingToken
        }
        let backup = WorkoutBackup(records: records)
        if isSyncing {
            pendingBackup = backup
            statusMessage = "Changes queued for GitHub sync."
            return
        }

        isSyncing = true
        statusMessage = "Syncing workouts…"
        defer { isSyncing = false }

        var nextBackup: WorkoutBackup? = backup
        var lastError: Error?
        while let currentBackup = nextBackup {
            nextBackup = nil
            do {
                guard let token = try KeychainTokenStore.load() else {
                    isConfigured = false
                    throw GitHubSyncError.missingToken
                }
                try await client.upload(
                    currentBackup,
                    owner: owner,
                    repository: repository,
                    token: token
                )
                statusMessage = "Synced \(currentBackup.records.count) day(s) to GitHub."
                lastError = nil
            } catch {
                statusMessage = "GitHub sync failed. Your phone's local data is unchanged."
                lastError = error
            }

            if let pendingBackup {
                nextBackup = pendingBackup
                self.pendingBackup = nil
            }
        }
        if let lastError {
            throw lastError
        }
    }

    private static func isValidRepositoryComponent(_ value: String) -> Bool {
        guard !value.isEmpty, value != ".", value != ".." else { return false }
        return value.range(
            of: #"^[A-Za-z0-9._-]+$"#,
            options: .regularExpression
        ) != nil
    }
}
