//
//  ContentView.swift
//  oig
//

import SwiftUI
import FirebaseAuth

struct ContentView: View {
    @Environment(AuthService.self) private var auth
    @State private var showingUsers = false
    @State private var showingFeed = false

    var body: some View {
        Group {
            if let uid = auth.user?.uid {
                ProfileView(uid: uid)
            } else {
                ProgressView()
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Sign Out") {
                    try? auth.signOut()
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingFeed = true
                } label: {
                    Image(systemName: "newspaper")
                }
                .accessibilityLabel("Feed")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingUsers = true
                } label: {
                    Image(systemName: "person.2")
                }
                .accessibilityLabel("People")
            }
        }
        .sheet(isPresented: $showingUsers) {
            UsersSheet()
        }
        .sheet(isPresented: $showingFeed) {
            FeedSheet()
        }
    }
}
