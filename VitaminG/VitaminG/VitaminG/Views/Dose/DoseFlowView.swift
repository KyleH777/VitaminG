import SwiftUI
import SwiftData
import UIKit

// MARK: - DoseFlowView

/// The Today's Dose ritual, presented as a sheet from Home. Three short steps:
/// one line of gratitude, the day's focus goal, then the dose is revealed.
/// State and saving live in DoseViewModel.
struct DoseFlowView: View {

    /// The message revealed at the end: the AI dose if the user opted in, else the quote bank.
    let doseText: String
    /// Goals the user can choose as today's focus (active goals only).
    let activeGoals: [Goal]

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var viewModel = DoseViewModel()
    @State private var capsuleOpened = false
    @FocusState private var fieldFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    switch viewModel.step {
                    case .gratitude:
                        gratitudeStep
                    case .focus:
                        focusStep
                    case .reveal:
                        revealStep
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
            .background(VGTheme.background.ignoresSafeArea())
            .navigationTitle("Today's Dose")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(VGTheme.accentTerra)
                }
            }
        }
    }

    // MARK: - Step 1: gratitude

    private var gratitudeStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepLabel("Step 1 of 2 · Gratitude")

            Text(viewModel.prompt)
                .font(VGTheme.serif(28))
                .foregroundStyle(VGTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            TextField("One line is plenty", text: $viewModel.gratitudeText, axis: .vertical)
                .font(.body)
                .lineLimit(2...5)
                .focused($fieldFocused)
                .padding(14)
                .background(VGTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .accessibilityLabel("Your answer")
                .onChange(of: viewModel.gratitudeText) { _, newValue in
                    if newValue.count > DoseViewModel.maxLength {
                        viewModel.gratitudeText = String(newValue.prefix(DoseViewModel.maxLength))
                    }
                }

            if let message = viewModel.errorMessage {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(VGTheme.accentTerra)
            }

            primaryButton("Continue", isEnabled: viewModel.canContinue) {
                fieldFocused = false
                viewModel.continueFromGratitude(hasGoals: !activeGoals.isEmpty, context: modelContext)
            }

            Text("Saved to your wins. Only you can see it.")
                .font(.footnote)
                .foregroundStyle(VGTheme.textMuted)
        }
        .onAppear { fieldFocused = true }
    }

    // MARK: - Step 2: focus goal

    private var focusStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepLabel("Step 2 of 2 · Focus")

            Text("Which goal matters most today?")
                .font(VGTheme.serif(28))
                .foregroundStyle(VGTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 10) {
                ForEach(activeGoals, id: \.id) { goal in
                    focusRow(goal)
                }
            }

            primaryButton(viewModel.selectedGoalID == nil ? "Skip for today" : "Open my dose", isEnabled: true) {
                viewModel.complete(context: modelContext)
            }
        }
    }

    private func focusRow(_ goal: Goal) -> some View {
        let isSelected = viewModel.selectedGoalID == goal.id
        return Button {
            viewModel.selectedGoalID = isSelected ? nil : goal.id
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? VGTheme.accentTerra : VGTheme.textMuted)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(goal.title ?? "Untitled goal")
                        .font(.body)
                        .foregroundStyle(VGTheme.textPrimary)
                        .multilineTextAlignment(.leading)
                    Text(goal.tier.displayName)
                        .font(.caption)
                        .foregroundStyle(VGTheme.textMuted)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(VGTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(isSelected ? VGTheme.accentTerra : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(goal.title ?? "Untitled goal"), \(goal.tier.displayName)")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    // MARK: - Step 3: reveal

    private var revealStep: some View {
        VStack(spacing: 24) {
            VGCapsule(size: 96, color1: VGTheme.terra, color2: VGTheme.terraSoft)
                .scaleEffect(capsuleOpened ? 1 : 0.6)
                .opacity(capsuleOpened ? 1 : 0)
                .padding(.top, 24)

            Text("Today's dose")
                .font(.caption.weight(.semibold))
                .kerning(1.4)
                .textCase(.uppercase)
                .foregroundStyle(VGTheme.textMuted)

            Text(doseText)
                .font(VGTheme.serifItalic(22))
                .foregroundStyle(VGTheme.textPrimary)
                .multilineTextAlignment(.center)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(capsuleOpened ? 1 : 0)

            Text("One more capsule in this month's bottle.")
                .font(.callout)
                .foregroundStyle(VGTheme.textMuted)
                .multilineTextAlignment(.center)

            primaryButton("Done", isEnabled: true) { dismiss() }
        }
        .frame(maxWidth: .infinity)
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            if reduceMotion {
                capsuleOpened = true
            } else {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) {
                    capsuleOpened = true
                }
            }
        }
    }

    // MARK: - Shared pieces

    private func stepLabel(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .kerning(1.2)
            .textCase(.uppercase)
            .foregroundStyle(VGTheme.textMuted)
    }

    private func primaryButton(_ title: String, isEnabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.body.weight(.semibold))
                .foregroundStyle(VGTheme.warmWhite)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(isEnabled ? VGTheme.accentTerra : VGTheme.textMuted)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}
