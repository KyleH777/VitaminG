import SwiftUI

// MARK: - AIConsentSheet

/// Asks permission before any goal titles are sent to the AI service (App Review 5.1.2(i)).
/// Names the recipient (Anthropic), says exactly what is sent, and offers an equal "Not Now".
/// The choice is stored via AIConsent.storageKey and can be changed later in Settings.
struct AIConsentSheet: View {

    @Environment(\.dismiss) private var dismiss
    @AppStorage(AIConsent.storageKey) private var consentRaw: String = AIConsent.Status.undecided.rawValue

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 40))
                        .foregroundStyle(VGTheme.accentTerra)
                        .accessibilityHidden(true)

                    Text("Personalize with AI")
                        .font(VGTheme.serif(30))
                        .foregroundStyle(VGTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)

                    Text(AIConsent.disclosure)
                        .font(.body)
                        .foregroundStyle(VGTheme.textSecondary)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Without it, you still get a daily quote and a set of starter goals. You can change this any time in Settings.")
                        .font(.callout)
                        .foregroundStyle(VGTheme.textMuted)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)

                    if let url = URL(string: AppLinks.privacyPolicyURLString) {
                        Link("Read the Privacy Policy", destination: url)
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(VGTheme.accentTerra)
                            .frame(minHeight: 44)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 24)
                .padding(.bottom, 16)
            }
            .background(VGTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 8) {
                    Button {
                        consentRaw = AIConsent.Status.granted.rawValue
                        dismiss()
                    } label: {
                        Text("Allow")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(VGTheme.warmWhite)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(VGTheme.accentTerra)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)

                    Button {
                        consentRaw = AIConsent.Status.declined.rawValue
                        dismiss()
                    } label: {
                        Text("Not Now")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(VGTheme.accentTerra)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(VGTheme.background)
            }
        }
    }
}

#Preview {
    AIConsentSheet()
}
