import Foundation

extension UserChallenge {

    /// Which days of the current week have a check-in, Monday first (7 values).
    func checkedInDaysThisWeek(now: Date = .now, calendar: Calendar = .current) -> [Bool] {
        var calendar = calendar
        calendar.firstWeekday = 2
        guard let weekStart = calendar.dateInterval(of: .weekOfYear, for: now)?.start else {
            return Array(repeating: false, count: 7)
        }
        let dates = (checkIns ?? []).compactMap(\.date)
        return (0..<7).map { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: weekStart) else { return false }
            return dates.contains { calendar.isDate($0, inSameDayAs: day) }
        }
    }

    func isCheckedIn(on day: Date = .now, calendar: Calendar = .current) -> Bool {
        (checkIns ?? []).contains { checkIn in
            checkIn.date.map { calendar.isDate($0, inSameDayAs: day) } ?? false
        }
    }
}
