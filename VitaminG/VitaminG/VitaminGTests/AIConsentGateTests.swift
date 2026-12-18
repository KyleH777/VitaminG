import XCTest
@testable import VitaminG

/// AIViewModel must not call the AI service (and so must not send goal titles off-device)
/// unless the user has granted AI consent.
@MainActor
final class AIConsentGateTests: XCTestCase {

    private final class SpyService: AIProxyServiceProtocol {
        var motivationCalls = 0
        var suggestionCalls = 0

        func fetchMotivation(goals: [GoalPayload], streak: Int) async -> MotivationResult {
            motivationCalls += 1
            return .claude("live copy")
        }

        func fetchSuggestions(goals: [GoalPayload]) async -> [String] {
            suggestionCalls += 1
            return ["one", "two", "three"]
        }
    }

    func test_withoutConsent_serviceIsNeverCalled_andFallbacksShow() async {
        let spy = SpyService()
        let viewModel = AIViewModel(service: spy, hasConsent: { false })

        await viewModel.refreshMotivationIfNeeded(goals: [], events: [])
        await viewModel.refreshSuggestionsIfNeeded(goals: [], events: [])

        XCTAssertEqual(spy.motivationCalls, 0)
        XCTAssertEqual(spy.suggestionCalls, 0)
        XCTAssertFalse(viewModel.motivationResult.isClaude)
        XCTAssertEqual(viewModel.suggestions, AIProxyService.staticSuggestions)
    }

    func test_withConsent_serviceIsCalled() async {
        let spy = SpyService()
        let viewModel = AIViewModel(service: spy, hasConsent: { true })

        await viewModel.refreshMotivationIfNeeded(goals: [], events: [])
        await viewModel.refreshSuggestionsIfNeeded(goals: [], events: [])

        XCTAssertEqual(spy.motivationCalls, 1)
        XCTAssertEqual(spy.suggestionCalls, 1)
        XCTAssertTrue(viewModel.motivationResult.isClaude)
        XCTAssertEqual(viewModel.suggestions, ["one", "two", "three"])
    }

    func test_revokingConsent_replacesLiveCopyWithFallbacks() async {
        let spy = SpyService()
        var allowed = true
        let viewModel = AIViewModel(service: spy, hasConsent: { allowed })

        await viewModel.refreshMotivationIfNeeded(goals: [], events: [])
        await viewModel.refreshSuggestionsIfNeeded(goals: [], events: [])
        allowed = false
        await viewModel.refreshMotivationIfNeeded(goals: [], events: [])
        await viewModel.refreshSuggestionsIfNeeded(goals: [], events: [])

        XCTAssertEqual(spy.motivationCalls, 1)
        XCTAssertEqual(spy.suggestionCalls, 1)
        XCTAssertFalse(viewModel.motivationResult.isClaude)
        XCTAssertEqual(viewModel.suggestions, AIProxyService.staticSuggestions)
    }

    func test_status_defaultsToUndecided_andRoundTrips() {
        let defaults = UserDefaults.standard
        let previous = defaults.string(forKey: AIConsent.storageKey)
        defer {
            if let previous {
                defaults.set(previous, forKey: AIConsent.storageKey)
            } else {
                defaults.removeObject(forKey: AIConsent.storageKey)
            }
        }

        defaults.removeObject(forKey: AIConsent.storageKey)
        XCTAssertEqual(AIConsent.status, .undecided)
        XCTAssertFalse(AIConsent.isGranted)

        AIConsent.set(.granted)
        XCTAssertTrue(AIConsent.isGranted)

        AIConsent.set(.declined)
        XCTAssertEqual(AIConsent.status, .declined)
        XCTAssertFalse(AIConsent.isGranted)
    }
}
