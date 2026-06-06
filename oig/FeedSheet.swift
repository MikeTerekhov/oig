//
//  FeedSheet.swift
//  oig
//

import SwiftUI

struct FeedSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PostService.self) private var posts

    @State private var feed: [Post] = []
    @State private var loadState: LoadState = .loading
    @State private var composing = false

    enum LoadState {
        case loading
        case loaded
        case failed(String)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Feed")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Done") { dismiss() }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            composing = true
                        } label: {
                            Image(systemName: "square.and.pencil")
                        }
                        .accessibilityLabel("New post")
                    }
                }
                .task { await load() }
                .refreshable { await load() }
                .sheet(isPresented: $composing, onDismiss: {
                    Task { await load() }
                }) {
                    NewPostSheet()
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch loadState {
        case .loading:
            ProgressView()
        case .failed(let message):
            Text("Failed to load: \(message)")
                .foregroundStyle(.red)
                .font(.footnote)
                .padding()
        case .loaded:
            if feed.isEmpty {
                VStack(spacing: 8) {
                    Text("No posts yet")
                        .foregroundStyle(.secondary)
                    Button("Write the first one") {
                        composing = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                List(feed) { post in
                    NavigationLink {
                        ProfileView(uid: post.uid)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("@\(post.username)")
                                    .font(.subheadline.bold())
                                Spacer()
                                if let createdAt = post.createdAt {
                                    Text(createdAt, format: .relative(presentation: .numeric))
                                        .foregroundStyle(.secondary)
                                        .font(.caption)
                                }
                            }
                            Text(post.text)
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
    }

    private func load() async {
        do {
            feed = try await posts.fetchFeed()
            loadState = .loaded
        } catch {
            loadState = .failed(error.localizedDescription)
        }
    }
}
