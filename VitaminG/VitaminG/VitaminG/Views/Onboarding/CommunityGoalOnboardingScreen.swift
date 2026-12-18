import SwiftData
import SwiftUI

// MARK: - CommunityGoalOnboardingScreen
// Final onboarding screen: featured challenge teaser.
// Shows the current Season's hero challenge card (SeasonalContent.swift) and lets users opt in.

struct CommunityGoalOnboardingScreen: View {

    @Binding var path: [OnboardingStep]
    let onSkip: () -> Void

    private let season = Season.current()
    @State private var challengeVM = ChallengeViewModel()
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ZStack(alignment: .bottom) {
            VGTheme.sandLight.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Back + step
                    HStack {
                        Button(action: { path.removeLast() }) {
                            Image(systemName: "chevron.left")
                                .font(.title3.weight(.medium))
                                .foregroundStyle(VGTheme.clay)
                                .frame(minWidth: 44, minHeight: 44)
                        }
                        .accessibilityLabel("Go back")
                        Spacer()
                    }
                    .padding(.bottom, 20)

                    StepBarView(current: OnboardingStep.communityGoal.progress, total: OnboardingStep.progressTotal)
                        .padding(.bottom, 28)

                    // Headline
                    Text("Your first\n\(Text("challenge ").font(Font.custom("Georgia-Italic", size: 42)).foregroundStyle(VGTheme.terra))\(Text("awaits.").font(Font.custom("Georgia", size: 42)).foregroundStyle(VGTheme.clay))")
                        .font(Font.custom("Georgia", size: 42))
                        .foregroundStyle(VGTheme.clay)
                        .lineSpacing(4)
                        .padding(.bottom, 12)

                    Text("Pick something that matters and check in once a day.")
                        .font(.callout.weight(.light))
                        .foregroundStyle(VGTheme.muted)
                        .lineSpacing(4)
                        .padding(.bottom, 22)

                    // Challenge card
                    VStack(spacing: 0) {
                        // Gradient header
                        ZStack(alignment: .topLeading) {
                            LinearGradient(
                                colors: [VGTheme.terraSoft, VGTheme.terra, Color(red: 0.627, green: 0.322, blue: 0.176)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )

                            Circle()
                                .fill(Color.white.opacity(0.08))
                                .frame(width: 120)
                                .offset(x: -20, y: -20)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)

                            VStack(alignment: .leading, spacing: 6) {
                                Text("\(season.heroEmoji) FEATURED CHALLENGE")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(VGTheme.warmWhite)
                                    .kerning(1.5)

                                Text(season.heroTitle)
                                    .font(Font.custom("Georgia", size: 22))
                                    .foregroundStyle(VGTheme.warmWhite)
                                    .lineSpacing(2)

                                Text(season.heroSubtitle)
                                    .font(.caption.weight(.light))
                                    .foregroundStyle(VGTheme.warmWhite)
                                    .lineSpacing(3)
                            }
                            .padding(20)
                        }
                        .frame(height: 148)

                        // Stats row
                        VStack(spacing: 12) {
                            HStack {
                                ForEach([("Day 1", "Starts"), ("\(season.heroDurationDays)", "Days")], id: \.0) { val, label in
                                    VStack(spacing: 2) {
                                        Text(val)
                                            .font(Font.custom("Georgia", size: 22))
                                            .foregroundStyle(VGTheme.clay)
                                        Text(label.uppercased())
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(VGTheme.muted)
                                            .kerning(1)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                            }

                            Text("One check-in a day, at your own pace.")
                                .font(.caption)
                                .foregroundStyle(VGTheme.muted)
                        }
                        .padding(20)
                        .background(VGTheme.warmWhite)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(color: VGTheme.clay.opacity(0.12), radius: 24, y: 4)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(season.heroAccessibilityLabel)

                    Spacer(minLength: 120)
                }
                .padding(.horizontal, 28)
                .padding(.top, 16)
            }

            // Buttons
            VStack(spacing: 8) {
                Button(action: join) {
                    Text("Join the challenge")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(VGTheme.terra)
                        .foregroundStyle(VGTheme.warmWhite)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                Button(action: advance) {
                    Text("Set my own goal first")
                        .font(.callout)
                        .foregroundStyle(VGTheme.muted)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 36)
            .background(
                VGTheme.sandLight
                    .ignoresSafeArea(edges: .bottom)
                    .shadow(color: VGTheme.sandMid.opacity(0.6), radius: 8, y: -4)
            )
        }
        .navigationBarHidden(true)
    }

    private func join() {
        challengeVM.joinHeroChallenge(for: season, context: modelContext)
        advance()
    }

    private func advance() {
        onSkip()
    }
}
