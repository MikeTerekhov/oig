//
//  SignInView.swift
//  oig
//

import SwiftUI

struct SignInView: View {
    @Environment(AuthService.self) private var auth
    @Environment(UserProfileService.self) private var profiles
    @State private var identifier = ""
    @State private var password = ""
    @State private var errorMessage: String?
    @State private var isWorking = false

    private var looksLikeEmail: Bool { identifier.contains("@") }

    var body: some View {
        VStack(spacing: 16) {
            Text("oig")
                .font(.largeTitle)
                .bold()

            TextField("Email or username", text: $identifier)
                .textContentType(.username)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)

            SecureField("Password", text: $password)
                .textContentType(.password)
                .textFieldStyle(.roundedBorder)

            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.footnote)
                    .multilineTextAlignment(.center)
            }

            HStack {
                Button("Sign In") {
                    Task { await perform(signIn) }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isWorking || identifier.isEmpty || password.isEmpty)

                Button("Sign Up") {
                    Task { await perform { try await auth.signUp(email: identifier, password: password) } }
                }
                .buttonStyle(.bordered)
                .disabled(isWorking || !looksLikeEmail || password.isEmpty)
            }

            if !looksLikeEmail && !identifier.isEmpty {
                Text("Sign up requires an email address")
                    .foregroundStyle(.secondary)
                    .font(.caption)
            }
        }
        .padding()
    }

    private func signIn() async throws {
        let emailToUse: String
        if looksLikeEmail {
            emailToUse = identifier
        } else {
            guard let lookedUp = try await profiles.emailForUsername(identifier) else {
                throw NSError(
                    domain: "oig.Auth",
                    code: 0,
                    userInfo: [NSLocalizedDescriptionKey: "No account found for that username"]
                )
            }
            emailToUse = lookedUp
        }
        try await auth.signIn(email: emailToUse, password: password)
    }

    private func perform(_ action: () async throws -> Void) async {
        isWorking = true
        errorMessage = nil
        do {
            try await action()
        } catch {
            errorMessage = error.localizedDescription
        }
        isWorking = false
    }
}
