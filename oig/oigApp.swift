//
//  oigApp.swift
//  oig
//
//  Created by Mike Terekhov on 6/2/26.
//

import SwiftUI
import FirebaseCore

@main
struct YourApp: App {
    @State private var auth: AuthService

    init() {
        FirebaseApp.configure()
        _auth = State(initialValue: AuthService())
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if auth.user == nil {
                    SignInView()
                } else {
                    NavigationView {
                        ContentView()
                    }
                }
            }
            .environment(auth)
        }
    }
}
