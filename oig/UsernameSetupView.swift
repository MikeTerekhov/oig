//
//  UsernameSetupView.swift
//  oig
//

import SwiftUI
import FirebaseAuth

struct UsernameSetupView: View {
    @Environment(AuthService.self) private var auth
    @Environment(UserProfileService.self) private var profiles

    @State private var username = ""
    @State private var availability: Availability = .idle
    @State private var errorMessage: String?
    @State private var isSubmitting = false

    enum Availability {
        case idle, checking, available, taken
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Pick a username")
                .font(.title2).bold()

            TextField("username", text: $username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
                .onChange(of: username) { _, newValue in
                    Task { await checkAvailability(newValue) }
                }

            availabilityLabel
                .font(.footnote)
                .frame(maxWidth: .infinity, alignment: .leading)

            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.footnote)
                    .multilineTextAlignment(.center)
            }

            Button("Continue") {
                Task { await submit() }
            }
            .buttonStyle(.borderedProminent)
            .disabled(availability != .available || isSubmitting)

            Spacer()

            Button("Sign out") {
                try? auth.signOut()
            }
            .buttonStyle(.bordered)
        }
        .padding()
    }

    @ViewBuilder
    private var availabilityLabel: some View {
        switch availability {
        case .idle:
            Text(" ")
        case .checking:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text("checking…").foregroundStyle(.secondary)
            }
        case .available:
            Text("✓ available").foregroundStyle(.green)
        case .taken:
            Text("✗ already taken").foregroundStyle(.red)
        }
    }

    private func checkAvailability(_ raw: String) async {
        let trimmed = raw.lowercased()
        if trimmed.isEmpty {
            availability = .idle
            errorMessage = nil
            return
        }
        availability = .checking
        errorMessage = nil
        try? await Task.sleep(for: .milliseconds(300))
        guard trimmed == username.lowercased() else { return }
        do {
            let available = try await profiles.isUsernameAvailable(trimmed)
            guard trimmed == username.lowercased() else { return }
            availability = available ? .available : .taken
        } catch {
            availability = .idle
            errorMessage = "Lookup failed: \(error.localizedDescription)"
        }
    }

    private func submit() async {
        guard let uid = auth.user?.uid else { return }
        isSubmitting = true
        errorMessage = nil
        do {
            try await profiles.claim(
                username: username.lowercased(),
                uid: uid,
                email: auth.user?.email
            )
            // snapshot listener will pick up the new profile and route us forward
        } catch {
            errorMessage = error.localizedDescription
            availability = .idle
        }
        isSubmitting = false
    }
}
