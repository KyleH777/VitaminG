import XCTest
import SwiftData
@testable import VitaminG

// Quick task 261111-u90 — check-in fetch performance and recoverable launch.
// Tests verify:
//  1. ChallengeViewModel.todayCheckIn (date-range predicate + in-memory challenge match)
//     returns the same results as the previous fetch-everything implementation
//  2. PersistenceBootstrap: failure → .failed, retry success → .ready, onReady runs once,
//     retry after success is a no-op

@MainActor
final class PerformanceResilienceTests: XCTestCase {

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

    // MARK: - Helpers

    private func makeChallenge() -> UserChallenge {
        let challenge = UserChallenge()
        challenge.statusRaw = "active"
        context.insert(challenge)
        return challenge
    }

    @discardableResult
    private func addCheckIn(to challenge: UserChallenge, date: Date?) -> CheckIn {
        let checkIn = CheckIn()
        checkIn.date = date
        checkIn.userChallenge = challenge
        context.insert(checkIn)
        return checkIn
    }

    private var yesterday: Date {
        Calendar.current.date(byAdding: .day, value: -1, to: Date())!
    }

    // MARK: - todayCheckIn

    func testTodayCheckIn_noneToday_returnsNil() throws {
        let challenge = makeChallenge()
        addCheckIn(to: challenge, date: yesterday)
        addCheckIn(to: challenge, date: nil)
        try context.save()

        XCTAssertNil(sut.todayCheckIn(for: challenge, context: context))
    }

    func testTodayCheckIn_returnsOwnCheckInNotOtherChallenges() throws {
        let mine = makeChallenge()
        let other = makeChallenge()
        // Another challenge's check-in today must not be mistaken for this one's.
        addCheckIn(to: other, date: Date())
        addCheckIn(to: mine, date: yesterday)
        let todays = addCheckIn(to: mine, date: Date())
        try context.save()

        XCTAssertEqual(sut.todayCheckIn(for: mine, context: context)?.id, todays.id)
        XCTAssertNotNil(sut.todayCheckIn(for: other, context: context))
    }

    func testTodayCheckIn_startOfDayIsIncluded_tomorrowExcluded() throws {
        let challenge = makeChallenge()
        let startOfToday = Calendar.current.startOfDay(for: Date())
        let startOfTomorrow = Calendar.current.date(byAdding: .day, value: 1, to: startOfToday)!
        addCheckIn(to: challenge, date: startOfTomorrow)
        try context.save()
        XCTAssertNil(sut.todayCheckIn(for: challenge, context: context), "Upper bound is exclusive")

        let first = addCheckIn(to: challenge, date: startOfToday)
        try context.save()
        XCTAssertEqual(sut.todayCheckIn(for: challenge, context: context)?.id, first.id, "Lower bound is inclusive")
    }

    func testRecordCheckIn_secondSameDay_stillThrows() throws {
        let challenge = makeChallenge()
        try sut.recordCheckIn(for: challenge, payload: .boolean(true), context: context)
        XCTAssertThrowsError(try sut.recordCheckIn(for: challenge, payload: .boolean(true), context: context)) {
            XCTAssertEqual($0 as? CheckInError, .alreadyCheckedInToday)
        }
    }

    // MARK: - PersistenceBootstrap

    private struct StoreUnavailable: Error {}

    func testBootstrap_failure_isRecoverableAndRunsOnReadyOnce() throws {
        var attempts = 0
        var readyCount = 0
        let inMemory = container!
        let bootstrap = PersistenceBootstrap(
            makeContainer: {
                attempts += 1
                if attempts == 1 { throw StoreUnavailable() }
                return inMemory
            },
            onReady: { _ in readyCount += 1 }
        )

        XCTAssertNil(bootstrap.container, "First load failed — no container, no crash")
        guard case .failed = bootstrap.state else { return XCTFail("Expected .failed") }
        XCTAssertEqual(readyCount, 0)

        bootstrap.retry()
        XCTAssertTrue(bootstrap.container === inMemory)
        XCTAssertEqual(readyCount, 1)

        bootstrap.retry()  // already loaded: no-op, no second store open, no second onReady
        XCTAssertEqual(attempts, 2)
        XCTAssertEqual(readyCount, 1)
    }

    func testBootstrap_repeatedFailures_stayFailed() {
        var attempts = 0
        let bootstrap = PersistenceBootstrap(makeContainer: {
            attempts += 1
            throw StoreUnavailable()
        })
        bootstrap.retry()
        bootstrap.retry()
        XCTAssertEqual(attempts, 3)
        XCTAssertNil(bootstrap.container)
    }

    func testBootstrap_success_runsOnReadyImmediately() {
        var received: ModelContainer?
        let inMemory = container!
        let bootstrap = PersistenceBootstrap(makeContainer: { inMemory }, onReady: { received = $0 })
        XCTAssertTrue(bootstrap.container === inMemory)
        XCTAssertTrue(received === inMemory)
    }
}
