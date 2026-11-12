import XCTest
import SwiftData
@testable import VitaminG

// Quick task 261111-hn4 — no fabricated community statistics.
// Tests verify:
//  1. Every featured template ships with communitySize == 0
//  2. Seeding zeroes communitySize on templates seeded by older builds
//  3. Static trending fallback items carry no participant/progress stats

@MainActor
final class CommunityStatsHonestyTests: XCTestCase {

    var container: ModelContainer!
    var context: ModelContext!
    var sut: ChallengeViewModel!

    override func setUpWithError() throws {
        container = try ModelContainerFactory.makeContainer(inMemory: true)
        context = container.mainContext
        sut = ChallengeViewModel()
    }

    override func tearDown() async throws {
        await Task.yield()
        sut = nil
        context = nil
        container = nil
    }

    // MARK: - Featured templates

    func testAllFeaturedTemplatesHaveZeroCommunitySize() {
        for template in ChallengeTemplate.allFeaturedTemplates {
            XCTAssertEqual(template.communitySize, 0, template.title ?? "")
        }
    }

    func testSeedingZeroesLegacyCommunitySize() throws {
        // Simulate a template seeded by an older build with a made-up count.
        let legacy = ChallengeTemplate.summerBodyTemplate
        legacy.communitySize = 1240
        context.insert(legacy)
        let promoted = ChallengeTemplate()
        promoted.title = "Community idea"
        promoted.communitySize = 12
        context.insert(promoted)

        sut.seedFeaturedTemplates(context: context)

        XCTAssertEqual(legacy.communitySize, 0)
        // Non-featured templates are outside the seeding scope and untouched.
        XCTAssertEqual(promoted.communitySize, 12)
    }

    // MARK: - Trending fallback

    func testStaticTrendingFallbackHasNoCommunityStats() {
        XCTAssertFalse(ExploreContent.staticTrendingGoals.isEmpty)
        for item in ExploreContent.staticTrendingGoals {
            XCTAssertFalse(item.hasCommunityStats, item.id)
            XCTAssertEqual(item.participantCount, 0, item.id)
            XCTAssertEqual(item.communityProgress, 0, item.id)
        }
    }

    func testLiveTrendingItemHasCommunityStats() {
        let live = TrendingGoalItem(id: "ck_1", title: "Run", category: .body,
                                    participantCount: 4, completedCount: 1)
        XCTAssertTrue(live.hasCommunityStats)
        XCTAssertEqual(live.communityProgress, 0.25, accuracy: 0.0001)
    }
}
