import XCTest
@testable import VitaminG

// Wave 0 RED test stubs for AIProxyService.
//
// These tests REFERENCE types that Plan 02 (Wave 1) will introduce:
//   AIProxyService, AIProxyServiceProtocol, MotivationResult, GoalPayload,
//   AIProxyService.staticSuggestions, AIProxyService.shared
//
// The VitaminGTests target build WILL FAIL until Plan 02 adds AIProxyService.swift —
// this is the expected Wave 0 RED state. Plan 02 turns these GREEN.
//
// Analog: ExploreViewModelTests.swift (UserDefaults teardown pattern, @MainActor + XCTestCase)
// Ref: 28-VALIDATION.md Wave 0 Requirements, 28-RESEARCH.md Validation Architecture (lines 902–964)

@MainActor
final class AIProxyServiceTests: XCTestCase {

    // MARK: - Today's cache key (used in setUp/tearDown)

    /// Keys come from AIProxyService itself so tests track the real format
    /// ("vg_<kind>_YYYY-MM-DD_<season>", local timezone).
    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    private var motivationKey: String { AIProxyService.motivationKey(for: today, season: .current()) }
    private var suggestionsKey: String { AIProxyService.suggestionsKey(for: today, season: .current()) }

    // MARK: - setUp / tearDown

    override func setUp() {
        super.setUp()
        // Remove both today's cache keys to prevent test cross-contamination (Pitfall 1)
        UserDefaults.standard.removeObject(forKey: motivationKey)
        UserDefaults.standard.removeObject(forKey: suggestionsKey)
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: motivationKey)
        UserDefaults.standard.removeObject(forKey: suggestionsKey)
        super.tearDown()
    }

    // MARK: - Cache hit / miss tests (AI-02)

    /// Cache hit: seeds UserDefaults motivation key and expects AIProxyService to return it
    /// without a network call. Validates .claude result and correct text.
    func test_fetchMotivation_cacheHit_returnsWithoutNetwork() async {
        // Seed the cache with a known motivation string
        UserDefaults.standard.set("Cached motivation text", forKey: motivationKey)

        let result = await AIProxyService.shared.fetchMotivation(goals: [], streak: 0)

        XCTAssertEqual(result.text, "Cached motivation text",
                       "Cache hit must return the stored motivation text")
        XCTAssertTrue(result.isClaude,
                      "Cache hit must return MotivationResult.claude — cached copy is treated as Claude content")
    }

    /// Network error path: uses MockAIProxyService returning .fallback to verify
    /// the fallback mechanism produces a non-empty, non-Claude result.
    func test_fetchMotivation_networkError_returnsFallback() async {
        let mock = MockAIProxyService(shouldFailMotivation: true)
        let result = await mock.fetchMotivation(goals: [], streak: 0)

        XCTAssertFalse(result.isClaude,
                       "Network error must return MotivationResult.fallback, not .claude")
        XCTAssertFalse(result.text.isEmpty,
                       "Fallback motivation text must not be empty")
    }

    // MARK: - Suggestions cache hit / miss tests (AI-01)

    /// Cache hit: seeds UserDefaults suggestions key (as JSON Data per Pitfall 1) and
    /// expects AIProxyService to return the cached array without a network call.
    func test_fetchSuggestions_cacheHit_returnsCachedArray() async {
        // Encode [String] to Data — MUST use JSONEncoder (Pitfall 1: not set([String], forKey:))
        let expected = ["A", "B", "C"]
        let cacheData = try! JSONEncoder().encode(expected)
        UserDefaults.standard.set(cacheData, forKey: suggestionsKey)

        let result = await AIProxyService.shared.fetchSuggestions(goals: [])

        XCTAssertEqual(result, expected,
                       "Cache hit must return the JSON-encoded [String] stored in UserDefaults")
    }

    /// Network error path: uses MockAIProxyService returning staticSuggestions to verify
    /// the static fallback is the canonical 3-item list.
    func test_fetchSuggestions_networkError_returnsStaticFallback() async {
        let mock = MockAIProxyService(shouldFailSuggestions: true)
        let result = await mock.fetchSuggestions(goals: [])

        XCTAssertEqual(result, AIProxyService.staticSuggestions,
                       "Network error must return AIProxyService.staticSuggestions verbatim")
        XCTAssertEqual(result, ["Read for 15 minutes daily", "Drink 8 glasses of water", "Meditate for 5 minutes"],
                       "Static fallback must match the canonical 3 suggestions (D-07)")
    }

    // MARK: - Date key format tests (AI-01, AI-02)

    /// Validates the motivation UserDefaults key matches the expected "vg_motivation_YYYY-MM-DD" format.
    func test_motivationKey_matchesYYYYMMDDFormat() {
        let key = motivationKey  // "vg_motivation_YYYY-MM-DD" per D-03

        XCTAssertTrue(key.hasPrefix("vg_motivation_"),
                      "Motivation key must start with 'vg_motivation_' prefix")

        let pattern = "^vg_motivation_\\d{4}-\\d{2}-\\d{2}_(holiday|newYear|summer|evergreen)$"
        let regex = try! NSRegularExpression(pattern: pattern)
        let range = NSRange(key.startIndex..., in: key)
        let matches = regex.numberOfMatches(in: key, range: range)
        XCTAssertEqual(matches, 1,
                       "Motivation key must match YYYY-MM-DD date format: got '\(key)'")
    }

    /// Validates the suggestions UserDefaults key matches the expected "vg_suggestions_YYYY-MM-DD" format.
    func test_suggestionsKey_matchesYYYYMMDDFormat() {
        let key = suggestionsKey  // "vg_suggestions_YYYY-MM-DD" per D-06

        XCTAssertTrue(key.hasPrefix("vg_suggestions_"),
                      "Suggestions key must start with 'vg_suggestions_' prefix")

        let pattern = "^vg_suggestions_\\d{4}-\\d{2}-\\d{2}_(holiday|newYear|summer|evergreen)$"
        let regex = try! NSRegularExpression(pattern: pattern)
        let range = NSRange(key.startIndex..., in: key)
        let matches = regex.numberOfMatches(in: key, range: range)
        XCTAssertEqual(matches, 1,
                       "Suggestions key must match YYYY-MM-DD date format: got '\(key)'")
    }

    // MARK: - Season (request payload + cache key)

    /// Decodes the JSON body AIProxyService would POST, as a plain dictionary.
    private func encodedBody(_ request: AIRequest) throws -> [String: Any] {
        let data = try JSONEncoder().encode(request)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    /// Valid season: the wire value is the Season raw value the Worker allowlists.
    func test_aiRequest_validSeason_isEncoded() throws {
        let body = try encodedBody(AIRequest(type: "motivation", goals: [], streak: 3, token: "t", season: .holiday))
        XCTAssertEqual(body["season"] as? String, "holiday")
    }

    /// Missing season: the key is omitted entirely (Worker treats it as "evergreen").
    func test_aiRequest_missingSeason_isOmitted() throws {
        let body = try encodedBody(AIRequest(type: "motivation", goals: [], streak: 3, token: "t"))
        XCTAssertNil(body["season"], "A nil season must not be sent as null or an empty string")
    }

    /// Junk season: the client can only send Season raw values, and every one of them must be
    /// in the Worker's SEASON_CONTEXT allowlist. Junk strings from other clients are handled
    /// server-side (worker/test-worker.sh Test 6) by falling back to "evergreen".
    func test_aiRequest_seasonWireValues_matchWorkerAllowlist() throws {
        let workerAllowlist: Set<String> = ["holiday", "newYear", "summer", "evergreen"]
        for season in Season.allCases {
            let body = try encodedBody(AIRequest(type: "suggestions", goals: [], streak: 0, token: "t", season: season))
            let wire = try XCTUnwrap(body["season"] as? String)
            XCTAssertTrue(workerAllowlist.contains(wire), "\(wire) is not accepted by the Worker")
        }
        XCTAssertEqual(Set(Season.allCases.map(\.rawValue)), workerAllowlist)
    }

    /// The same day in a different season produces a different cache key, so a message cached
    /// before the season changed is never reused.
    func test_cacheKey_differsBySeason() {
        XCTAssertNotEqual(AIProxyService.motivationKey(for: today, season: .summer),
                          AIProxyService.motivationKey(for: today, season: .holiday))
        XCTAssertNotEqual(AIProxyService.suggestionsKey(for: today, season: .summer),
                          AIProxyService.suggestionsKey(for: today, season: .holiday))
    }

    /// pruneStaleCacheKeys (run on every fetch) removes pre-season-format keys, other seasons'
    /// keys and older dates, and keeps the current season's key for today.
    func test_fetchMotivation_prunesOldAndOtherSeasonKeys() async {
        let otherSeason: Season = Season.current() == .holiday ? .summer : .holiday
        let legacyKey = "vg_motivation_" + String(motivationKey.dropFirst("vg_motivation_".count).prefix(10))
        let otherSeasonKey = AIProxyService.motivationKey(for: today, season: otherSeason)
        let oldDateKey = "vg_suggestions_2020-01-01_summer"
        let defaults = UserDefaults.standard
        defaults.set("pre-season copy", forKey: legacyKey)
        defaults.set("other-season copy", forKey: otherSeasonKey)
        defaults.set(Data("[]".utf8), forKey: oldDateKey)
        defaults.set("current copy", forKey: motivationKey)
        defer { [legacyKey, otherSeasonKey, oldDateKey].forEach { defaults.removeObject(forKey: $0) } }

        let result = await AIProxyService.shared.fetchMotivation(goals: [], streak: 0)

        XCTAssertEqual(result.text, "current copy")
        XCTAssertNil(defaults.object(forKey: legacyKey), "Pre-season key format must be pruned")
        XCTAssertNil(defaults.object(forKey: otherSeasonKey), "Other season's key must be pruned")
        XCTAssertNil(defaults.object(forKey: oldDateKey), "Older dates must be pruned")
        XCTAssertNotNil(defaults.object(forKey: motivationKey), "Today's current-season key is kept")
    }
}

// MARK: - MockAIProxyService

/// Inline mock conforming to AIProxyServiceProtocol for dependency injection in tests.
/// Returns configurable MotivationResult and [String] without any network call.
/// Defined here (not in a separate file) so Wave 0 test file is self-contained.
private struct MockAIProxyService: AIProxyServiceProtocol {

    var shouldFailMotivation: Bool = false
    var shouldFailSuggestions: Bool = false
    var mockMotivationResult: MotivationResult = .fallback("fallback text")
    var mockSuggestions: [String] = AIProxyService.staticSuggestions

    func fetchMotivation(goals: [GoalPayload], streak: Int) async -> MotivationResult {
        if shouldFailMotivation {
            return .fallback("fallback text")
        }
        return mockMotivationResult
    }

    func fetchSuggestions(goals: [GoalPayload]) async -> [String] {
        if shouldFailSuggestions {
            return AIProxyService.staticSuggestions
        }
        return mockSuggestions
    }
}
