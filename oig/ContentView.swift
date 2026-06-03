//
//  ContentView.swift
//  oig
//
//  Created by Mike Terekhov on 6/2/26.
//

import SwiftUI

struct ContentView: View {
    @Environment(AuthService.self) private var auth
    @Environment(UserProfileService.self) private var profiles
    @State private var existingUsers: [UserProfile] = []
    @State private var loadState: LoadState = .loading

    enum LoadState {
        case loading
        case loaded
        case failed(String)
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundStyle(.tint)
            if let profile = profiles.profile {
                Text("@\(profile.username)")
                    .font(.headline)
            }

            existingUsersList

            Button("Sign Out") {
                try? auth.signOut()
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .task {
            do {
                existingUsers = try await profiles.fetchAllProfiles()
                loadState = .loaded
            } catch {
                loadState = .failed(error.localizedDescription)
            }
        }
    }

    @ViewBuilder
    private var existingUsersList: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Existing users")
                .font(.headline)
            switch loadState {
            case .loading:
                ProgressView()
            case .failed(let message):
                Text("Failed to load: \(message)")
                    .foregroundStyle(.red)
                    .font(.footnote)
            case .loaded:
                if existingUsers.isEmpty {
                    Text("No users yet")
                        .foregroundStyle(.secondary)
                        .font(.footnote)
                } else {
                    List(existingUsers, id: \.uid) { user in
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
                    .listStyle(.plain)
                    .frame(maxHeight: 250)
                }
            }
        }
    }
}
