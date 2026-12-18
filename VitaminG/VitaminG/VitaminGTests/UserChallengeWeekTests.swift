import XCTest
import SwiftData
@testable import VitaminG

@MainActor
final class UserChallengeWeekTests: XCTestCase {

    func test_weekShowsOnlyRealCheckIns_mondayFirst() throws {
        let container = try ModelContainerFactory.makeContainer(inMemory: true)
        TestStores.keepAlive(container)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        func day(_ d: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 12, day: d, hour: 12))!
        }
        let challenge = UserChallenge()
        container.mainContext.insert(challenge)
        // Sunday 13th is last week; Monday 14th and Friday 18th are this week.
        for d in [13, 14, 18] {
            let checkIn = CheckIn()
            checkIn.date = day(d)
            container.mainContext.insert(checkIn)
            checkIn.userChallenge = challenge
        }

        XCTAssertEqual(
            challenge.checkedInDaysThisWeek(now: day(18), calendar: calendar),
            [true, false, false, false, true, false, false]
        )
        XCTAssertTrue(challenge.isCheckedIn(on: day(18), calendar: calendar))
        XCTAssertFalse(challenge.isCheckedIn(on: day(17), calendar: calendar))
    }
}
