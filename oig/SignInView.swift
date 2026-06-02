//
//  SignInView.swift
//  oig
//

import SwiftUI

struct SignInView: View {
    @Environment(AuthService.self) private var auth
    @State private var email = ""
    @State private var password = ""
    @State private var errorMessage: String?
    @State private var isWorking = false

    var body: some View {
        VStack(spacing: 16) {
            Text("oig")
                .font(.largeTitle)
                .bold()

            TextField("Email", text: $email)
                .textContentType(.emailAddress)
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
                    Task { await perform { try await auth.signIn(email: email, password: password) } }
                }
                .buttonStyle(.borderedProminent)

                Button("Sign Up") {
                    Task { await perform { try await auth.signUp(email: email, password: password) } }
                }
                .buttonStyle(.bordered)
            }
            .disabled(isWorking || email.isEmpty || password.isEmpty)
        }
        .padding()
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
