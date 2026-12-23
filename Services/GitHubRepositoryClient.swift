import Foundation

struct WorkoutBackup: Encodable {
    struct Record: Encodable {
        let day: String
        let date: Date
        let workouts: [String]
    }

    let schemaVersion = 2
    let updatedAt: Date
    let records: [Record]

    init(records: [DailyWorkoutRecord]) {
        self.updatedAt = Date()
        let dayFormatter = DateFormatter()
        dayFormatter.calendar = DateHelpers.calendar
        dayFormatter.timeZone = DateHelpers.calendar.timeZone
        dayFormatter.locale = Locale(identifier: "en_US_POSIX")
        dayFormatter.dateFormat = "yyyy-MM-dd"
        self.records = records
            .sorted { $0.date < $1.date }
            .map {
                Record(
                    day: dayFormatter.string(from: $0.date),
                    date: $0.date,
                    workouts: $0.workouts
                )
            }
    }
}

struct GitHubRepositoryClient {
    private struct ExistingFile: Decodable {
        let sha: String
    }

    private struct APIErrorResponse: Decodable {
        let message: String?
    }

    private struct UpdateFile: Encodable {
        let message: String
        let content: String
        let sha: String?
    }

    func upload(
        _ backup: WorkoutBackup,
        owner: String,
        repository: String,
        token: String
    ) async throws {
        let url = try contentsURL(owner: owner, repository: repository)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let content = try encoder.encode(backup).base64EncodedString()

        do {
            let existingFile = try await fetchExistingFile(at: url, token: token)
            try await updateFile(
                at: url,
                token: token,
                content: content,
                sha: existingFile?.sha
            )
        } catch let error as GitHubSyncError {
            guard case .httpStatus(409, _) = error else { throw error }

            let latestFile = try await fetchExistingFile(at: url, token: token)
            try await updateFile(
                at: url,
                token: token,
                content: content,
                sha: latestFile?.sha
            )
        }
    }

    private func updateFile(at url: URL, token: String, content: String, sha: String?) async throws {
        let body = try JSONEncoder().encode(
            UpdateFile(
                message: "Sync GymLog workouts",
                content: content,
                sha: sha
            )
        )

        var request = makeRequest(url: url, token: token, method: "PUT")
        request.httpBody = body
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response, data: data)
    }

    private func fetchExistingFile(at url: URL, token: String) async throws -> ExistingFile? {
        let request = makeRequest(url: url, token: token, method: "GET")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw GitHubSyncError.invalidResponse
        }
        if httpResponse.statusCode == 404 {
            return nil
        }
        try validate(httpResponse, data: data)
        return try JSONDecoder().decode(ExistingFile.self, from: data)
    }

    private func contentsURL(owner: String, repository: String) throws -> URL {
        var components = URLComponents(string: "https://api.github.com")
        components?.path = "/repos/\(owner)/\(repository)/contents/workouts.json"
        guard let url = components?.url else {
            throw GitHubSyncError.invalidRepository
        }
        return url
    }

    private func makeRequest(url: URL, token: String, method: String) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        if method == "GET" {
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        }
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.setValue("GymLog iOS", forHTTPHeaderField: "User-Agent")
        return request
    }

    private func validate(_ response: URLResponse, data: Data) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw GitHubSyncError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = try? JSONDecoder().decode(APIErrorResponse.self, from: data).message
            throw GitHubSyncError.httpStatus(httpResponse.statusCode, message)
        }
    }
}

enum GitHubSyncError: LocalizedError {
    case invalidRepository
    case invalidResponse
    case invalidConfiguration
    case missingToken
    case httpStatus(Int, String?)

    var errorDescription: String? {
        switch self {
        case .invalidRepository:
            return "Enter a valid GitHub account and repository name."
        case .invalidResponse:
            return "GitHub returned an invalid response."
        case .invalidConfiguration:
            return "Enter your GitHub account and repository name."
        case .missingToken:
            return "Save a GitHub token in the settings first."
        case .httpStatus(let status, let message):
            if let message, !message.isEmpty {
                return "GitHub returned HTTP \(status): \(message)"
            }
            return "GitHub returned HTTP \(status). Check the repository and token permissions, then try again."
        }
    }
}
