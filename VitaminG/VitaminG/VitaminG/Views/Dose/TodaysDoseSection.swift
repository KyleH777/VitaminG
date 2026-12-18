import SwiftUI
import SwiftData

// MARK: - TodaysDoseSection

/// The top of Home: today's ritual and what it leaves behind.
///
/// - Before the dose: a sealed capsule that opens DoseFlowView.
/// - After: the day's dose (AIMotivationSection), what the user wrote, and their focus goal.
/// - When one exists: an "On this day" memory from a week, a month, six months or a year ago.
/// - On Sundays: a card that opens the week's recap.
///
/// Built on DailyWin (today's entry == dose taken), so there is no new stored model.
struct TodaysDoseSection: View {

    @Bindable var aiViewModel: AIViewModel
    let goals: [Goal]
    let completionEvents: [CompletionEvent]

    @Query(sort: \DailyWin.date, order: .reverse) private var wins: [DailyWin]

    @State private var showFlow = false
    @State private var showBottle = false
    @State private var showRecap = false

    // MARK: - Derived data

    private var doseDays: [DoseDay] {
        wins.compactMap { win in
            guard let date = win.date, let text = win.text, !text.isEmpty else { return nil }
            return DoseDay(date: date, text: text)
        }
    }

    private var checkInDates: [Date] {
        completionEvents.compactMap { $0.completedAt }
    }

    private var activeGoals: [Goal] {
        goals.filter { !$0.isCompleted }
    }

    private var todaysDose: DoseDay? {
        DoseEngine.entry(on: Date(), in: doseDays)
    }

    private var focusGoal: Goal? {
        guard let id = DoseFocusStore.focusGoalID() else { return nil }
        return goals.first { $0.id == id }
    }

    private var focusCheckedInToday: Bool {
        guard let focusGoal else { return false }
        return completionEvents.contains { event in
            guard let date = event.completedAt, event.goal?.id == focusGoal.id else { return false }
            return Calendar.current.isDateInToday(date)
        }
    }

    private var dosesThisMonth: Int {
        DoseEngine.bottle(forMonthContaining: Date(), entries: doseDays).filter { $0.entry != nil }.count
    }

    private var isSunday: Bool {
        Calendar.current.component(.weekday, from: Date()) == 1
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            if let todaysDose {
                AIMotivationSection(aiViewModel: aiViewModel)
                takenCard(todaysDose)
            } else {
                sealedCard
            }

            if let memory = DoseEngine.memory(in: doseDays) {
                memoryCard(memory)
            }

            if isSunday {
                recapCard
            }
        }
        .sheet(isPresented: $showFlow) {
            DoseFlowView(doseText: aiViewModel.motivationResult.text, activeGoals: activeGoals)
        }
        .sheet(isPresented: $showBottle) {
            BottleView(doseDays: doseDays, checkInDates: checkInDates)
        }
        .sheet(isPresented: $showRecap) {
            NavigationStack {
                WeeklyRecapView(
                    recap: DoseEngine.weekRecap(entries: doseDays, checkInDates: checkInDates)
                )
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { showRecap = false }
                            .foregroundStyle(VGTheme.accentTerra)
                    }
                }
            }
        }
    }

    // MARK: - Sealed (dose not taken yet)

    private var sealedCard: some View {
        Button {
            showFlow = true
        } label: {
            HStack(spacing: 16) {
                VGCapsule(size: 56, color1: VGTheme.terra, color2: VGTheme.terraSoft)

                VStack(alignment: .leading, spacing: 4) {
                    overline("Today's dose")
                    Text(DoseEngine.isReturningAfterGap(entries: doseDays)
                         ? "Welcome back. Today's dose is ready."
                         : "Take today's dose")
                        .font(VGTheme.serif(22))
                        .foregroundStyle(VGTheme.textPrimary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("One line of gratitude, one focus. Under a minute.")
                        .font(.footnote)
                        .foregroundStyle(VGTheme.textMuted)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(VGTheme.textMuted)
                    .accessibilityHidden(true)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(VGTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(VGTheme.accentTerra.opacity(0.45), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Take today's dose")
        .accessibilityHint("One line of gratitude and one focus goal")
    }

    // MARK: - Taken

    private func takenCard(_ dose: DoseDay) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                overline("Today you're grateful for")
                Text(dose.text)
                    .font(.body)
                    .foregroundStyle(VGTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)

            if let focusGoal {
                HStack(spacing: 10) {
                    Image(systemName: focusCheckedInToday ? "checkmark.circle.fill" : "scope")
                        .foregroundStyle(focusCheckedInToday ? VGTheme.accentSage : VGTheme.accentTerra)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        overline("Today's focus")
                        Text(focusGoal.title ?? "Untitled goal")
                            .font(.callout)
                            .foregroundStyle(VGTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(
                    "Today's focus: \(focusGoal.title ?? "Untitled goal"). "
                    + (focusCheckedInToday ? "Checked in." : "Not checked in yet.")
                )
            }

            Button {
                showBottle = true
            } label: {
                HStack(spacing: 8) {
                    VGCapsule(size: 22, color1: VGTheme.terra, color2: VGTheme.terraSoft)
                    Text(dosesThisMonth == 1 ? "1 dose in this month's bottle" : "\(dosesThisMonth) doses in this month's bottle")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(VGTheme.accentTerra)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(VGTheme.textMuted)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens your bottle")
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(VGTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal, 24)
        .padding(.top, 12)
    }

    // MARK: - On this day

    private func memoryCard(_ memory: DoseMemory) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            overline(memory.label)
            Text(memory.entry.text)
                .font(VGTheme.serifItalic(17))
                .foregroundStyle(VGTheme.textSecondary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(VGTheme.surface)
        .overlay(alignment: .leading) {
            Rectangle().frame(width: 2).foregroundStyle(VGTheme.accentGold)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Sunday recap

    private var recapCard: some View {
        Button {
            showRecap = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "calendar")
                    .font(.title3)
                    .foregroundStyle(VGTheme.accentSage)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    overline("Sunday recap")
                    Text("See your week")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(VGTheme.textPrimary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(VGTheme.textMuted)
                    .accessibilityHidden(true)
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(VGTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Sunday recap. See your week.")
    }

    // MARK: - Shared

    private func overline(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .kerning(1.2)
            .textCase(.uppercase)
            .foregroundStyle(VGTheme.textMuted)
    }
}
