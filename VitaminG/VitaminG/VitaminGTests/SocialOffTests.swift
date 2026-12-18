import XCTest
import SwiftData
@testable import VitaminG

/// Quick task 261218-sol — with social features off, nothing social is shown or published.
@MainActor
final class SocialOffTests: XCTestCase {

    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUpWithError() throws {
        container = try ModelContainerFactory.makeContainer(inMemory: true)
        TestStores.keepAlive(container)
        context = container.mainContext
        FeatureFlags.socialEnabledOverride = nil
    }

    override func tearDown() async throws {
        FeatureFlags.socialEnabledOverride = nil
        AccountDeletionService.deletePublicRecordsOverride = nil
        UserDefaults.standard.removeObject(forKey: "vg_onboardingUsername")
    }

    // MARK: - Entry points

    func test_socialIsOffByDefault() {
        XCTAssertFalse(FeatureFlags.socialEnabled)
    }

    func test_communityTabIsHidden() {
        XCTAssertEqual(AppTab.visibleTabs, [.home, .goals, .explore, .profile])
        FeatureFlags.socialEnabledOverride = true
        XCTAssertEqual(AppTab.visibleTabs, AppTab.allCases)
    }

    func test_onboardingSkipsUsername() {
        XCTAssertFalse(OnboardingStep.flow.contains(.username))
        XCTAssertEqual(OnboardingStep.profilePicture.progress, OnboardingStep.name.progress + 1)
        XCTAssertEqual(OnboardingStep.communityGoal.progress, OnboardingStep.progressTotal)
    }

    func test_buddyModuleIsHidden() {
        let template = ChallengeTemplate()
        template.enabledModulesJSON = ChallengeTemplate.encodeModules([.nutritionLog, .buddyAccountability])
        XCTAssertEqual(template.visibleModules, [.nutritionLog])
    }

    // MARK: - Goals stay private

    func test_newGoalIsPrivate_evenWhenInputAsksForPublic() throws {
        let input = GoalInput(title: "Run a 5k", tier: .shortTerm, category: .body, frequency: .daily,
                              reminderTime: nil, isPrivate: false, startDate: nil)
        let goal = try GoalViewModel().addGoal(input: input, context: context)
        XCTAssertFalse(goal.isPublic)
    }

    func test_wizardStartsPrivate() {
        XCTAssertTrue(GoalCreationWizardViewModel().buildGoalInput().isPrivate)
    }

    // MARK: - Services refuse the public database
    // Without the gate these would reach CloudKit instead of throwing FeatureUnavailableError.

    func test_publicWritesAreRefused() async {
        await assertRefused { _ = try await ProfileSharingService.publishProfile(
            displayName: "A", avatarColorHex: nil, username: "a", existingRecordID: nil) }
        await assertRefused { _ = try await UsernameLookupService.writeUsername("a", appleUserID: "id") }
        await assertRefused { try await CommunityService.createAchievementPost(
            milestoneLabel: "7-Day Streak", goalTitle: "Run", authorDisplayName: "A", authorColorHex: "") }
        await assertRefused { _ = try await CommunityService.postCheckInPhoto(
            Data(), challengeCategory: "fitness") }
    }

    func test_publicReadsAreRefused() async {
        await assertRefused { _ = try await CommunityService.fetchGlobalPosts() }
        await assertRefused { _ = try await ProfileSharingService.fetchProfile(recordID: "x") }
        let trending = await ExploreService.fetchTrendingGoals()
        XCTAssertTrue(trending.isEmpty)
    }

    private func assertRefused(
        line: UInt = #line, _ call: () async throws -> Void
    ) async {
        do {
            try await call()
            XCTFail("Expected the call to be refused", line: line)
        } catch {
            XCTAssertTrue(error is FeatureUnavailableError, "Got \(error)", line: line)
        }
    }

    // MARK: - Removing data published by earlier builds

    private func makePublishedAccount() -> (ProfileViewModel, Goal) {
        let goal = Goal(title: "Shared goal", tier: .immediate)
        goal.isPublic = true
        goal.cloudKitPublicGoalRecordID = "goal-record"
        context.insert(goal)
        let profile = UserProfile()
        profile.isPublic = true
        profile.cloudKitPublicRecordID = "profile-record"
        context.insert(profile)
        try? context.save()
        let vm = ProfileViewModel()
        vm.loadOrCreateProfile(context: context)
        vm.refreshPublicDataStatus(context: context)
        return (vm, goal)
    }

    func test_removePublicData_notOfferedToNewUsers() {
        let vm = ProfileViewModel()
        vm.loadOrCreateProfile(context: context)
        vm.refreshPublicDataStatus(context: context)
        XCTAssertFalse(vm.hasPublicData)
    }

    func test_removePublicData_deletesRecordsAndMarksPrivate() async {
        var deleted: [String] = []
        AccountDeletionService.deletePublicRecordsOverride = { deleted = $0 }
        let (vm, goal) = makePublishedAccount()
        XCTAssertTrue(vm.hasPublicData)

        await vm.removePublicData(context: context)

        XCTAssertTrue(Set(deleted).isSuperset(of: ["goal-record", "profile-record"]))
        XCTAssertFalse(goal.isPublic)
        XCTAssertNil(goal.cloudKitPublicGoalRecordID)
        XCTAssertEqual(vm.profile?.isPublic, false)
        XCTAssertFalse(vm.hasPublicData)
        XCTAssertEqual(goal.title, "Shared goal")
    }

    func test_removePublicData_failureKeepsEverythingForRetry() async {
        AccountDeletionService.deletePublicRecordsOverride = { _ in throw URLError(.notConnectedToInternet) }
        let (vm, goal) = makePublishedAccount()

        await vm.removePublicData(context: context)

        XCTAssertTrue(vm.showingPublicDataError)
        XCTAssertTrue(vm.hasPublicData)
        XCTAssertEqual(goal.cloudKitPublicGoalRecordID, "goal-record")
    }
}
