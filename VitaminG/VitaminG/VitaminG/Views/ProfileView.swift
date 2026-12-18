import AVFoundation
import PhotosUI
import SwiftUI
import SwiftData

struct ProfileView: View {
    @State private var viewModel = ProfileViewModel()
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var activeTab: ProfileViewModel.ProfileTab = .goals
    @State private var overrideMoodDisplay: Bool = false
    @State private var showingPhotoPicker = false
    @State private var cameraPermissionDenied = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var receivedApplause: [ApplauseItem] = []

    @Query private var goals: [Goal]
    @Query private var completionEvents: [CompletionEvent]
    @Query private var userChallenges: [UserChallenge]
    @Query(sort: \SchemaV7.MoodEntry.recordedAt, order: .reverse)
    private var moodEntries: [SchemaV7.MoodEntry]

    private var currentStreak: Int {
        StreakEngine.currentStreak(from: completionEvents, tier: nil)
    }
    private var bestStreak: Int {
        StreakEngine.bestStreak(events: completionEvents)
    }

    private var todayMood: Int? {
        let today = Calendar.current.startOfDay(for: Date())
        return moodEntries.first(where: {
            Calendar.current.startOfDay(for: $0.recordedAt) == today
        })?.mood
    }

    private func logMood(_ index: Int) {
        let today = Calendar.current.startOfDay(for: Date())
        if let existing = moodEntries.first(where: {
            Calendar.current.startOfDay(for: $0.recordedAt) == today
        }) {
            existing.mood = index
        } else {
            let entry = SchemaV7.MoodEntry()
            entry.mood = index
            modelContext.insert(entry)
        }
        try? modelContext.save()
        overrideMoodDisplay = false
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                heroBanner
                profileTabBar
                tabContent
                    .padding(.bottom, 32)
                shareAndSettings
            }
        }
        .overlay(alignment: .bottom) {
            if FeatureFlags.socialEnabled {
                ApplauseStreamOverlay(receivedApplause: receivedApplause)
                    .ignoresSafeArea()
            }
        }
        .background(VGTheme.background)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            viewModel.loadOrCreateProfile(context: modelContext)
            Task { await viewModel.loadReactionCount() }
        }
        .task {
            if FeatureFlags.socialEnabled,
               let username = viewModel.profile?.displayName, !username.isEmpty {
                receivedApplause = (try? await CommunityService.fetchReceivedApplause(recipientUsername: username)) ?? []
            }
        }
        .sheet(isPresented: $viewModel.showingEditSheet) {
            ProfileEditSheet(viewModel: viewModel)
        }
        .alert("Couldn't share your profile.", isPresented: $viewModel.showingCloudKitError) {
            Button("Got It", role: .cancel) {}
        } message: {
            Text("Check your internet connection and try again.")
        }
        .photosPicker(isPresented: $showingPhotoPicker, selection: $selectedPhotoItem, matching: .images)
        .onChange(of: selectedPhotoItem) { _, item in
            Task { await viewModel.handlePhotoSelection(item, context: modelContext) }
        }
        .alert("Camera Access Denied", isPresented: $cameraPermissionDenied) {
            Button("Open Settings") { UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Please allow camera access in Settings to update your profile photo.")
        }
    }

    // MARK: - Hero Banner

    private var heroBanner: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: [VGTheme.clay, Color(hex: "#5A3A22")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TODAY'S DOSE")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(VGTheme.onDarkMuted)
                        .kerning(1.0)
                    Text("\u{201C}\(viewModel.todayQuote)\u{201D}")
                        .font(VGTheme.serifItalic(14))
                        .foregroundStyle(VGTheme.sand.opacity(0.85))
                        .lineLimit(3)
                }
                .padding(12)
                .background(Color.white.opacity(0.07))
                .overlay(
                    Rectangle()
                        .fill(VGTheme.terra)
                        .frame(width: 3),
                    alignment: .leading
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.top, 16)
                .padding(.horizontal, 20)
                .padding(.bottom, 16)

                HStack(alignment: .bottom, spacing: 14) {
                    Button { requestCameraAndShow() } label: {
                        ZStack(alignment: .bottomTrailing) {
                            AvatarView(
                                displayName: viewModel.profile?.displayName,
                                avatarColorHex: viewModel.profile?.avatarColorHex,
                                photoData: viewModel.profile?.photoData,
                                size: 72
                            )
                            .overlay(Circle().stroke(VGTheme.clay, lineWidth: 3))

                            Circle()
                                .fill(VGTheme.terra)
                                .frame(width: 22, height: 22)
                                .overlay(
                                    Image(systemName: "camera.fill")
                                        .font(.caption2)
                                        .foregroundStyle(.white)
                                )
                                .overlay(Circle().stroke(VGTheme.clay, lineWidth: 2))
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Change profile photo")

                    VStack(alignment: .leading, spacing: 2) {
                        if let name = viewModel.profile?.displayName, !name.isEmpty {
                            Text(name)
                                .font(VGTheme.serif(22))
                                .foregroundStyle(VGTheme.sand)
                        }
                        if FeatureFlags.socialEnabled,
                           let username = viewModel.profile?.username, !username.isEmpty {
                            Text("@\(username)")
                                .font(.footnote)
                                .fontDesign(.rounded)
                                .foregroundStyle(VGTheme.onDarkMuted)
                        }
                        Text("Vitamin G Member")
                            .font(.caption)
                            .foregroundStyle(VGTheme.onDarkMuted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Button {
                        viewModel.draftDisplayName = viewModel.profile?.displayName ?? ""
                        viewModel.draftUsername = viewModel.profile?.username ?? ""
                        viewModel.showingEditSheet = true
                    } label: {
                        Text("Edit")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(VGTheme.sand)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .accessibilityLabel("Edit profile")
                    .padding(.bottom, 4)
                }
                .padding(.horizontal, 20)

                HStack(spacing: 0) {
                    let stats: [(String, String, String)] = [
                        (String(currentStreak), "Streak",    "\(currentStreak) day streak"),
                        (String(goals.count),   "Goals",     "\(goals.count) goals"),
                        (String(completionEvents.count), "Check-ins", "\(completionEvents.count) check-ins"),
                    ] + (FeatureFlags.socialEnabled
                        ? [(String(viewModel.reactionCount), "Reactions", "\(viewModel.reactionCount) reactions")]
                        : [])
                    ForEach(Array(stats.enumerated()), id: \.offset) { i, stat in
                        VStack(spacing: 2) {
                            Text(stat.0)
                                .font(VGTheme.serif(20))
                                .foregroundStyle(VGTheme.sand)
                            Text(stat.1.uppercased())
                                .font(.caption2)
                                .foregroundStyle(VGTheme.onDarkMuted)
                                .kerning(0.5)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(stat.2)
                        if i < stats.count - 1 {
                            Divider()
                                .background(Color.white.opacity(0.1))
                                .frame(height: 32)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)

                if todayMood == nil || overrideMoodDisplay {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("HOW ARE YOU FEELING TODAY?")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(VGTheme.onDarkMuted)
                            .kerning(0.8)
                            .accessibilityAddTraits(.isHeader)

                        let moods = [("◎", "Amazing"), ("○", "Good"), ("◐", "Okay"), ("◑", "Low"), ("◉", "Push")]
                        HStack(spacing: 8) {
                            ForEach(Array(moods.enumerated()), id: \.offset) { index, mood in
                                let isActive = todayMood == index
                                Button { logMood(index) } label: {
                                    VStack(spacing: 4) {
                                        Text(mood.0).font(.body)
                                            .foregroundStyle(isActive ? VGTheme.onDarkAccent : VGTheme.onDarkMuted)
                                            .shadow(color: isActive && colorScheme == .dark ? VGTheme.accentTerra.opacity(0.6) : .clear, radius: 6)
                                            .accessibilityHidden(true)
                                        Text(mood.1).font(.caption2.weight(isActive ? .semibold : .regular))
                                            .kerning(0.4)
                                            .foregroundStyle(isActive ? VGTheme.onDarkAccent : VGTheme.onDarkMuted)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .frame(minHeight: 44)
                                    .padding(.vertical, 8)
                                    .background(isActive ? VGTheme.accentTerra.opacity(0.14) : Color.white.opacity(0.05))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .overlay(RoundedRectangle(cornerRadius: 10)
                                        .strokeBorder(isActive ? VGTheme.accentTerra.opacity(0.4) : Color.clear, lineWidth: 1))
                                    .shadow(color: isActive && colorScheme == .dark ? VGTheme.accentTerra.opacity(0.2) : .clear, radius: 8)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Feeling \(mood.1)")
                                .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                } else {
                    HStack(spacing: 6) {
                        let moods = [("◎", "Amazing"), ("○", "Good"), ("◐", "Okay"), ("◑", "Low"), ("◉", "Push")]
                        Text("Feeling:")
                            .font(.caption)
                            .foregroundStyle(VGTheme.onDarkMuted)
                        if let idx = todayMood, idx >= 0, idx < moods.count {
                            Text(moods[idx].1)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(VGTheme.onDarkAccent)
                        }
                        Spacer()
                        Button("change") { overrideMoodDisplay = true }
                            .font(.caption)
                            .foregroundStyle(VGTheme.onDarkMuted)
                            .accessibilityLabel("Change today's mood")
                            .frame(minHeight: 44)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                }

                Color(VGTheme.background)
                    .frame(height: 24)
                    .clipShape(
                        UnevenRoundedRectangle(
                            topLeadingRadius: 20, bottomLeadingRadius: 0,
                            bottomTrailingRadius: 0, topTrailingRadius: 20
                        )
                    )
                    .padding(.top, 20)
            }
        }
    }

    // MARK: - Tab Bar

    private var profileTabBar: some View {
        let tabs: [(String, ProfileViewModel.ProfileTab)] = [
            ("Goals", .goals), ("Badges", .badges), ("Activity", .activity)
        ]
        return HStack(spacing: 0) {
            ForEach(tabs, id: \.0) { label, tab in
                Button {
                    if reduceMotion {
                        activeTab = tab
                    } else {
                        withAnimation(.easeInOut(duration: 0.2)) { activeTab = tab }
                    }
                } label: {
                    VStack(spacing: 0) {
                        Text(label)
                            .font(.callout.weight(activeTab == tab ? .semibold : .regular))
                            .foregroundStyle(activeTab == tab ? VGTheme.terra : VGTheme.muted)
                            .padding(.vertical, 10)
                        Rectangle()
                            .fill(activeTab == tab ? VGTheme.terra : Color.clear)
                            .frame(height: 2)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
                .buttonStyle(.plain)
                .accessibilityLabel(label)
                .accessibilityAddTraits(activeTab == tab ? [.isButton, .isSelected] : .isButton)
            }
        }
        .background(VGTheme.background)
        .overlay(Divider().foregroundStyle(VGTheme.separator), alignment: .bottom)
    }

    // MARK: - Tab Content

    @ViewBuilder
    private var tabContent: some View {
        switch activeTab {
        case .goals:    goalsTab
        case .badges:   badgesTab
        case .activity: activityTab
        }
    }

    private var goalsTab: some View {
        LazyVStack(spacing: 10) {
            ForEach(GoalSorter.sort(goals, by: .byTier)) { goal in
                NavigationLink(value: AppRoute.goalDetail(goal)) {
                    HStack(spacing: 14) {
                        ProgressRingView(progress: 0, tier: goal.tier, isCompleted: goal.isCompleted)
                            .frame(width: 48, height: 48)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(goal.title ?? "")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(goal.isCompleted ? VGTheme.muted : VGTheme.clay)
                                .strikethrough(goal.isCompleted, color: VGTheme.muted.opacity(0.6))
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption).foregroundStyle(VGTheme.muted)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14)
                    .background(VGTheme.warmWhite)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: VGTheme.clay.opacity(0.07), radius: 8, y: 1)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var badgesTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            let earnedBadges = allEarnedBadges()
            let allBadges    = allKnownBadges()

            if allBadges.isEmpty {
                Text("Complete challenges to earn badges.")
                    .font(.subheadline)
                    .foregroundStyle(VGTheme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(allBadges, id: \.label) { badge in
                        let earned = earnedBadges.contains(badge.sfSymbol)
                        ZStack(alignment: .topTrailing) {
                            VStack(spacing: 8) {
                                Text(badge.emoji).font(.system(size: 28))
                                    .accessibilityHidden(true)
                                Text(badge.label)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(earned ? VGTheme.clay : VGTheme.muted)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity)
                            .background(earned ? VGTheme.warmWhite : VGTheme.sandMid)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: earned ? VGTheme.clay.opacity(0.1) : .clear, radius: 8, y: 2)
                            .opacity(earned ? 1 : 0.5)

                            if earned {
                                Circle().fill(VGTheme.sage).frame(width: 8, height: 8)
                                    .padding(8)
                                    .accessibilityHidden(true)
                            }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(earned ? "\(badge.label) badge, earned" : "\(badge.label) badge, not yet earned")
                    }
                }

                if let next = nextUnearned(earned: earnedBadges, all: allBadges) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("NEXT BADGE")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(VGTheme.muted).kerning(0.8)
                        HStack(spacing: 12) {
                            Text(next.emoji).font(.system(size: 28)).opacity(0.4)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(next.label)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(VGTheme.clay)
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 99).fill(VGTheme.sandMid).frame(height: 4)
                                        RoundedRectangle(cornerRadius: 99).fill(VGTheme.terra)
                                            .frame(width: geo.size.width * min(1.0, Double(currentStreak) / 7.0), height: 4)
                                    }
                                }.frame(height: 4)
                            }
                        }
                        .padding(14)
                        .background(VGTheme.warmWhite)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(color: VGTheme.clay.opacity(0.07), radius: 8, y: 1)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var activityTab: some View {
        VStack(spacing: 20) {
            HeatmapCard(events: completionEvents)
            summaryCard
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    private var summaryCard: some View {
        let completionRate = goals.isEmpty ? 0 : Int((Double(completionEvents.count) / Double(max(1, goals.count * 30))) * 100)
        let stats: [(String, String)] = [
            ("\(min(100, completionRate))%", "Completion rate"),
            (String(currentStreak), "Current streak"),
            (String(bestStreak), "Best streak"),
        ]
        return HStack(spacing: 0) {
            ForEach(Array(stats.enumerated()), id: \.offset) { i, stat in
                VStack(spacing: 4) {
                    Text(stat.0).font(VGTheme.serif(22)).foregroundStyle(VGTheme.terra)
                    Text(stat.1).font(.caption2).foregroundStyle(VGTheme.muted)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                if i < 2 { Divider().frame(height: 32) }
            }
        }
        .padding(16)
        .background(VGTheme.warmWhite)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: VGTheme.clay.opacity(0.07), radius: 8, y: 1)
    }

    // MARK: - Share + Settings

    private var shareAndSettings: some View {
        VStack(spacing: 12) {
            if FeatureFlags.socialEnabled, let url = viewModel.shareURL {
                ShareLink(item: url, subject: Text("Vitamin G Profile"),
                          message: Text("Check out my goals on Vitamin G!")) {
                    Label("Share Profile", systemImage: "square.and.arrow.up")
                        .font(.body.weight(.semibold)).fontDesign(.rounded)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(VGTheme.terra)
            }
            NavigationLink(destination: SettingsView()) {
                HStack(spacing: 12) {
                    Image(systemName: "gear").foregroundStyle(VGTheme.terra).frame(width: 28, height: 28)
                    Text("Settings").font(.body).fontDesign(.rounded).foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                }
                .padding(16)
                .background(VGTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .accessibilityLabel("Open Settings")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    // MARK: - Camera permission

    private func requestCameraAndShow() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            showingPhotoPicker = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        self.showingPhotoPicker = true
                    } else {
                        self.cameraPermissionDenied = true
                    }
                }
            }
        default:
            cameraPermissionDenied = true
        }
    }

    // MARK: - Badge helpers

    struct BadgeDefinition {
        let sfSymbol: String; let emoji: String; let label: String
    }
    private let knownBadges: [BadgeDefinition] = [
        BadgeDefinition(sfSymbol: "flame.fill",  emoji: "🔥", label: "7-Day Streak"),
        BadgeDefinition(sfSymbol: "trophy.fill", emoji: "🏆", label: "30-Day Champ"),
        BadgeDefinition(sfSymbol: "medal.fill",  emoji: "🥇", label: "60-Day Grind"),
        BadgeDefinition(sfSymbol: "star.fill",   emoji: "⭐", label: "90-Day Legend"),
    ]

    private func allKnownBadges() -> [BadgeDefinition] { knownBadges }

    private func allEarnedBadges() -> Set<String> {
        var earned = Set<String>()
        for c in userChallenges {
            guard let data = c.earnedBadgeSymbolsJSON?.data(using: .utf8),
                  let symbols = try? JSONDecoder().decode([String].self, from: data) else { continue }
            symbols.forEach { earned.insert($0) }
        }
        return earned
    }

    private func nextUnearned(earned: Set<String>, all: [BadgeDefinition]) -> BadgeDefinition? {
        all.first { !earned.contains($0.sfSymbol) }
    }
}

// MARK: - HeatmapCard

private struct HeatmapCard: View {
    let events: [CompletionEvent]
    private let days = ["M","T","W","T","F","S","S"]
    private let weeks = 10

    private var activeDays: Set<Date> {
        let cal = Calendar.current
        return Set(events.compactMap { $0.completedAt }.map { cal.startOfDay(for: $0) })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Check-in activity")
                    .font(.footnote.weight(.semibold)).foregroundStyle(VGTheme.clay)
                Spacer()
                Text("Last \(weeks) weeks")
                    .font(.caption).foregroundStyle(VGTheme.muted)
            }

            HStack(spacing: 3) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, d in
                    Text(d).font(.caption2).foregroundStyle(VGTheme.muted)
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)

            VStack(spacing: 3) {
                ForEach(0..<weeks, id: \.self) { week in
                    HStack(spacing: 3) {
                        ForEach(0..<7, id: \.self) { dow in
                            let date = dateFor(week: week, dow: dow)
                            let hasActivity = activeDays.contains(date)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(hasActivity ? VGTheme.terra : VGTheme.sandMid)
                                .frame(maxWidth: .infinity)
                                .aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
            }
            .accessibilityHidden(true)
        }
        .padding(16)
        .background(VGTheme.warmWhite)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: VGTheme.clay.opacity(0.07), radius: 8, y: 1)
    }

    private func dateFor(week: Int, dow: Int) -> Date {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let weekday = cal.component(.weekday, from: today)
        let mondayOffset = -(((weekday + 5) % 7))
        let startOfThisWeek = cal.date(byAdding: .day, value: mondayOffset, to: today)!
        let weekStart = cal.date(byAdding: .day, value: -(weeks - 1 - week) * 7, to: startOfThisWeek)!
        return cal.date(byAdding: .day, value: dow, to: weekStart)!
    }
}
