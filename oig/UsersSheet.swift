//
//  UsersSheet.swift
//  oig
//

import SwiftUI

struct UsersSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(UserProfileService.self) private var profiles

    @State private var users: [UserProfile] = []
    @State private var loadState: LoadState = .loading

    enum LoadState {
        case loading
        case loaded
        case failed(String)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("People")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") { dismiss() }
                    }
                }
                .task {
                    do {
                        users = try await profiles.fetchAllProfiles()
                        loadState = .loaded
                    } catch {
                        loadState = .failed(error.localizedDescription)
                    }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch loadState {
        case .loading:
            ProgressView()
        case .failed(let message):
            Text("Failed to load: \(message)")
                .foregroundStyle(.red)
                .font(.footnote)
                .padding()
        case .loaded:
            if users.isEmpty {
                Text("No users yet")
                    .foregroundStyle(.secondary)
                    .padding()
            } else {
                List(users, id: \.uid) { user in
                    NavigationLink {
                        ProfileView(uid: user.uid)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("@\(user.username)")
                                if let createdAt = user.createdAt {
                                    Text(createdAt, format: .dateTime.year().month().day())
                                        .foregroundStyle(.secondary)
                                        .font(.caption)
                                }
                            }
                            Spacer()
                            FollowRowButton(uid: user.uid)
                        }
                    }
                }
            }
        }
    }
}
