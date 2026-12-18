import SwiftUI
import UIKit

struct SettingsView: View {
    let dependencies: AppDependencies
    @EnvironmentObject private var coordinator: AppCoordinator
    @Environment(\.openURL) private var openURL
    @StateObject private var viewModel: SettingsViewModel
    @State private var showLogoutConfirm = false

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _viewModel = StateObject(
            wrappedValue: SettingsViewModel(
                appState: dependencies.appState,
                authService: dependencies.authService,
                biometricService: dependencies.biometricService,
                keychainService: dependencies.keychainService,
                notificationService: dependencies.notificationService
            )
        )
    }

    var body: some View {
        Form {
            Section("Appearance") {
                Picker("Theme", selection: Binding(
                    get: { viewModel.settings.appearanceMode },
                    set: { viewModel.setAppearanceMode($0) }
                )) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Security & Biometrics") {
                Toggle(isOn: Binding(
                    get: { viewModel.settings.biometricEnabled },
                    set: { newValue in
                        Task { await viewModel.toggleBiometricProtection(newValue) }
                    }
                )) {
                    Label(
                        "Protect with \(viewModel.settings.biometricCapability.kind.displayName)",
                        systemImage: viewModel.settings.biometricCapability.kind.systemImage
                    )
                }
                .disabled(!viewModel.settings.biometricCapability.isAvailable)
                .tint(AppColors.primary)

                if let reason = viewModel.settings.biometricCapability.unavailableReason,
                   !viewModel.settings.biometricCapability.isAvailable {
                    Text(reason)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }

                if viewModel.settings.biometricEnabled {
                    Toggle(isOn: Binding(
                        get: { viewModel.settings.lockOnBackground },
                        set: { viewModel.setLockOnBackground($0) }
                    )) {
                        Label("Lock When Returning From Background", systemImage: "lock.shield")
                    }
                    .tint(AppColors.primary)
                }
            }

            Section("Notifications") {
                HStack {
                    Text("Permission Status")
                    Spacer()
                    Text(viewModel.settings.notificationStatus.displayName)
                        .foregroundStyle(AppColors.textSecondary)
                }

                if viewModel.settings.notificationStatus == .notDetermined {
                    Button("Enable Notifications") {
                        Task { await viewModel.requestNotificationPermission() }
                    }
                    .foregroundStyle(AppColors.primary)
                } else if viewModel.settings.notificationStatus == .denied {
                    Button("Open iOS Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    }
                    .foregroundStyle(AppColors.secondary)
                }

                Toggle(isOn: Binding(
                    get: { viewModel.settings.privacyNotificationContent },
                    set: { newValue in
                        Task { await viewModel.setPrivacyNotificationContent(newValue) }
                    }
                )) {
                    Label("Hide Habit Titles in Notifications", systemImage: "eye.slash")
                }
                .tint(AppColors.primary)
            }

            Section("Account") {
                NavigationLink("Edit Profile Name", value: AppRoute.editProfile)
                NavigationLink("Archived Habits", value: AppRoute.archivedHabits)

                Button {
                    Task { await viewModel.sendPasswordReset() }
                } label: {
                    if viewModel.isSendingReset {
                        ProgressView()
                    } else {
                        Label("Send Password Reset Email", systemImage: "key.fill")
                    }
                }

                Button(role: .destructive) {
                    showLogoutConfirm = true
                } label: {
                    Label("Logout", systemImage: "rectangle.portrait.and.arrow.right")
                }
            }

            if let statusMessage = viewModel.statusMessage {
                Section {
                    Text(statusMessage)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.success)
                }
            }

            if let errorMessage = viewModel.errorMessage {
                Section {
                    Text(errorMessage)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.error)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppColors.background.ignoresSafeArea())
        .tint(AppColors.primary)
        .listRowBackground(AppColors.cardBackground)
        .listSectionSeparatorTint(AppColors.border)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadSettings()
        }
        .confirmationDialog("Logout of HabitFlow?", isPresented: $showLogoutConfirm, titleVisibility: .visible) {
            Button("Logout", role: .destructive) {
                Task { await coordinator.signOut() }
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}
