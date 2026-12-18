import Foundation

// MARK: - Today's Dose: pure date logic
//
// The daily ritual is built on the existing DailyWin model (one gratitude / win entry per
// calendar day, already synced and already covered by account deletion), so it needs no
// schema change. Views map DailyWin records to DoseDay values and hand them to DoseEngine;
// everything here is plain Foundation so it can be unit-tested without SwiftData.

/// One day's entry: the line the user wrote and the day it belongs to.
struct DoseDay: Equatable, Identifiable {
    let date: Date
    let text: String
    var id: Date { date }
}

/// One capsule position in a month's bottle.
struct BottleSlot: Equatable, Identifiable {
    /// Start of the calendar day this slot stands for.
    let date: Date
    /// The dose taken that day, or nil for a day without one.
    let entry: DoseDay?
    let isToday: Bool
    let isFuture: Bool
    var id: Date { date }
}

/// A past entry worth resurfacing today.
struct DoseMemory: Equatable {
    let entry: DoseDay
    /// "One year ago today", "One week ago today", …
    let label: String
}

/// The last seven days, today included.
struct WeekRecap: Equatable {
    let start: Date
    let end: Date
    /// Doses taken in the window, oldest first.
    let doses: [DoseDay]
    /// Goal check-ins in the window.
    let checkInCount: Int
    /// Days in the window with at least one dose or check-in.
    let activeDays: Int
}

enum DoseEngine {

    /// The entry written on the same calendar day as `day`, if any.
    static func entry(on day: Date, in entries: [DoseDay], calendar: Calendar = .current) -> DoseDay? {
        entries.first { calendar.isDate($0.date, inSameDayAs: day) }
    }

    /// One slot per day of the month containing `date`, in order.
    static func bottle(
        forMonthContaining date: Date,
        entries: [DoseDay],
        today: Date = Date(),
        calendar: Calendar = .current
    ) -> [BottleSlot] {
        guard let month = calendar.dateInterval(of: .month, for: date),
              let days = calendar.range(of: .day, in: .month, for: date) else {
            return []
        }
        let todayStart = calendar.startOfDay(for: today)
        var slots: [BottleSlot] = []
        for offset in 0..<days.count {
            guard let day = calendar.date(byAdding: .day, value: offset, to: month.start) else { continue }
            let dayStart = calendar.startOfDay(for: day)
            slots.append(BottleSlot(
                date: dayStart,
                entry: entry(on: dayStart, in: entries, calendar: calendar),
                isToday: dayStart == todayStart,
                isFuture: dayStart > todayStart
            ))
        }
        return slots
    }

    /// A past entry from exactly one year, six months, one month or one week before `today`.
    /// The oldest match wins — the further back, the more it is worth seeing again.
    static func memory(for today: Date = Date(), in entries: [DoseDay], calendar: Calendar = .current) -> DoseMemory? {
        let lookbacks: [(DateComponents, String)] = [
            (DateComponents(year: -1), "One year ago today"),
            (DateComponents(month: -6), "Six months ago today"),
            (DateComponents(month: -1), "One month ago today"),
            (DateComponents(day: -7), "One week ago today")
        ]
        for (components, label) in lookbacks {
            guard let day = calendar.date(byAdding: components, to: today),
                  let found = entry(on: day, in: entries, calendar: calendar) else {
                continue
            }
            return DoseMemory(entry: found, label: label)
        }
        return nil
    }

    /// Summary of the seven days ending on `today` (today and the six days before it).
    static func weekRecap(
        endingOn today: Date = Date(),
        entries: [DoseDay],
        checkInDates: [Date],
        calendar: Calendar = .current
    ) -> WeekRecap {
        let todayStart = calendar.startOfDay(for: today)
        let start = calendar.date(byAdding: .day, value: -6, to: todayStart) ?? todayStart
        let endExclusive = calendar.date(byAdding: .day, value: 1, to: todayStart) ?? today

        let doses = entries
            .filter { $0.date >= start && $0.date < endExclusive }
            .sorted { $0.date < $1.date }
        let checkIns = checkInDates.filter { $0 >= start && $0 < endExclusive }

        var activeDayStarts = Set<Date>()
        for dose in doses { activeDayStarts.insert(calendar.startOfDay(for: dose.date)) }
        for checkIn in checkIns { activeDayStarts.insert(calendar.startOfDay(for: checkIn)) }

        return WeekRecap(
            start: start,
            end: todayStart,
            doses: doses,
            checkInCount: checkIns.count,
            activeDays: activeDayStarts.count
        )
    }

    /// True when the user has taken a dose before, but not yesterday or today — used to greet
    /// them back warmly. Never used to show a "streak lost" message.
    static func isReturningAfterGap(today: Date = Date(), entries: [DoseDay], calendar: Calendar = .current) -> Bool {
        guard !entries.isEmpty,
              entry(on: today, in: entries, calendar: calendar) == nil,
              let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else {
            return false
        }
        return entry(on: yesterday, in: entries, calendar: calendar) == nil
    }
}

// MARK: - GratitudePrompts

/// Sixty prompts, one per day, so the question is different every day and none repeats
/// within sixty days.
enum GratitudePrompts {

    static let all: [String] = [
        "What is one small thing that went right yesterday?",
        "Who made your life easier this week?",
        "What is something you use every day that you would miss if it were gone?",
        "What is a sound you are glad you can hear?",
        "Which meal recently was better than it needed to be?",
        "What is one thing your body let you do today?",
        "Who believed in you before you did?",
        "What is a place that makes you feel calm?",
        "What is something you learned recently that you are glad to know?",
        "What problem do you no longer have?",
        "Which friend can you call without a reason?",
        "What is one thing about where you live that you like?",
        "What made you laugh most recently?",
        "What is a skill you have now that you did not have a year ago?",
        "What is something someone said to you that stuck, in a good way?",
        "What is a piece of music you are glad exists?",
        "What is one ordinary thing about today that you would not want to lose?",
        "Who taught you something you still use?",
        "What is a mistake that turned out to be useful?",
        "What are you looking forward to, even slightly?",
        "What is one thing you own that works exactly the way it should?",
        "What is a kindness you received from a stranger?",
        "Which part of your morning do you like best?",
        "What is something hard that you got through?",
        "Who is easy to be around?",
        "What is a smell that takes you somewhere good?",
        "What did you finish recently that felt good to finish?",
        "What is a book, show or film that gave you something?",
        "What is one freedom you have that you rarely think about?",
        "What is something about this season you enjoy?",
        "Who would notice if you were having a bad day?",
        "What is a habit you are glad you started?",
        "What is one thing that is going better than it was a month ago?",
        "What is something beautiful you saw this week?",
        "What is a decision you are glad you made?",
        "Who do you get to take care of?",
        "What is something you were worried about that turned out fine?",
        "What is one thing about your work or studies that you like?",
        "What is a tradition you are glad to have?",
        "What is something you can do today that you could not do as a child?",
        "Who makes you feel understood?",
        "What is one comfort you are grateful for at the end of a long day?",
        "What is a memory you are glad you have?",
        "What is one thing about your health you can be thankful for today?",
        "What is something you got to try for the first time recently?",
        "Who has forgiven you for something?",
        "What is a view you like looking at?",
        "What is one thing someone did for you that they did not have to do?",
        "What is something you made, fixed or built that you are proud of?",
        "What is a question you are glad you asked?",
        "What part of today are you most looking forward to?",
        "What is one thing about yourself you have come to like?",
        "Who has been patient with you?",
        "What is something free that you enjoy?",
        "What is a chance you were given?",
        "What is one thing that made a hard day a little easier?",
        "What is something you are glad you kept going with?",
        "Who are you glad you met?",
        "What is one thing in arm's reach right now that you are glad to have?",
        "What is something about today that is enough?"
    ]

    /// The prompt for `date`. Stable for the whole calendar day; advances by one each day.
    static func prompt(for date: Date = Date(), calendar: Calendar = .current) -> String {
        let reference = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let day = calendar.startOfDay(for: date)
        let elapsed = calendar.dateComponents([.day], from: reference, to: day).day ?? 0
        let index = ((elapsed % all.count) + all.count) % all.count
        return all[index]
    }
}

// MARK: - DoseFocusStore

/// Remembers which goal the user chose as the day's focus. Local only (UserDefaults),
/// keyed by calendar day, bounded to the most recent `maxDays` days.
enum DoseFocusStore {

    private static let key = "vg_doseFocusByDay"
    private static let maxDays = 400

    static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    private static func stored() -> [String: String] {
        (UserDefaults.standard.dictionary(forKey: key) as? [String: String]) ?? [:]
    }

    static func focusGoalID(on date: Date = Date()) -> UUID? {
        guard let raw = stored()[dayKey(for: date)] else { return nil }
        return UUID(uuidString: raw)
    }

    static func setFocus(goalID: UUID?, on date: Date = Date()) {
        var map = stored()
        map[dayKey(for: date)] = goalID?.uuidString
        if map.count > maxDays {
            // Keys sort chronologically (yyyy-MM-dd), so the oldest come first.
            for staleKey in map.keys.sorted().prefix(map.count - maxDays) {
                map[staleKey] = nil
            }
        }
        UserDefaults.standard.set(map, forKey: key)
    }
}
