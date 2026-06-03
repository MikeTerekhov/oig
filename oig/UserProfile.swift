//
//  UserProfile.swift
//  oig
//

import Foundation

struct UserProfile: Codable, Equatable {
    var uid: String
    var username: String
    var bio: String
    var createdAt: Date?
}
