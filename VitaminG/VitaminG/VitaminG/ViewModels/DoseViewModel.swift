import Foundation
import Observation
import SwiftData

// MARK: - DoseViewModel

/// Drives the Today's Dose flow: write one line of gratitude, pick the day's focus goal,
/// then reveal the dose.
///
/// The gratitude line is saved as today's DailyWin through DailyWinsViewModel, so it reuses
/// that model's validation, sanitising and one-entry-per-day rule. The line is never sent
/// to the AI service.
@MainActor
@Observable
final class DoseViewModel {

    enum Step {
        case gratitude
        case focus
        case reveal
    }

    var step: Step = .gratitude
    var gratitudeText: String = ""
    var selectedGoalID: UUID?
    var errorMessage: String?

    /// Today's question, fixed for the life of the flow.
    let prompt: String

    private let wins = DailyWinsViewModel()

    init(date: Date = Date()) {
        self.prompt = GratitudePrompts.prompt(for: date)
    }

    static var maxLength: Int { DailyWinsViewModel.maxTextLength }

    var canContinue: Bool {
        let count = InputSanitizer.sanitize(gratitudeText).count
        return count > 0 && count <= Self.maxLength
    }

    /// Moves on from the gratitude step. With no goals to choose from, the dose is saved
    /// and revealed straight away.
    func continueFromGratitude(hasGoals: Bool, context: ModelContext) {
        guard canContinue else { return }
        if hasGoals {
            step = .focus
        } else {
            complete(context: context)
        }
    }

    /// Saves today's entry and focus, then reveals the dose. On a validation error the
    /// flow returns to the gratitude step with a message.
    func complete(context: ModelContext) {
        wins.draftText = gratitudeText
        do {
            try wins.saveEntry(context: context)
        } catch {
            errorMessage = error.localizedDescription
            step = .gratitude
            return
        }
        DoseFocusStore.setFocus(goalID: selectedGoalID)
        errorMessage = nil
        step = .reveal
    }
}
