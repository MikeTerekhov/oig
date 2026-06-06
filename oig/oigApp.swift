//
//  oigApp.swift
//  oig
//
//  Created by Mike Terekhov on 6/2/26.
//

import SwiftUI
import FirebaseCore
import FirebaseAuth

@main
struct YourApp: App {
    @State private var auth: AuthService
    @State private var profiles = UserProfileService()
    @State private var posts = PostService()

    init() {
        FirebaseApp.configure()
        _auth = State(initialValue: AuthService())
    }

    var body: some Scene {
        WindowGroup {
            rootView
                .environment(auth)
                .environment(profiles)
                .environment(posts)
                .task(id: auth.user?.uid) {
                    if let uid = auth.user?.uid {
                        profiles.startListening(uid: uid)
                    } else {
                        profiles.stopListening()
                    }
                }
        }
    }

    @ViewBuilder
    private var rootView: some View {
        if auth.user == nil {
            SignInView()
        } else if profiles.isLoading {
            ProgressView()
        } else if profiles.profile == nil {
            UsernameSetupView()
        } else {
            NavigationStack {
                ContentView()
            }
        }
    }
}
