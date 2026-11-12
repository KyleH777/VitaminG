import SwiftUI

// MARK: - StoreLoadErrorView

/// Shown when PersistenceBootstrap cannot open the SwiftData store at launch.
/// Offers a retry (re-opens the same store — nothing is deleted) and a support email link.
struct StoreLoadErrorView: View {
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "externaldrive.badge.exclamationmark")
                .font(.system(size: 56))
                .foregroundStyle(VGTheme.accentTerra)
                .accessibilityHidden(true)

            Text("We couldn't open your data")
                .font(VGTheme.serif(24))
                .foregroundStyle(VGTheme.textPrimary)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Text("Your goals are still on this device — nothing has been deleted. Try again in a moment. If it keeps happening, let us know and we'll help.")
                .font(.callout)
                .foregroundStyle(VGTheme.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button("Try Again", action: onRetry)
                .buttonStyle(.borderedProminent)
                .tint(VGTheme.accentTerra)
                .frame(minHeight: 44)

            if let url = URL(string: SettingsView.supportMailtoURLString) {
                Link("Contact Support", destination: url)
                    .font(.callout)
                    .foregroundStyle(VGTheme.accentTerra)
                    .frame(minHeight: 44)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(VGTheme.background)
    }
}

#Preview {
    StoreLoadErrorView(onRetry: {})
}
