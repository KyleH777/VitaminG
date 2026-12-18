import SwiftUI

// MARK: - BottleView

/// This month's bottle: one capsule per day a dose was taken. Tapping a capsule shows what
/// the user wrote that day. Past months are reachable with the arrows; the week's recap from
/// the toolbar. All data is the user's own.
struct BottleView: View {

    let doseDays: [DoseDay]
    let checkInDates: [Date]

    @Environment(\.dismiss) private var dismiss

    @State private var month: Date = Date()
    @State private var selectedDay: DoseDay?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 7)

    private var slots: [BottleSlot] {
        DoseEngine.bottle(forMonthContaining: month, entries: doseDays)
    }

    private var filledCount: Int {
        slots.filter { $0.entry != nil }.count
    }

    private var isCurrentMonth: Bool {
        Calendar.current.isDate(month, equalTo: Date(), toGranularity: .month)
    }

    private var monthTitle: String {
        month.formatted(.dateTime.month(.wide).year())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    monthHeader

                    Text(filledCount == 1 ? "1 dose this month" : "\(filledCount) doses this month")
                        .font(.callout)
                        .foregroundStyle(VGTheme.textMuted)

                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(slots) { slot in
                            slotView(slot)
                        }
                    }
                    .padding(16)
                    .background(VGTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28)
                            .strokeBorder(VGTheme.separator, lineWidth: 1)
                    )

                    if let selectedDay {
                        dayDetail(selectedDay)
                    } else if filledCount == 0 {
                        Text(isCurrentMonth
                             ? "Take today's dose to drop the first capsule in."
                             : "No doses this month.")
                            .font(.callout)
                            .foregroundStyle(VGTheme.textMuted)
                    } else {
                        Text("Tap a capsule to read what you wrote that day.")
                            .font(.callout)
                            .foregroundStyle(VGTheme.textMuted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
            .background(VGTheme.background.ignoresSafeArea())
            .navigationTitle("Your bottle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(VGTheme.accentTerra)
                }
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink("This week") {
                        WeeklyRecapView(
                            recap: DoseEngine.weekRecap(entries: doseDays, checkInDates: checkInDates)
                        )
                    }
                    .foregroundStyle(VGTheme.accentTerra)
                }
            }
        }
    }

    // MARK: - Month header

    private var monthHeader: some View {
        HStack {
            Button {
                shiftMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Previous month")

            Spacer()

            Text(monthTitle)
                .font(VGTheme.serif(26))
                .foregroundStyle(VGTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Spacer()

            Button {
                shiftMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .disabled(isCurrentMonth)
            .opacity(isCurrentMonth ? 0.3 : 1)
            .accessibilityLabel("Next month")
        }
        .foregroundStyle(VGTheme.accentTerra)
    }

    private func shiftMonth(by value: Int) {
        guard let shifted = Calendar.current.date(byAdding: .month, value: value, to: month) else { return }
        month = shifted
        selectedDay = nil
    }

    // MARK: - Capsule slots

    @ViewBuilder
    private func slotView(_ slot: BottleSlot) -> some View {
        let dayNumber = Calendar.current.component(.day, from: slot.date)
        if let entry = slot.entry {
            Button {
                selectedDay = entry
            } label: {
                VGCapsule(size: 34, color1: VGTheme.terra, color2: VGTheme.terraSoft)
                    .frame(minWidth: 44, minHeight: 44)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(selectedDay == entry ? VGTheme.accentGold : Color.clear, lineWidth: 2)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dose taken on \(slot.date.formatted(.dateTime.month(.wide).day()))")
            .accessibilityHint("Shows what you wrote")
        } else {
            Text("\(dayNumber)")
                .font(.caption2)
                .foregroundStyle(slot.isFuture ? VGTheme.textFaint : VGTheme.textMuted)
                .frame(width: 34, height: 34)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(
                            slot.isToday ? VGTheme.accentTerra : VGTheme.separator,
                            style: StrokeStyle(lineWidth: slot.isToday ? 1.5 : 1, dash: slot.isToday ? [] : [3, 3])
                        )
                )
                .frame(minWidth: 44, minHeight: 44)
                .accessibilityLabel(
                    slot.isToday
                        ? "Today, no dose yet"
                        : "\(slot.date.formatted(.dateTime.month(.wide).day())), no dose"
                )
        }
    }

    private func dayDetail(_ day: DoseDay) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(day.date.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .font(.caption.weight(.semibold))
                .kerning(1.2)
                .textCase(.uppercase)
                .foregroundStyle(VGTheme.textMuted)
            Text(day.text)
                .font(VGTheme.serifItalic(20))
                .foregroundStyle(VGTheme.textPrimary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(VGTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - WeeklyRecapView

/// The last seven days on one screen: doses taken, check-ins, and every line written.
struct WeeklyRecapView: View {

    let recap: WeekRecap

    private var rangeTitle: String {
        let start = recap.start.formatted(.dateTime.month(.abbreviated).day())
        let end = recap.end.formatted(.dateTime.month(.abbreviated).day())
        return "\(start) – \(end)"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(rangeTitle)
                    .font(.caption.weight(.semibold))
                    .kerning(1.2)
                    .textCase(.uppercase)
                    .foregroundStyle(VGTheme.textMuted)

                Text("Your week")
                    .font(VGTheme.serif(32))
                    .foregroundStyle(VGTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                HStack(spacing: 12) {
                    statTile(value: recap.doses.count, label: recap.doses.count == 1 ? "dose" : "doses")
                    statTile(value: recap.checkInCount, label: recap.checkInCount == 1 ? "check-in" : "check-ins")
                    statTile(value: recap.activeDays, label: recap.activeDays == 1 ? "active day" : "active days")
                }

                if recap.doses.isEmpty {
                    Text("Nothing written this week yet. Today is a fine day to start.")
                        .font(.callout)
                        .foregroundStyle(VGTheme.textMuted)
                } else {
                    Text("What you were grateful for")
                        .font(.headline)
                        .foregroundStyle(VGTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)

                    ForEach(recap.doses) { dose in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(dose.date.formatted(.dateTime.weekday(.wide)))
                                .font(.caption)
                                .foregroundStyle(VGTheme.textMuted)
                            Text(dose.text)
                                .font(VGTheme.serifItalic(18))
                                .foregroundStyle(VGTheme.textPrimary)
                                .lineSpacing(4)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(VGTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .accessibilityElement(children: .combine)
                    }
                }

                Text("What is one thing you want next week to hold?")
                    .font(VGTheme.serifItalic(20))
                    .foregroundStyle(VGTheme.textSecondary)
                    .padding(.top, 8)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 32)
        }
        .background(VGTheme.background.ignoresSafeArea())
        .navigationTitle("This week")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func statTile(value: Int, label: String) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(VGTheme.serif(30))
                .foregroundStyle(VGTheme.textPrimary)
            Text(label)
                .font(.caption)
                .foregroundStyle(VGTheme.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(VGTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) \(label)")
    }
}
