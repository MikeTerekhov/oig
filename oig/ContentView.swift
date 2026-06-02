//
//  ContentView.swift
//  oig
//
//  Created by Mike Terekhov on 6/2/26.
//

import SwiftUI
import FirebaseAuth

struct ContentView: View {
    @Environment(AuthService.self) private var auth

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("Hello, world!")
            if let email = auth.user?.email {
                Text("Signed in as \(email)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Button("Sign Out") {
                try? auth.signOut()
            }
            .buttonStyle(.bordered)
        }
        .padding()
    }
}
