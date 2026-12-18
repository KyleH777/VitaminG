import XCTest
import SwiftData
@testable import VitaminG

/// "Join the challenge" at the end of onboarding really joins the challenge on the card.
@MainActor
final class JoinHeroChallengeTests: XCTestCase {

    private func makeContext() throws -> ModelContext {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        TestStores.keepAlive(container)
        return container.mainContext
    }

    func test_join_createsActiveChallenge_onFreshInstall() throws {
        let context = try makeContext()
        let season = Season.current()

        let joined = try XCTUnwrap(ChallengeViewModel().joinHeroChallenge(for: season, context: context))

        XCTAssertEqual(joined.statusRaw, "active")
        XCTAssertEqual(joined.template?.title, season.featuredTemplateTitles.first)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<UserChallenge>()), 1)
    }

    func test_joiningTwice_doesNotDuplicate() throws {
        let context = try makeContext()
        let sut = ChallengeViewModel()

        let first = sut.joinHeroChallenge(context: context)
        let second = sut.joinHeroChallenge(context: context)

        XCTAssertEqual(first?.id, second?.id)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<UserChallenge>()), 1)
    }

    /// Nothing about a challenge should be left waiting for autosave.
    func test_joinCheckInAndAbandon_areSavedImmediately() throws {
        let context = try makeContext()
        context.autosaveEnabled = false
        let sut = ChallengeViewModel()

        let challenge = try XCTUnwrap(sut.joinHeroChallenge(context: context))
        XCTAssertFalse(context.hasChanges, "join")
        try sut.recordCheckIn(for: challenge, payload: .boolean(true), context: context)
        XCTAssertFalse(context.hasChanges, "check-in")
        sut.abandonChallenge(challenge, context: context)
        XCTAssertFalse(context.hasChanges, "abandon")
    }

    func test_canRejoinAfterAbandoning() throws {
        let context = try makeContext()
        let sut = ChallengeViewModel()

        let first = try XCTUnwrap(sut.joinHeroChallenge(context: context))
        sut.abandonChallenge(first, context: context)
        let second = try XCTUnwrap(sut.joinHeroChallenge(context: context))

        XCTAssertNotEqual(first.id, second.id)
        XCTAssertEqual(second.statusRaw, "active")
    }

    /// The card on the onboarding screen and the challenge that gets joined must match.
    func test_everySeasonsHeroCard_matchesItsChallenge() throws {
        for season in Season.allCases {
            let template = try XCTUnwrap(season.featuredTemplates.first)
            let title = try XCTUnwrap(template.title)
            let card = season.heroTitle.replacingOccurrences(of: "\n", with: " ")
            XCTAssertTrue(card.contains(title), "\(season): card says \(card), joins \(title)")
            XCTAssertEqual(template.durationDays, season.heroDurationDays, "\(season)")
        }
    }
}
