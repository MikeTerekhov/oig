//
//  UserProfileService.swift
//  oig
//

import Foundation
import FirebaseFirestore

@Observable
final class UserProfileService {
    private(set) var profile: UserProfile?
    private(set) var isLoading = false

    private var listener: ListenerRegistration?
    private var listeningUID: String?

    private var db: Firestore { Firestore.firestore() }

    func startListening(uid: String) {
        guard listeningUID != uid else { return }
        stopListening()
        listeningUID = uid
        isLoading = true
        listener = db.collection("users").document(uid).addSnapshotListener { [weak self] snapshot, _ in
            Task { @MainActor in
                guard let self else { return }
                self.profile = try? snapshot?.data(as: UserProfile.self)
                self.isLoading = false
            }
        }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
        listeningUID = nil
        profile = nil
        isLoading = false
    }

    func fetchAllProfiles() async throws -> [UserProfile] {
        let snapshot = try await db.collection("users")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: UserProfile.self) }
    }

    func isUsernameAvailable(_ username: String) async throws -> Bool {
        let normalized = username.lowercased()
        let doc = try await db.collection("usernames").document(normalized).getDocument()
        return !doc.exists
    }

    func claim(username: String, uid: String, email: String?) async throws {
        let normalized = username.lowercased()
        let batch = db.batch()

        let usernameDoc = db.collection("usernames").document(normalized)
        var usernameData: [String: Any] = ["uid": uid]
        if let email { usernameData["email"] = email }
        batch.setData(usernameData, forDocument: usernameDoc)

        let userDoc = db.collection("users").document(uid)
        batch.setData([
            "uid": uid,
            "username": normalized,
            "bio": "",
            "createdAt": FieldValue.serverTimestamp()
        ], forDocument: userDoc)

        try await batch.commit()
    }

    func emailForUsername(_ username: String) async throws -> String? {
        let normalized = username.lowercased()
        let doc = try await db.collection("usernames").document(normalized).getDocument()
        return doc.data()?["email"] as? String
    }

    func fetchProfile(uid: String) async throws -> UserProfile? {
        let doc = try await db.collection("users").document(uid).getDocument()
        return try? doc.data(as: UserProfile.self)
    }

    func updateBio(_ bio: String, uid: String) async throws {
        try await db.collection("users").document(uid).updateData(["bio": bio])
    }

    func isFollowing(targetUid: String, byUid: String) async throws -> Bool {
        let doc = try await db.collection("users").document(byUid)
            .collection("following").document(targetUid).getDocument()
        return doc.exists
    }

    func follow(targetUid: String, byUid: String) async throws {
        let batch = db.batch()
        let timestamp: [String: Any] = ["createdAt": FieldValue.serverTimestamp()]

        let followingDoc = db.collection("users").document(byUid)
            .collection("following").document(targetUid)
        batch.setData(timestamp, forDocument: followingDoc)

        let followerDoc = db.collection("users").document(targetUid)
            .collection("followers").document(byUid)
        batch.setData(timestamp, forDocument: followerDoc)

        try await batch.commit()
    }

    func followerCount(uid: String) async throws -> Int {
        let query = db.collection("users").document(uid).collection("followers")
        let snapshot = try await query.count.getAggregation(source: .server)
        return snapshot.count.intValue
    }

    func followingCount(uid: String) async throws -> Int {
        let query = db.collection("users").document(uid).collection("following")
        let snapshot = try await query.count.getAggregation(source: .server)
        return snapshot.count.intValue
    }

    func fetchFollowerUIDs(uid: String) async throws -> [String] {
        let snapshot = try await db.collection("users").document(uid)
            .collection("followers").getDocuments()
        return snapshot.documents.map { $0.documentID }
    }

    func fetchFollowingUIDs(uid: String) async throws -> [String] {
        let snapshot = try await db.collection("users").document(uid)
            .collection("following").getDocuments()
        return snapshot.documents.map { $0.documentID }
    }

    func fetchProfiles(uids: [String]) async throws -> [UserProfile] {
        try await withThrowingTaskGroup(of: UserProfile?.self) { group in
            for uid in uids {
                group.addTask { try await self.fetchProfile(uid: uid) }
            }
            var results: [UserProfile] = []
            for try await profile in group {
                if let profile { results.append(profile) }
            }
            return results
        }
    }

    func unfollow(targetUid: String, byUid: String) async throws {
        let batch = db.batch()

        let followingDoc = db.collection("users").document(byUid)
            .collection("following").document(targetUid)
        batch.deleteDocument(followingDoc)

        let followerDoc = db.collection("users").document(targetUid)
            .collection("followers").document(byUid)
        batch.deleteDocument(followerDoc)

        try await batch.commit()
    }
}
