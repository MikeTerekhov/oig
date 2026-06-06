//
//  PostService.swift
//  oig
//

import Foundation
import FirebaseFirestore

@Observable
final class PostService {
    private var db: Firestore { Firestore.firestore() }

    func createPost(text: String, uid: String, username: String) async throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let data: [String: Any] = [
            "uid": uid,
            "username": username,
            "text": trimmed,
            "createdAt": FieldValue.serverTimestamp()
        ]
        _ = try await db.collection("posts").addDocument(data: data)
    }

    func fetchFeed(limit: Int = 50) async throws -> [Post] {
        let snapshot = try await db.collection("posts")
            .order(by: "createdAt", descending: true)
            .limit(to: limit)
            .getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: Post.self) }
    }
}
