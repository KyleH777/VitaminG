import SwiftUI
import SwiftData

// MARK: - ProfileEditSheet

/// Sheet for editing the user's display name with 50-char enforcement and character count.
/// Presented from ProfileView when user taps the pencil button.
/// Accepts ProfileViewModel by reference — not @State — so changes propagate back to ProfileView.
struct ProfileEditSheet: View {
    @Bindable var viewModel: ProfileViewModel

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        AvatarView(
                            displayName: viewModel.draftDisplayName.isEmpty ? viewModel.profile?.displayName : viewModel.draftDisplayName,
                            avatarColorHex: viewModel.profile?.avatarColorHex,
                            photoData: viewModel.profile?.photoData,
                            size: 64
                        )
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("Your name", text: $viewModel.draftDisplayName)
                            .font(.body).fontDesign(.rounded)
                            .onChange(of: viewModel.draftDisplayName) { _, newValue in
                                // Enforce 50-char max inline (T-07-04)
                                if newValue.count > ProfileViewModel.maxDisplayNameLength {
                                    viewModel.draftDisplayName = String(
                                        newValue.prefix(ProfileViewModel.maxDisplayNameLength)
                                    )
                                }
                            }

                        HStack {
                            Spacer()
                            Text("\(viewModel.draftDisplayName.count)/\(ProfileViewModel.maxDisplayNameLength)")
                                .font(.caption).fontDesign(.rounded)
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Display Name")
                } footer: {
                    Text(FeatureFlags.socialEnabled
                        ? "This name appears on your profile and is visible to anyone you share your profile with."
                        : "This is how Vitamin G greets you. Only you can see it.")
                        .font(.caption).fontDesign(.rounded)
                }

                if FeatureFlags.socialEnabled {
                    usernameSection
                    mottoSection
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Discard Changes") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if viewModel.validateAndSaveDisplayName(context: modelContext) {
                            _ = viewModel.validateAndSaveUsername(context: modelContext)
                            dismiss()
                        }
                    }
                    .fontWeight(.semibold)
                    .disabled(
                        viewModel.draftDisplayName
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                            .isEmpty
                    )
                }
            }
            .alert("", isPresented: $viewModel.showingValidationAlert) {
                Button("OK") {}
            } message: {
                Text(viewModel.validationErrorMessage)
            }
        }
    }

    // MARK: - Public Profile Fields (shown only with social features)

    private var usernameSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                TextField("username", text: $viewModel.draftUsername)
                    .font(.body)
                    .fontDesign(.rounded)
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.never)
                    .onChange(of: viewModel.draftUsername) { _, newValue in
                        if newValue.count > ProfileViewModel.maxUsernameLength {
                            viewModel.draftUsername = String(newValue.prefix(ProfileViewModel.maxUsernameLength))
                        }
                    }
                HStack {
                    Spacer()
                    Text("\(viewModel.draftUsername.count)/\(ProfileViewModel.maxUsernameLength)")
                        .font(.caption)
                        .fontDesign(.rounded)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Username")
        } footer: {
            Text("Lowercase letters, numbers, and underscores only. Leave blank to skip.")
                .font(.caption)
                .fontDesign(.rounded)
        }
    }

    private var mottoSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                TextField("Your motto", text: $viewModel.draftMotto, axis: .vertical)
                    .font(.body).fontDesign(.rounded)
                    .lineLimit(3...5)
                    .onChange(of: viewModel.draftMotto) { _, newValue in
                        if newValue.count > ProfileViewModel.maxMottoLength {
                            viewModel.draftMotto = String(newValue.prefix(ProfileViewModel.maxMottoLength))
                        }
                    }
                HStack {
                    Spacer()
                    Text("\(viewModel.draftMotto.count)/\(ProfileViewModel.maxMottoLength)")
                        .font(.caption).fontDesign(.rounded)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Motto")
        } footer: {
            Text(FeatureFlags.socialEnabled
                 ? "A short bio shown on your public profile."
                 : "A few words to live by. Only you can see this.")
                .font(.caption).fontDesign(.rounded)
        }
    }
}
