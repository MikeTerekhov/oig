# oig

A pseudo-Instagram social app for iOS, built with **SwiftUI** and **Firebase**. Users sign in, claim a unique username, set up a profile, share text posts to a shared feed, and follow one another.

> Built incrementally as a learning project, using modern Swift concurrency (`async`/`await`) and the `@Observable` macro — no Combine, no view models boilerplate.

## Features

- **Authentication** — email/password sign-up and sign-in via Firebase Auth.
- **Username sign-in** — sign in with either your email or your username (usernames are resolved to their email behind the scenes).
- **Unique usernames** — usernames are claimed atomically and checked for availability before sign-up completes.
- **Profiles** — each user has a username, an editable bio, and follower/following counts.
- **Posts & feed** — create text posts and view a reverse-chronological feed of everyone's posts.
- **Follow graph** — follow and unfollow users; follower/following lists and counts are backed by Firestore subcollections and aggregation queries.

## Tech stack

| Layer | Technology |
| --- | --- |
| UI | SwiftUI |
| State | `@Observable` + `@Environment` dependency injection |
| Concurrency | Swift `async`/`await`, `TaskGroup` |
| Auth | Firebase Authentication |
| Database | Cloud Firestore |

## Architecture

State is held in three `@Observable` services injected into the SwiftUI environment at the app root:

- **`AuthService`** — wraps Firebase Auth; publishes the current `User` via an auth state listener.
- **`UserProfileService`** — manages the signed-in user's profile (live snapshot listener), username claiming, bio updates, and the follow graph.
- **`PostService`** — creates posts and fetches the feed.

The root view (`oigApp`) routes between sign-in, username setup, and the main app based on auth and profile state.

### Firestore data model

```
users/{uid}                     → { uid, username, bio, createdAt }
  followers/{followerUid}       → { createdAt }
  following/{followedUid}       → { createdAt }
usernames/{username}            → { uid, email }   // uniqueness index + username→email lookup
posts/{postId}                  → { uid, username, text, createdAt }
```

## Getting started

### Prerequisites

- Xcode 16 or later
- An iOS 17+ deployment target (uses the `@Observable` macro and modern SwiftUI APIs)
- A Firebase project

### Setup

1. **Clone the repo**
   ```sh
   git clone <your-repo-url>
   cd oig
   ```

2. **Create a Firebase project** at the [Firebase Console](https://console.firebase.google.com/).
   - Enable **Authentication → Email/Password**.
   - Create a **Cloud Firestore** database.

3. **Add your Firebase config.** Download `GoogleService-Info.plist` from your Firebase project and drop it into the `oig/` folder (next to the Swift source files).

   > ⚠️ This file is intentionally **gitignored** — it holds your project's configuration and should not be committed.

4. **Open and run.** Open `oig.xcodeproj` in Xcode, select a simulator or device, and run.

### Suggested Firestore rules

For a public demo you'll want rules that let signed-in users read the feed and profiles while protecting each user's own data. Start from the Firestore console's authenticated-users template and tighten from there.

## Roadmap

- [ ] Likes and comments on posts
- [ ] Image posts
- [ ] Push notifications

## License

Personal learning project — no license specified.
