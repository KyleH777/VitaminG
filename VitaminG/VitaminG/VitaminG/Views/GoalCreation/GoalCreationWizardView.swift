import SwiftUI
import SwiftData

/// What the goal wizard should open with. Presented through `.sheet(item:)` so the choice travels
/// with the presentation; separate @State values read only inside an `isPresented` sheet can be
/// stale the first time it opens, which dropped the pre-made goal the user had picked.
struct GoalWizardRequest: Identifiable {
    let id = UUID()
    var startStep: Int = 0
    var premadeGoal: (title: String, category: GoalCategory)? = nil
}

struct GoalCreationWizardView: View {
    let isOnboarding: Bool
    let editingGoal: Goal?
    let onComplete: (() -> Void)?

    @State private var wizardVM: GoalCreationWizardViewModel
    @State private var goalVM = GoalViewModel()
    @State private var validationError: GoalValidationError?
    @State private var showingValidationAlert = false
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    init(isOnboarding: Bool = false,
         editingGoal: Goal? = nil,
         startAtStep: Int = 0,
         premadeGoal: (title: String, category: GoalCategory)? = nil,
         onComplete: (() -> Void)? = nil) {
        self.isOnboarding = isOnboarding
        self.editingGoal = editingGoal
        self.onComplete = onComplete

        // Set up once, before the first frame. Doing this in onAppear could run again after
        // Step 3 had filled in its default duration, wiping it and disabling the save button.
        let wizardVM = GoalCreationWizardViewModel()
        if let goal = editingGoal {
            wizardVM.configure(from: goal)
        } else if let premadeGoal {
            wizardVM.configure(fromPremade: premadeGoal.title, category: premadeGoal.category)
        } else {
            wizardVM.currentStep = startAtStep
        }
        _wizardVM = State(initialValue: wizardVM)
    }

    var body: some View {
        wizardContent
            .alert("Validation Error", isPresented: $showingValidationAlert, presenting: validationError) { _ in
                Button("OK", role: .cancel) {}
            } message: { error in
                Text(error.localizedDescription)
            }
    }

    // Wraps in NavigationStack only when used as a standalone sheet (not inside OnboardingView's stack).
    // In onboarding mode we're already inside OnboardingView's NavigationStack, so a second
    // NavigationStack would produce nested stacks — causing swipe-back to pop the outer stack
    // (returning to WelcomeScreen) instead of navigating within the wizard.
    @ViewBuilder
    private var wizardContent: some View {
        if isOnboarding {
            stepView
                .navigationBarBackButtonHidden(true)
        } else {
            NavigationStack {
                stepView
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { wizardVM.reset(); dismiss() }
                        }
                    }
            }
        }
    }

    @ViewBuilder
    private var stepView: some View {
        switch wizardVM.currentStep {
        case 0:
            Step1CategoryScreen(wizardVM: wizardVM, isOnboarding: isOnboarding)
        case 1:
            Step2NameScreen(wizardVM: wizardVM)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button { wizardVM.currentStep = 0 } label: {
                            Image(systemName: "chevron.left")
                        }
                    }
                }
        default:
            Step3DetailsScreen(wizardVM: wizardVM, onSave: saveGoal)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button { wizardVM.currentStep = 1 } label: {
                            Image(systemName: "chevron.left")
                        }
                    }
                }
        }
    }

    private func saveGoal() {
        let input = wizardVM.buildGoalInput()
        do {
            if let goal = editingGoal {
                try goalVM.updateGoal(goal, input: input, context: modelContext)
            } else {
                try goalVM.addGoal(input: input, context: modelContext)
            }
            wizardVM.reset()
            if isOnboarding { onComplete?() } else { dismiss() }
        } catch let error as GoalValidationError {
            validationError = error
            showingValidationAlert = true
        } catch {
            showingValidationAlert = true
        }
    }
}
