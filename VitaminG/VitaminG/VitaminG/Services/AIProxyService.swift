import Foundation
import Observation

// MARK: - Supporting Codable Types

struct GoalPayload: Codable {
    let title: String
    let category: String
}

struct AIRequest: Codable {
    let type: String
    let goals: [GoalPayload]
    let streak: Int
    let token: String
    /// Season.rawValue ("holiday" | "newYear" | "summer" | "evergreen"). Optional so older
    /// Worker builds ignore it; the Worker allowlists it and maps it to a fixed server-side
    /// sentence — the raw string never reaches the prompt. Omitted from JSON when nil.
    let season: String?

    init(type: String, goals: [GoalPayload], streak: Int, token: String, season: Season? = nil) {
        self.type = type
        self.goals = goals
        self.streak = streak
        self.token = token
        self.season = season?.rawValue
    }
}

struct MotivationResponse: Codable {
    let text: String
}

struct SuggestionsResponse: Codable {
    let suggestions: [String]
}

// MARK: - MotivationResult

enum MotivationResult {
    case claude(String)
    case fallback(String)

    var text: String {
        switch self {
        case .claude(let t), .fallback(let t): return t
        }
    }

    var isClaude: Bool {
        if case .claude = self { return true }
        return false
    }
}

// MARK: - AIProxyServiceProtocol

protocol AIProxyServiceProtocol {
    func fetchMotivation(goals: [GoalPayload], streak: Int) async -> MotivationResult
    func fetchSuggestions(goals: [GoalPayload]) async -> [String]
}

// MARK: - AIProxyService

/// Singleton @Observable network service conforming to AIProxyServiceProtocol.
/// Posts to the Cloudflare Worker proxy at workerURL, caches Claude responses under
/// date-key UserDefaults entries (D-03/D-06), and silently falls back to VGQuoteBank
/// or staticSuggestions on any network error (T-28-08).
///
/// Security: the worker token is read from the gitignored VGSecrets.swift
/// (created from VGSecrets.swift.template). It must NEVER appear
/// as a string literal in source (T-28-02, revised). If the token is missing
/// (misconfigured build), requests are skipped and the app silently uses fallbacks —
/// the same behavior as any network failure.
/// No Anthropic API key appears in this file; only the Cloudflare Worker URL is referenced (T-28-01).
@Observable
final class AIProxyService: AIProxyServiceProtocol {

    // MARK: - Singleton

    nonisolated static let shared = AIProxyService()
    private init() {}

    // MARK: - Configuration

    /// Read from VGSecrets.swift, a gitignored file created from
    /// VGSecrets.swift.template (repo root). The Services folder is an Xcode
    /// synchronized group, so the file joins the target automatically.
    /// The token must NEVER appear as a literal in any committed file.
    private static let workerToken = VGSecrets.workerToken

    private static let workerURL = "https://vg-ai-proxy.kileharrington.workers.dev/ai"

    // MARK: - Static Fallback Suggestions (D-07)

    /// Canonical 3-item static fallback list. Must match Worker's fallback array.
    static let staticSuggestions: [String] = [
        "Read for 15 minutes daily",
        "Drink 8 glasses of water",
        "Meditate for 5 minutes"
    ]

    // MARK: - Cache Key Generators (D-03, D-06)

    /// Shared date formatter for cache keys.
    /// IMPORTANT: timeZone must be .current — ISO8601DateFormatter defaults to UTC,
    /// but the date passed in is Calendar.current.startOfDay (local midnight).
    /// Without this, users in UTC-positive timezones (e.g. Europe, Asia, Australia)
    /// get yesterday's date string until their local time passes UTC midnight,
    /// shifting the "new day" refresh boundary away from local midnight.
    private static let keyDateFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        formatter.timeZone = .current
        return formatter
    }()

    private static let motivationKeyPrefix = "vg_motivation_"
    private static let suggestionsKeyPrefix = "vg_suggestions_"

    /// Returns the UserDefaults key for today's motivation copy.
    /// Format: "vg_motivation_YYYY-MM-DD_<season>" in the user's local timezone.
    /// The season suffix means copy cached before a season change is never reused.
    static func motivationKey(for date: Date, season: Season) -> String {
        motivationKeyPrefix + keyDateFormatter.string(from: date) + "_" + season.rawValue
    }

    /// Returns the UserDefaults key for today's suggestions array.
    /// Format: "vg_suggestions_YYYY-MM-DD_<season>" in the user's local timezone.
    static func suggestionsKey(for date: Date, season: Season) -> String {
        suggestionsKeyPrefix + keyDateFormatter.string(from: date) + "_" + season.rawValue
    }

    /// Removes stale cache entries so UserDefaults doesn't grow by two keys per day forever.
    /// Keeps only today's keys for the current season; older dates, other seasons, and the
    /// pre-season "vg_motivation_YYYY-MM-DD" format all share the prefixes and are removed.
    private static func pruneStaleCacheKeys(keeping todayMotivation: String, _ todaySuggestions: String) {
        let defaults = UserDefaults.standard
        for key in defaults.dictionaryRepresentation().keys {
            let isDateKey = key.hasPrefix(motivationKeyPrefix) || key.hasPrefix(suggestionsKeyPrefix)
            if isDateKey && key != todayMotivation && key != todaySuggestions {
                defaults.removeObject(forKey: key)
            }
        }
    }

    /// Claude occasionally returns markdown (heading markers, bold) despite prompt
    /// instructions, and the dose card renders plain text — a leading "# " would
    /// show literally. Strips per-line heading markers and bold/italic asterisks.
    private static func stripMarkdown(_ raw: String) -> String {
        raw.split(separator: "\n", omittingEmptySubsequences: false)
            .map { line -> String in
                var s = String(line)
                while s.hasPrefix("#") { s.removeFirst() }
                return s.replacingOccurrences(of: "**", with: "")
                    .trimmingCharacters(in: .whitespaces)
            }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - fetchMotivation (AI-02)

    /// Returns today's Claude motivation copy, reading from UserDefaults cache first.
    /// On cache miss, POSTs to the Worker. On any error, falls back to VGQuoteBank.
    /// Only successful Claude responses are written to the cache (not fallback text).
    func fetchMotivation(goals: [GoalPayload], streak: Int) async -> MotivationResult {
        let today = Calendar.current.startOfDay(for: Date())
        let season = Season.current()
        let key = Self.motivationKey(for: today, season: season)
        Self.pruneStaleCacheKeys(keeping: key, Self.suggestionsKey(for: today, season: season))

        // Cache hit: return stored copy as .claude without network call (Test 1)
        // Sanitized on read so copies cached before markdown stripping existed are cleaned too.
        if let cached = UserDefaults.standard.string(forKey: key) {
            return .claude(Self.stripMarkdown(cached))
        }

        // Network path
        let payload = AIRequest(type: "motivation", goals: goals, streak: streak, token: Self.workerToken, season: season)
        do {
            let data = try await post(payload)
            let response = try JSONDecoder().decode(MotivationResponse.self, from: data)
            let text = Self.stripMarkdown(response.text)
            guard !text.isEmpty else {
                return fallbackMotivation()
            }
            // Write only successful Claude text to cache — never fallback (PATTERNS.md anti-pattern)
            UserDefaults.standard.set(text, forKey: key)
            return .claude(text)
        } catch {
            return fallbackMotivation()
        }
    }

    // MARK: - fetchSuggestions (AI-01)

    /// Returns today's AI goal suggestions, reading from JSON Data cache first.
    /// On cache miss, POSTs to the Worker. On any error, returns staticSuggestions.
    /// Suggestions are stored as JSON-encoded Data (not [String]) per Pitfall 1 / T-28-05.
    func fetchSuggestions(goals: [GoalPayload]) async -> [String] {
        let today = Calendar.current.startOfDay(for: Date())
        let season = Season.current()
        let key = Self.suggestionsKey(for: today, season: season)
        Self.pruneStaleCacheKeys(keeping: Self.motivationKey(for: today, season: season), key)

        // Cache hit: decode [String] from JSON Data (Pitfall 1: not UserDefaults set([String]) — only Data)
        if let cachedData = UserDefaults.standard.data(forKey: key),
           let cached = try? JSONDecoder().decode([String].self, from: cachedData) {
            return cached
        }

        // Network path
        let payload = AIRequest(type: "suggestions", goals: goals, streak: 0, token: Self.workerToken, season: season)
        do {
            let data = try await post(payload)
            let response = try JSONDecoder().decode(SuggestionsResponse.self, from: data)
            let suggestions = Array(response.suggestions.prefix(3))
            guard suggestions.count == 3 else {
                return Self.staticSuggestions
            }
            // Encode [String] to Data before writing (T-28-05 mitigation, Pitfall 1)
            let cacheData = try JSONEncoder().encode(suggestions)
            UserDefaults.standard.set(cacheData, forKey: key)
            return suggestions
        } catch {
            return Self.staticSuggestions
        }
    }

    // MARK: - Private Network Layer

    /// Posts an AIRequest payload to the Worker and returns the raw response Data.
    /// Throws URLError on missing token, bad URL, non-2xx HTTP status, or network failure.
    /// timeoutInterval = 10 caps wait time (T-28-08 DoS mitigation).
    private func post(_ payload: AIRequest) async throws -> Data {
        // Missing token = misconfigured build. Skip the network round-trip entirely;
        // callers fall back exactly as they would on any network error.
        guard !Self.workerToken.isEmpty else {
            throw URLError(.userAuthenticationRequired)
        }
        guard let url = URL(string: Self.workerURL) else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10
        request.httpBody = try JSONEncoder().encode(payload)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return data
    }

    // MARK: - Fallback

    /// Returns the VGQuoteBank day-of-year quote as a .fallback result.
    /// This result is NEVER written to the UserDefaults motivation cache key.
    private func fallbackMotivation() -> MotivationResult {
        return .fallback(VGQuoteBank.todaysQuote().text)
    }
}
