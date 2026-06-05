//
//  ProfileView.swift
//  oig
//

import SwiftUI
import FirebaseAuth

struct ProfileView: View {
    let uid: String

    @Environment(AuthService.self) private var auth
    @Environment(UserProfileService.self) private var profiles

    @State private var fetched: UserProfile?
    @State private var loadState: LoadState = .loading
    @State private var bioDraft = ""
    @State private var isEditing = false
    @State private var isSaving = false
    @State private var saveError: String?
    @State private var followState: FollowState = .unknown
    @State private var togglingFollow = false
    @State private var followerCount: Int?
    @State private var followingCount: Int?
    @State private var presentedList: FollowListSheet.Kind?

    enum LoadState {
        case loading
        case loaded
        case failed(String)
    }

    enum FollowState {
        case unknown
        case notFollowing
        case following
    }

    private var isCurrentUser: Bool { auth.user?.uid == uid }

    private var displayed: UserProfile? {
        isCurrentUser ? profiles.profile : fetched
    }

    var body: some View {
        Group {
            if let profile = displayed {
                content(profile)
            } else {
                switch loadState {
                case .loading:
                    ProgressView()
                case .failed(let message):
                    Text("Failed to load: \(message)")
                        .foregroundStyle(.red)
                        .font(.footnote)
                case .loaded:
                    Text("Profile not found")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .navigationTitle(displayed.map { "@\($0.username)" } ?? "Profile")
        .task {
            if isCurrentUser {
                loadState = .loaded
            } else {
                do {
                    fetched = try await profiles.fetchProfile(uid: uid)
                    loadState = .loaded
                } catch {
                    loadState = .failed(error.localizedDescription)
                }
            }
            await loadFollowState()
            await loadCounts()
        }
        .sheet(item: $presentedList) { kind in
            FollowListSheet(uid: uid, kind: kind)
        }
    }

    @ViewBuilder
    private func content(_ profile: UserProfile) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            if let createdAt = profile.createdAt {
                Text("Joined \(createdAt, format: .dateTime.month(.wide).year())")
                    .foregroundStyle(.secondary)
                    .font(.footnote)
            }

            countsRow

            if !isCurrentUser {
                followButton
            }

            if isCurrentUser && isEditing {
                VStack(alignment: .leading, spacing: 8) {
                    TextField("Bio", text: $bioDraft, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(3...6)
                    HStack {
                        Button("Save") {
                            Task { await saveBio() }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(isSaving)

                        Button("Cancel") {
                            bioDraft = profile.bio
                            isEditing = false
                            saveError = nil
                        }
                        .buttonStyle(.bordered)
                        .disabled(isSaving)
                    }
                    if let saveError {
                        Text(saveError)
                            .foregroundStyle(.red)
                            .font(.footnote)
                    }
                }
            } else {
                Text(profile.bio.isEmpty ? "No bio yet" : profile.bio)
                    .foregroundStyle(profile.bio.isEmpty ? .secondary : .primary)

                if isCurrentUser {
                    Button("Edit bio") {
                        bioDraft = profile.bio
                        saveError = nil
                        isEditing = true
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    @ViewBuilder
    private var countsRow: some View {
        HStack(spacing: 24) {
            countButton(value: followerCount, label: "Followers") {
                presentedList = .followers
            }
            countButton(value: followingCount, label: "Following") {
                presentedList = .following
            }
        }
    }

    @ViewBuilder
    private func countButton(value: Int?, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                if let value {
                    Text("\(value)").font(.headline)
                } else {
                    Text("–").font(.headline).foregroundStyle(.secondary)
                }
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var followButton: some View {
        switch followState {
        case .unknown:
            ProgressView().controlSize(.small)
        case .notFollowing:
            Button("Follow") {
                Task { await toggleFollow() }
            }
            .buttonStyle(.borderedProminent)
            .disabled(togglingFollow)
        case .following:
            Button("Following") {
                Task { await toggleFollow() }
            }
            .buttonStyle(.bordered)
            .disabled(togglingFollow)
        }
    }

    private func loadFollowState() async {
        guard !isCurrentUser, let currentUid = auth.user?.uid else { return }
        do {
            let following = try await profiles.isFollowing(targetUid: uid, byUid: currentUid)
            followState = following ? .following : .notFollowing
        } catch {
            followState = .unknown
        }
    }

    private func loadCounts() async {
        followerCount = try? await profiles.followerCount(uid: uid)
        followingCount = try? await profiles.followingCount(uid: uid)
    }

    private func toggleFollow() async {
        guard let currentUid = auth.user?.uid else { return }
        let previous = followState
        let target: FollowState = followState == .following ? .notFollowing : .following
        let delta = target == .following ? 1 : -1
        togglingFollow = true
        followState = target
        if let current = followerCount {
            followerCount = max(0, current + delta)
        }
        do {
            if target == .following {
                try await profiles.follow(targetUid: uid, byUid: currentUid)
            } else {
                try await profiles.unfollow(targetUid: uid, byUid: currentUid)
            }
        } catch {
            followState = previous
            if let current = followerCount {
                followerCount = max(0, current - delta)
            }
        }
        togglingFollow = false
    }

    private func saveBio() async {
        isSaving = true
        saveError = nil
        do {
            try await profiles.updateBio(bioDraft, uid: uid)
            isEditing = false
        } catch {
            saveError = error.localizedDescription
        }
        isSaving = false
    }
}
