import Foundation

// MARK: - FeatureFlags

/// App-wide switches for features that are built but not currently offered.
enum FeatureFlags {

    /// Community tab, public profiles and goals, usernames, applause, follows and people search.
    ///
    /// Off while the core app is proven as a private, solo experience (2026-12-18). When off, no
    /// entry point is shown, every goal is saved private, and the services refuse to read or write
    /// the public CloudKit database. Deleting public records always stays available.
    ///
    /// Before turning this back on: goals created in builds before 2026-12-18 were public by
    /// default, so `isPublic == true` on an old goal does not mean its owner chose to share it.
    /// `PublicGoalService.backfillPublicGoals` would publish those goals. Ask again first.
    static var socialEnabled: Bool { socialEnabledOverride ?? false }

    /// Test seam. nil in production.
    static var socialEnabledOverride: Bool?

    /// Gate for throwing public-database calls.
    static func requireSocial() throws {
        guard socialEnabled else { throw FeatureUnavailableError.social }
    }
}

enum FeatureUnavailableError: LocalizedError {
    case social

    var errorDescription: String? { "Community features aren't available right now." }
}
