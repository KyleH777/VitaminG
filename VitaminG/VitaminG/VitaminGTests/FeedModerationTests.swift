import XCTest
import CloudKit
@testable import VitaminG

/// Reported posts stay hidden for the reporter; own/unsaved posts have no blockable author.
@MainActor
final class FeedModerationTests: XCTestCase {

    func test_reportedPost_isFilteredOut() {
        let reportedID = "moderation-test-\(UUID().uuidString)"
        let reported = CKRecord(
            recordType: CommunityService.postRecordType,
            recordID: CKRecord.ID(recordName: reportedID)
        )
        let other = CKRecord(recordType: CommunityService.postRecordType)

        HiddenContentStore.hide(postID: reportedID)
        let visible = FeedModeration.visible([reported, other])

        XCTAssertEqual(visible.map(\.recordID), [other.recordID])
    }

    func test_hide_isIdempotent() {
        let id = "moderation-test-\(UUID().uuidString)"
        HiddenContentStore.hide(postID: id)
        HiddenContentStore.hide(postID: id)
        XCTAssertTrue(HiddenContentStore.hiddenPostIDs().contains(id))
    }

    func test_unsavedPost_hasNoBlockableAuthor() {
        let post = CKRecord(recordType: CommunityService.postRecordType)
        XCTAssertNil(FeedModeration.authorID(of: post))
    }
}
