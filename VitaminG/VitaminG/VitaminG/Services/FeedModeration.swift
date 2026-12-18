import Foundation
import CloudKit

// MARK: - HiddenContentStore

/// Remembers community posts this user has reported so they stay hidden for the reporter,
/// even before the server-side report threshold is reached and across app launches.
/// Local only (UserDefaults); bounded so the list cannot grow without limit.
enum HiddenContentStore {

    private static let key = "vg_hiddenPostIDs"
    private static let maxEntries = 500

    private static func storedIDs() -> [String] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let ids = try? JSONDecoder().decode([String].self, from: data) else {
            return []
        }
        return ids
    }

    static func hiddenPostIDs() -> Set<String> {
        Set(storedIDs())
    }

    static func hide(postID: String) {
        var ids = storedIDs()
        guard !ids.contains(postID) else { return }
        ids.append(postID)
        if ids.count > maxEntries {
            ids.removeFirst(ids.count - maxEntries)
        }
        if let data = try? JSONEncoder().encode(ids) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

// MARK: - FeedModeration

/// Applies the user's own moderation choices to a fetched feed: posts they reported, and
/// posts written by authors they blocked.
///
/// Authors are identified by CloudKit's system `creatorUserRecordID`, which every public
/// record carries — no schema change needed. Blocked author IDs live in BlockListService
/// alongside profile blocks.
enum FeedModeration {

    /// The CloudKit creator ID for a post, or nil for the user's own / unsaved records.
    static func authorID(of post: CKRecord) -> String? {
        guard let name = post.creatorUserRecordID?.recordName,
              name != CKCurrentUserDefaultName else {
            return nil
        }
        return name
    }

    static func visible(_ posts: [CKRecord]) -> [CKRecord] {
        let hidden = HiddenContentStore.hiddenPostIDs()
        let blocked = BlockListService.blockedUserIDs()
        guard !hidden.isEmpty || !blocked.isEmpty else { return posts }
        return posts.filter { post in
            if hidden.contains(post.recordID.recordName) { return false }
            if let author = authorID(of: post), blocked.contains(author) { return false }
            return true
        }
    }
}
