//
//  FollowRowButton.swift
//  oig
//

import SwiftUI
import FirebaseAuth

struct FollowRowButton: View {
    let uid: String

    @Environment(AuthService.self) private var auth
    @Environment(UserProfileService.self) private var profiles

    @State private var state: ButtonState = .loading
    @State private var working = false
    @State private var loadError: String?
    @State private var showingErrorAlert = false

    enum ButtonState {
        case loading
        case selfHidden
        case error
        case notFollowing
        case following
    }

    var body: some View {
        Group {
            switch state {
            case .loading:
                ProgressView().controlSize(.small)
            case .selfHidden:
                EmptyView()
            case .error:
                Button {
                    showingErrorAlert = true
                } label: {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
                .buttonStyle(.borderless)
            case .notFollowing:
                Button("Follow") {
                    Task { await toggle() }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(working)
            case .following:
                Button("Following") {
                    Task { await toggle() }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(working)
            }
        }
        .task {
            guard let currentUid = auth.user?.uid, currentUid != uid else {
                state = .selfHidden
                return
            }
            do {
                let isFollowing = try await profiles.isFollowing(targetUid: uid, byUid: currentUid)
                state = isFollowing ? .following : .notFollowing
            } catch {
                loadError = error.localizedDescription
                state = .error
            }
        }
        .alert("Follow unavailable", isPresented: $showingErrorAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(loadError ?? "Unknown error")
        }
    }

    private func toggle() async {
        guard let currentUid = auth.user?.uid else { return }
        let previous = state
        let target: ButtonState = state == .following ? .notFollowing : .following
        working = true
        state = target
        do {
            if target == .following {
                try await profiles.follow(targetUid: uid, byUid: currentUid)
            } else {
                try await profiles.unfollow(targetUid: uid, byUid: currentUid)
            }
        } catch {
            state = previous
        }
        working = false
    }
}
