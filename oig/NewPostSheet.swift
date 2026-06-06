//
//  NewPostSheet.swift
//  oig
//

import SwiftUI
import FirebaseAuth

struct NewPostSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AuthService.self) private var auth
    @Environment(UserProfileService.self) private var profiles
    @Environment(PostService.self) private var posts

    @State private var text = ""
    @State private var isPosting = false
    @State private var errorMessage: String?

    private var canPost: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isPosting
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                TextField("What's on your mind?", text: $text, axis: .vertical)
                    .lineLimit(5...)
                    .textFieldStyle(.roundedBorder)

                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                        .font(.footnote)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("New Post")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .disabled(isPosting)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Post") {
                        Task { await submit() }
                    }
                    .disabled(!canPost)
                }
            }
        }
    }

    private func submit() async {
        guard let uid = auth.user?.uid, let username = profiles.profile?.username else {
            errorMessage = "Profile not loaded"
            return
        }
        isPosting = true
        errorMessage = nil
        do {
            try await posts.createPost(text: text, uid: uid, username: username)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isPosting = false
    }
}
