//
//  FollowListSheet.swift
//  oig
//

import SwiftUI

struct FollowListSheet: View {
    enum Kind: Identifiable {
        case followers
        case following

        var id: Self { self }

        var title: String {
            switch self {
            case .followers: "Followers"
            case .following: "Following"
            }
        }

        var emptyMessage: String {
            switch self {
            case .followers: "No followers yet"
            case .following: "Not following anyone yet"
            }
        }
    }

    let uid: String
    let kind: Kind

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
                .navigationTitle(kind.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") { dismiss() }
                    }
                }
                .task { await load() }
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
                Text(kind.emptyMessage)
                    .foregroundStyle(.secondary)
                    .padding()
            } else {
                List(users, id: \.uid) { user in
                    NavigationLink {
                        ProfileView(uid: user.uid)
                    } label: {
                        HStack {
                            Text("@\(user.username)")
                            Spacer()
                            if let createdAt = user.createdAt {
                                Text(createdAt, format: .dateTime.year().month().day())
                                    .foregroundStyle(.secondary)
                                    .font(.footnote)
                            }
                        }
                    }
                }
            }
        }
    }

    private func load() async {
        do {
            let uids: [String]
            switch kind {
            case .followers:
                uids = try await profiles.fetchFollowerUIDs(uid: uid)
            case .following:
                uids = try await profiles.fetchFollowingUIDs(uid: uid)
            }
            users = try await profiles.fetchProfiles(uids: uids)
            loadState = .loaded
        } catch {
            loadState = .failed(error.localizedDescription)
        }
    }
}
