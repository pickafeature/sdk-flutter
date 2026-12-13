# Changelog

## 1.2.2

- Support chat: the message field no longer picks up a filled background from the app's theme (an app with `inputDecorationTheme(filled: true)` got a box inside the field; in dark mode its text could not be read).
- New `PickAFeatureConfig.onPrimaryColor`: the text and icon color on the primary color (offer and link buttons, the user's own bubbles, the send button). Left null, the SDK picks white or black by contrast as before.
- New `PickAFeatureConfig.buttonTextStyle`: merged over the support chat's button labels (default 15pt semi-bold).

## 1.2.1

- Support chat shows three animated dots while an answer is being written, and picks the answer up faster.
- Support chat can take a photo with the camera: set `PickAFeatureSupport.cameraEnabled = true` (iOS needs `NSCameraUsageDescription` in Info.plist).

## 1.2.0

- New: in-app support chat. `PickAFeatureSupport.configure()` once at startup, `PickAFeatureSupport.openChat(context)` from your own button, `PickAFeatureSupport.unreadCount` for a badge.
- Users can send text and photos; your team answers from the dashboard or from Telegram.
- Your team can send cards: an offer that opens your own paywall (`paywalls` + `onPaywall`), a review request (`onReview`) and a link.
- Optional push for replies: `setPushToken()` with the device's FCM token and `handlePush()` for received and tapped notifications.
- The chat's texts follow the app's language: 33 languages built in, `SupportStrings` to override.
- New dependencies: `image_picker`, `url_launcher`.

## 1.1.2

- Fix: empty-state text on the list screen ran edge to edge; it now has horizontal padding.

## 1.1.1

- The `Reply` action shows on team comments only: users answer the team, not each other.

## 1.1.0

- Users can answer inside a comment thread: a `Reply` action on each top-level comment, a "Replying to Team/User" line above the composer, and `addComment` takes an optional `parentId`. Threads stay one level deep.

## 1.0.7

- New `In progress` tab between `Planned` and `Completed`, so users can see what is being built right now. The first tab is now called `Planned` (was `Approved`). Older SDK versions keep working unchanged.

## 1.0.6

- Team replies to a specific comment show indented under it (one level). `Comment` gains `parentId` and `isReply`.

## 1.0.5

- Show a `Team` badge on feature requests the project owner posted from the dashboard and on their replies in the comments, so users can tell them apart from other users' posts. `FeatureRequest` and `Comment` gain an `authorType` field (`user` | `admin`) and an `isTeam` getter.
- Team posts sort to the top of the list, then everything by upvotes as before.
- Requests now send an `x-sdk-version` header. Older SDK versions keep working: the server prefixes team posts and replies with `Team:` for them instead of relying on the badge.

## 1.0.4

- Report the platform (`ios`, `android`, `web`, `macos`, ...) with submissions, votes, and comments so the dashboard can show per-platform statistics. No API or UI changes.

## 1.0.3

- Fix: broken `thumb_up` icon and resulting Row overflow on every feature card. The icon was referenced via the old package name (`packages/wishkit/...`) and never resolved after the rebrand.
- Fix: default `PickAFeatureScreen` title showed `WishKit` when `customTitle` was not set. Now defaults to `Feature requests`.

## 1.0.2

- Docs polish (README, CHANGELOG, pubspec description).

## 1.0.1

- Dropped unused dependencies: `device_info_plus`, `package_info_plus`, `url_launcher`. Smaller install footprint and no out-of-date transitive constraints.

## 1.0.0

First public release.

- Drop-in `PickAFeatureScreen` widget - list, vote, and submit feature requests
- Submission form (`FeatureRequestScreen`) with separate title + description fields
- Programmatic API: `getFeedbackRequests()`, `upvoteFeedback()`
- User identity: `updateUser({email, name})` attaches the user's email to future feedback submissions so requests can be attributed in the dashboard
- Anonymous device fallback - auto-generated UUID persisted with `shared_preferences` for users who don't sign in
- Theming via `PickAFeatureConfig` - colors, border radius, custom copy, optional email field
- Configurable base URL for self-hosted backends
- Typed errors via `ApiException` - `isAuthError`, `isRateLimit`, `isNetworkError`, `retryAfter`
- Demo mode (`PickAFeatureConfig.demoMode`) for offline development
