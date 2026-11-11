import XCTest
import SwiftData
@testable import VitaminG

// Quick task 261111-b5b — Season resolution and per-template featured seeding.
// Tests verify:
//  1. Season.current boundaries (Nov 1 / Jan 1 / Jan 2 / May 1 and neighbours)
//  2. Every season's featured titles resolve to catalog templates
//  3. seedFeaturedTemplates inserts missing in-season templates, de-features
//     out-of-season ones, never deletes, and leaves active UserChallenges working

@MainActor
final class SeasonalContentTests: XCTestCase {

    var container: ModelContainer!
    var context: ModelContext!
    var sut: ChallengeViewModel!

    /// Fixed Gregorian/UTC calendar so boundary dates don't depend on the simulator locale.
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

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

    // MARK: - Helpers

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private func season(_ year: Int, _ month: Int, _ day: Int) -> Season {
        Season.current(for: date(year, month, day), calendar: calendar)
    }

    private func featuredTypeTemplates() throws -> [ChallengeTemplate] {
        try context.fetch(FetchDescriptor<ChallengeTemplate>(
            predicate: #Predicate<ChallengeTemplate> { $0.challengeType == "featured" }
        ))
    }

    private func template(titled title: String) throws -> [ChallengeTemplate] {
        try featuredTypeTemplates().filter { $0.title == title }
    }

    // MARK: - Season.current boundaries

    func testOct31IsEvergreen() { XCTAssertEqual(season(2026, 10, 31), .evergreen) }
    func testNov1IsHoliday()    { XCTAssertEqual(season(2026, 11, 1), .holiday) }
    func testDec31IsHoliday()   { XCTAssertEqual(season(2026, 12, 31), .holiday) }
    func testJan1IsHoliday()    { XCTAssertEqual(season(2027, 1, 1), .holiday) }
    func testJan2IsNewYear()    { XCTAssertEqual(season(2027, 1, 2), .newYear) }
    func testFeb29IsNewYear()   { XCTAssertEqual(season(2028, 2, 29), .newYear) }
    func testMar1IsEvergreen()  { XCTAssertEqual(season(2027, 3, 1), .evergreen) }
    func testApr30IsEvergreen() { XCTAssertEqual(season(2027, 4, 30), .evergreen) }
    func testMay1IsSummer()     { XCTAssertEqual(season(2027, 5, 1), .summer) }
    func testAug31IsSummer()    { XCTAssertEqual(season(2027, 8, 31), .summer) }
    func testSep1IsEvergreen()  { XCTAssertEqual(season(2027, 9, 1), .evergreen) }

    // MARK: - Catalog

    func testEverySeasonTitleResolvesToTemplate() {
        for s in Season.allCases {
            XCTAssertEqual(
                s.featuredTemplates.compactMap(\.title), s.featuredTemplateTitles,
                "\(s) has a featured title with no catalog template"
            )
        }
    }

    func testHolidayCatalog() {
        let templates = Season.holiday.featuredTemplates
        XCTAssertEqual(templates.compactMap(\.title),
                       ["Holiday Strong", "30 Days of Gratitude", "Clear-Headed Holidays", "Save $5,000"])
        for t in templates where t.title != "Save $5,000" {
            XCTAssertEqual(t.durationDays, 30)
            XCTAssertEqual(t.goalType, "streak")
            XCTAssertEqual(t.milestones.map(\.dayThreshold), [7, 14, 21, 30], "\(t.title ?? "")")
        }
    }

    func testSummerCatalogUnchanged() {
        XCTAssertEqual(Season.summer.featuredTemplates.compactMap(\.title),
                       ["90-Day Summer Body", "Save $5,000", "Dry Summer"])
    }

    func testGratitudeUsesExistingCategory() {
        XCTAssertEqual(ChallengeTemplate.gratitude30Template.category, "mindfulness")
    }

    // MARK: - Seeding: fresh install

    func testFreshInstallSeedsHolidayTemplates() throws {
        sut.seedFeaturedTemplates(context: context, date: date(2026, 11, 11), calendar: calendar)

        let all = try featuredTypeTemplates()
        XCTAssertEqual(Set(all.compactMap(\.title)), Set(Season.holiday.featuredTemplateTitles))
        XCTAssertEqual(all.count, 4)
        XCTAssertTrue(all.allSatisfy(\.isFeatured))
    }

    func testSeedingTwiceIsIdempotent() throws {
        let nov = date(2026, 11, 11)
        sut.seedFeaturedTemplates(context: context, date: nov, calendar: calendar)
        sut.seedFeaturedTemplates(context: context, date: nov, calendar: calendar)
        XCTAssertEqual(try featuredTypeTemplates().count, 4)
    }

    // MARK: - Seeding: existing summer user

    func testExistingSummerUserGetsHolidayTemplates() throws {
        sut.seedFeaturedTemplates(context: context, date: date(2026, 7, 1), calendar: calendar)
        XCTAssertEqual(try featuredTypeTemplates().count, 3)

        sut.seedFeaturedTemplates(context: context, date: date(2026, 11, 11), calendar: calendar)

        // Holiday templates inserted and featured.
        for title in ["Holiday Strong", "30 Days of Gratitude", "Clear-Headed Holidays"] {
            let matches = try template(titled: title)
            XCTAssertEqual(matches.count, 1, title)
            XCTAssertTrue(matches[0].isFeatured, title)
        }
        // Summer-only templates kept but de-featured.
        for title in ["90-Day Summer Body", "Dry Summer"] {
            let matches = try template(titled: title)
            XCTAssertEqual(matches.count, 1, title)
            XCTAssertFalse(matches[0].isFeatured, title)
        }
        // Shared template stays featured and is not duplicated.
        let save = try template(titled: "Save $5,000")
        XCTAssertEqual(save.count, 1)
        XCTAssertTrue(save[0].isFeatured)
        XCTAssertEqual(try featuredTypeTemplates().count, 6)
    }

    func testReturningToSummerRefeaturesSummerTemplates() throws {
        sut.seedFeaturedTemplates(context: context, date: date(2026, 7, 1), calendar: calendar)
        sut.seedFeaturedTemplates(context: context, date: date(2026, 11, 11), calendar: calendar)
        sut.seedFeaturedTemplates(context: context, date: date(2027, 6, 1), calendar: calendar)

        XCTAssertTrue(try template(titled: "90-Day Summer Body")[0].isFeatured)
        XCTAssertFalse(try template(titled: "Holiday Strong")[0].isFeatured)
        XCTAssertEqual(try featuredTypeTemplates().count, 6)
    }

    // MARK: - Seeding: active summer UserChallenge

    func testActiveSummerChallengeSurvivesHolidaySeeding() throws {
        sut.seedFeaturedTemplates(context: context, date: date(2026, 7, 1), calendar: calendar)
        let summerBody = try XCTUnwrap(try template(titled: "90-Day Summer Body").first)
        let challenge = sut.joinChallenge(template: summerBody, context: context)
        try context.save()

        sut.seedFeaturedTemplates(context: context, date: date(2026, 11, 11), calendar: calendar)
        try context.save()

        XCTAssertEqual(challenge.template?.title, "90-Day Summer Body")
        XCTAssertEqual(challenge.statusRaw, "active")
        XCTAssertEqual(try template(titled: "90-Day Summer Body").count, 1)
        XCTAssertNoThrow(try sut.recordCheckIn(
            for: challenge,
            payload: .multiStep(note: "Morning run", numericValue: nil),
            context: context
        ))
        XCTAssertEqual(challenge.totalCheckIns, 1)
    }

    // MARK: - Seeding: non-featured templates untouched

    func testCustomTemplateWithFeaturedTitleIsUntouched() throws {
        let custom = ChallengeTemplate()
        custom.title = "Dry Summer"
        custom.challengeType = "custom"
        custom.isFeatured = false
        context.insert(custom)

        sut.seedFeaturedTemplates(context: context, date: date(2026, 7, 1), calendar: calendar)

        XCTAssertEqual(custom.challengeType, "custom")
        XCTAssertFalse(custom.isFeatured)
        // The featured Dry Summer is still seeded alongside the custom one.
        XCTAssertEqual(try template(titled: "Dry Summer").count, 1)
    }
}
