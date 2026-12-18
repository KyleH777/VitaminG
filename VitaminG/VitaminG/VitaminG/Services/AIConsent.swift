import Foundation

// MARK: - AIConsent

/// The user's choice about sending goal titles to the AI service (App Review 5.1.2(i)).
///
/// Nothing is sent to the Worker / Anthropic unless the status is `.granted`. The choice is
/// made in AIConsentSheet (reached from the Home dose card and the Explore suggestions card)
/// or with the "Personalize with AI" toggle in Settings, and can be changed at any time.
///
/// Stored as a String raw value so views can observe it with @AppStorage(AIConsent.storageKey).
/// Raw values are persisted in UserDefaults and must not change after shipping.
enum AIConsent {

    static let storageKey = "vg_aiConsent"

    enum Status: String {
        case undecided
        case granted
        case declined
    }

    /// Plain-language description of exactly what leaves the device. Shown wherever the user
    /// is asked for permission; keep it in sync with AIViewModel's payload and docs/privacy.html.
    static let disclosure = "If you turn this on, the titles of your top goals, their tier, and your current streak length are sent through our server to Claude, an AI model made by Anthropic, to write your daily dose and suggest new goals. Your name and photos are never sent."

    static var status: Status {
        Status(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") ?? .undecided
    }

    static var isGranted: Bool { status == .granted }

    static func set(_ status: Status) {
        UserDefaults.standard.set(status.rawValue, forKey: storageKey)
    }
}
