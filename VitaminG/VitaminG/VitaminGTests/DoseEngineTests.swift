import XCTest
@testable import VitaminG

/// Date logic behind Today's Dose, the bottle, On this day and the weekly recap.
@MainActor
final class DoseEngineTests: XCTestCase {

    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .current
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 9) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour)) ?? Date()
    }

    // MARK: - entry(on:)

    func test_entry_matchesSameCalendarDay_notNeighbours() {
        let entries = [DoseDay(date: date(2026, 11, 14, hour: 23), text: "late")]

        XCTAssertEqual(DoseEngine.entry(on: date(2026, 11, 14, hour: 1), in: entries, calendar: calendar)?.text, "late")
        XCTAssertNil(DoseEngine.entry(on: date(2026, 11, 15, hour: 0), in: entries, calendar: calendar))
    }

    // MARK: - bottle

    func test_bottle_hasOneSlotPerDay_andMarksFilledTodayAndFuture() {
        let today = date(2026, 11, 15)
        let entries = [
            DoseDay(date: date(2026, 11, 1), text: "first"),
            DoseDay(date: date(2026, 11, 15), text: "today"),
            DoseDay(date: date(2026, 10, 31), text: "last month")
        ]

        let slots = DoseEngine.bottle(forMonthContaining: today, entries: entries, today: today, calendar: calendar)

        XCTAssertEqual(slots.count, 30)
        XCTAssertEqual(slots.filter { $0.entry != nil }.count, 2)
        XCTAssertEqual(slots.filter { $0.isToday }.count, 1)
        XCTAssertTrue(slots[14].isToday)
        XCTAssertEqual(slots.filter { $0.isFuture }.count, 15)
        XCTAssertFalse(slots[0].isFuture)
    }

    func test_bottle_february_leapYearHas29Slots() {
        let slots = DoseEngine.bottle(
            forMonthContaining: date(2028, 2, 10), entries: [], today: date(2028, 2, 10), calendar: calendar
        )
        XCTAssertEqual(slots.count, 29)
    }

    // MARK: - memory

    func test_memory_prefersOldestMatch() {
        let today = date(2026, 11, 15)
        let entries = [
            DoseDay(date: date(2026, 11, 8), text: "week"),
            DoseDay(date: date(2025, 11, 15), text: "year")
        ]

        let memory = DoseEngine.memory(for: today, in: entries, calendar: calendar)

        XCTAssertEqual(memory?.entry.text, "year")
        XCTAssertEqual(memory?.label, "One year ago today")
    }

    func test_memory_nilWhenNothingOnALookbackDay() {
        let today = date(2026, 11, 15)
        let entries = [DoseDay(date: date(2026, 11, 9), text: "six days ago")]

        XCTAssertNil(DoseEngine.memory(for: today, in: entries, calendar: calendar))
    }

    // MARK: - weekRecap

    func test_weekRecap_countsOnlyLastSevenDays() {
        let today = date(2026, 11, 15)
        let entries = [
            DoseDay(date: date(2026, 11, 15), text: "sun"),
            DoseDay(date: date(2026, 11, 9), text: "mon"),
            DoseDay(date: date(2026, 11, 8), text: "too old")
        ]
        let checkIns = [date(2026, 11, 15), date(2026, 11, 15, hour: 20), date(2026, 11, 12), date(2026, 11, 7)]

        let recap = DoseEngine.weekRecap(endingOn: today, entries: entries, checkInDates: checkIns, calendar: calendar)

        XCTAssertEqual(recap.doses.map(\.text), ["mon", "sun"])
        XCTAssertEqual(recap.checkInCount, 3)
        XCTAssertEqual(recap.activeDays, 3)
    }

    func test_weekRecap_emptyWeek() {
        let recap = DoseEngine.weekRecap(endingOn: date(2026, 11, 15), entries: [], checkInDates: [], calendar: calendar)

        XCTAssertTrue(recap.doses.isEmpty)
        XCTAssertEqual(recap.checkInCount, 0)
        XCTAssertEqual(recap.activeDays, 0)
    }

    // MARK: - returning after a gap

    func test_isReturningAfterGap() {
        let today = date(2026, 11, 15)
        let old = [DoseDay(date: date(2026, 11, 10), text: "old")]
        let yesterday = [DoseDay(date: date(2026, 11, 14), text: "yesterday")]

        XCTAssertTrue(DoseEngine.isReturningAfterGap(today: today, entries: old, calendar: calendar))
        XCTAssertFalse(DoseEngine.isReturningAfterGap(today: today, entries: yesterday, calendar: calendar))
        XCTAssertFalse(DoseEngine.isReturningAfterGap(today: today, entries: [], calendar: calendar))
    }

    // MARK: - prompts

    func test_prompts_sixtyUniquePrompts() {
        XCTAssertEqual(GratitudePrompts.all.count, 60)
        XCTAssertEqual(Set(GratitudePrompts.all).count, 60)
    }

    func test_prompt_sameAllDay_changesNextDay_noRepeatWithinSixtyDays() {
        let morning = date(2026, 11, 15, hour: 6)
        let night = date(2026, 11, 15, hour: 23)
        XCTAssertEqual(
            GratitudePrompts.prompt(for: morning, calendar: calendar),
            GratitudePrompts.prompt(for: night, calendar: calendar)
        )

        var seen = Set<String>()
        for offset in 0..<60 {
            let day = calendar.date(byAdding: .day, value: offset, to: morning) ?? morning
            seen.insert(GratitudePrompts.prompt(for: day, calendar: calendar))
        }
        XCTAssertEqual(seen.count, 60)
    }

    // MARK: - focus store

    func test_focusStore_roundTripsPerDay() {
        let day = date(2031, 3, 4)
        let goalID = UUID()

        DoseFocusStore.setFocus(goalID: goalID, on: day)
        XCTAssertEqual(DoseFocusStore.focusGoalID(on: day), goalID)

        DoseFocusStore.setFocus(goalID: nil, on: day)
        XCTAssertNil(DoseFocusStore.focusGoalID(on: day))
    }
}
