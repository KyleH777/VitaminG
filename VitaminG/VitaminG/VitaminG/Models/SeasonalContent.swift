import Foundation

// MARK: - Season

/// Date-driven seasonal content (featured challenges, onboarding hero, sample copy).
///
/// Pure value type — Foundation only, no SwiftData — so it compiles into both the
/// iOS app and the VitaminGWatch target. The `[ChallengeTemplate]` accessor lives in
/// ChallengeTemplate+Featured.swift (iOS target only).
///
/// Windows (inclusive):
/// - holiday:   Nov 1 – Jan 1
/// - newYear:   Jan 2 – end of February
/// - summer:    May 1 – Aug 31
/// - evergreen: everything else (Mar, Apr, Sep, Oct)
enum Season: String, CaseIterable {
    case holiday
    case newYear
    case summer
    case evergreen

    // MARK: - Resolution

    /// Returns the season active on `date` in `calendar`'s time zone.
    static func current(for date: Date = .now, calendar: Calendar = .current) -> Season {
        let parts = calendar.dateComponents([.month, .day], from: date)
        guard let month = parts.month, let day = parts.day else { return .evergreen }
        switch month {
        case 11, 12:
            return .holiday
        case 1:
            return day == 1 ? .holiday : .newYear
        case 2:
            return .newYear
        case 5...8:
            return .summer
        default:
            return .evergreen
        }
    }

    // MARK: - Featured Templates

    /// Titles of the featured ChallengeTemplates promoted this season.
    /// Resolved to template instances by `Season.featuredTemplates` (ChallengeTemplate+Featured.swift).
    var featuredTemplateTitles: [String] {
        switch self {
        case .holiday:
            return [Self.holidayStrongTitle, Self.gratitudeTitle, Self.clearHeadedTitle, Self.save5000Title]
        case .newYear:
            return [Self.gratitudeTitle, Self.save5000Title, Self.holidayStrongTitle]
        case .summer:
            return [Self.summerBodyTitle, Self.save5000Title, Self.drySummerTitle]
        case .evergreen:
            return [Self.gratitudeTitle, Self.save5000Title]
        }
    }

    // MARK: - Onboarding Hero (CommunityGoalOnboardingScreen)

    var heroEmoji: String {
        switch self {
        case .holiday:   return "❄️"
        case .newYear:   return "✨"
        case .summer:    return "☀️"
        case .evergreen: return "🌱"
        }
    }

    var heroTitle: String {
        switch self {
        case .holiday:            return "Holiday Strong\nChallenge"
        case .newYear, .evergreen: return "30 Days of\nGratitude"
        case .summer:             return "90-Day Summer\nBody Challenge"
        }
    }

    var heroSubtitle: String {
        switch self {
        case .holiday:            return "Daily movement · Gratitude check-ins · Accountability"
        case .newYear, .evergreen: return "One grateful moment a day · Gentle reminders · Your own pace"
        case .summer:             return "Daily workouts · Nutrition plans · Accountability check-ins"
        }
    }

    var heroDurationDays: Int {
        self == .summer ? 90 : 30
    }

    /// VoiceOver label for the hero card (title without the layout line break).
    var heroAccessibilityLabel: String {
        let title = heroTitle.replacingOccurrences(of: "\n", with: " ")
        return "\(title). \(heroDurationDays) days."
    }

    // MARK: - Sample Copy

    /// Example body line for the notification preview on NotificationOnboardingScreen.
    var notificationPreview: String {
        switch self {
        case .holiday:            return "Day 12 of Holiday Strong. You're 40% there."
        case .newYear, .evergreen: return "Day 12 of 30 Days of Gratitude. You're 40% there."
        case .summer:             return "Day 12 of your Summer Body Challenge. You're 72% there."
        }
    }

    /// Short group-challenge title for the watch CommunityGlanceView.
    var glanceTitle: String {
        switch self {
        case .holiday:            return "Holiday strong"
        case .newYear, .evergreen: return "Gratitude"
        case .summer:             return "Summer body"
        }
    }

    // MARK: - Template Titles

    static let summerBodyTitle    = "90-Day Summer Body"
    static let save5000Title      = "Save $5,000"
    static let drySummerTitle     = "Dry Summer"
    static let holidayStrongTitle = "Holiday Strong"
    static let gratitudeTitle     = "30 Days of Gratitude"
    static let clearHeadedTitle   = "Clear-Headed Holidays"
}
