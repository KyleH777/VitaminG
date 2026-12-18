// VitaminG/Views/Onboarding/OnboardingView.swift
import SwiftUI

// MARK: - OnboardingStep

enum OnboardingStep: Hashable {
    case name
    case login
    case recovery
    case termsAndConditions  // NEW (Plan 1 — D-06)
    case username            // NEW (Plan 1 — D-06)
    case profilePicture      // NEW (Plan 1 — D-06)
    case notifications
    case nudgeTimePicker     // NEW (Phase 19 — D-13)
    case cameraPermission    // NEW (Plan 1 — D-06)
    case communityGoal
    // .motivationCategories REMOVED (D-05)
    // .createGoal REMOVED (D-16)

    /// New-user screens in order. Usernames only exist for social features.
    static var flow: [OnboardingStep] {
        [.termsAndConditions, .name, .username, .profilePicture,
         .notifications, .nudgeTimePicker, .cameraPermission, .communityGoal]
            .filter { $0 != .username || FeatureFlags.socialEnabled }
    }

    /// Position in the new-user flow for StepBarView. Zero for screens outside it.
    var progress: Int { Self.flow.firstIndex(of: self) ?? 0 }
    static var progressTotal: Int { flow.count - 1 }
}

// MARK: - OnboardingView

struct OnboardingView: View {

    @State private var path: [OnboardingStep] = []
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var onboardingVM = OnboardingViewModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack(path: $path) {
            WelcomeScreen(path: $path, onSkip: finish, viewModel: onboardingVM)
                .navigationDestination(for: OnboardingStep.self) { step in
                    switch step {
                    case .name:
                        NameScreen(path: $path, onSkip: finish, prefilledName: onboardingVM.appleFullName.map { PersonNameComponentsFormatter().string(from: $0) }.flatMap { $0.isEmpty ? nil : $0 })
                    case .login:
                        LoginScreen(path: $path, onSkip: finish)
                    case .recovery:
                        RecoveryScreen(path: $path, onSkip: finish, onRestartOnboarding: restartOnboarding)
                    case .termsAndConditions:
                        TermsAndConditionsScreen(path: $path, onSkip: finish)
                    case .username:
                        UsernameScreen(path: $path, onSkip: finish, viewModel: onboardingVM)
                    case .profilePicture:
                        ProfilePictureScreen(path: $path, onSkip: finish, viewModel: onboardingVM)
                    case .notifications:
                        NotificationOnboardingScreen(path: $path, onSkip: finish)
                    case .nudgeTimePicker:
                        NudgeTimePickerScreen(path: $path, onSkip: finish)
                    case .cameraPermission:
                        CameraPermissionScreen(path: $path, onSkip: finish)
                    case .communityGoal:
                        CommunityGoalOnboardingScreen(path: $path, onSkip: finish)
                    }
                }
        }
    }

    // MARK: - Actions

    private func finish() {
        hasCompletedOnboarding = true
        Task { await onboardingVM.completeOnboarding() }
    }

    private func restartOnboarding() {
        onboardingVM.restartOnboarding()
        path = []
    }
}
