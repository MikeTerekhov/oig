//
//  Post.swift
//  oig
//

import Foundation
import FirebaseFirestore

struct Post: Codable, Identifiable {
    @DocumentID var id: String?
    var uid: String
    var username: String
    var text: String
    var createdAt: Date?
}
