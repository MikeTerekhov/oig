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
}
