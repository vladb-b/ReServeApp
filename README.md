# RallyAI

![RallyAI hero](docs/readme/reserve-hero.png)

RallyAI is an AI-powered community platform that turns local tennis courts into thriving communities. It helps players find compatible people nearby, build healthy play habits, and get back on court more often.

This repository contains the RallyAI SwiftUI app for iPhone and Apple Watch. The current build pairs local court discovery with AI-assisted compatibility cues, a reservation flow, and a watch companion focused on quick next-rally context and navigation.

## Experience

1. Browse nearby tennis communities from the iPhone app
2. Compare compatibility and active-player cues
3. Ask RallyAI for a smarter match using text or the voice-style prompt control
4. Reserve the rally window
5. Mirror the next rally on Apple Watch and open navigation from the wrist

## What is included

- iPhone home, court detail, rally reservation, and confirmation flows
- Apple Watch companion with watch-first next-rally cards and map handoff
- Shared rally state with WatchConnectivity sync
- Design-system driven dark UI and bundled local assets
- Local-only reservation service for safe prototype testing
- Local RallyAI search ranking that can be replaced with a remote AI service later

## Project structure

- `/ReServeApp` - iPhone app assets
- `/reserveappwatch Watch App` - Apple Watch app and watch assets
- `/BookingManager.swift` - shared rally reservation state
- `/BookingCheckoutService.swift` - reservation and payment-provider boundary
- `/BookingEventStore.swift` - local event log for debugging reservation state
- `/HomeView.swift` - home experience, RallyAI search entry point, and local intent ranking
- `/CourtDetailView.swift` - court profile and reservation flow
- `/ReserveSyncCoordinator.swift` - iPhone/watch sync
- `/ReserveDesign.swift` - shared design tokens

## Running the app

1. Open `ReServeApp.xcodeproj`
2. Run the `ReServeApp` scheme on an iPhone simulator
3. Run the `reserveappwatch Watch App` scheme on a paired watch simulator

For physical iPhone builds, keep automatic signing enabled for both the iPhone app and Watch app targets.

## Collaborating today

For product, design, and vibe-coded changes, start by describing the user behavior. Then make the smallest SwiftUI change in the relevant screen and verify it in Simulator.

- Product and UX work should start in `HomeView.swift`, `CourtDetailView.swift`, and `reserveappwatch Watch App/ContentView.swift`.
- Shared app data and sample courts live in `Models.swift`.
- Shared colors, image helpers, and watch spacing tokens live in `ReserveDesign.swift`.
- Keep assets local in `Assets.xcassets`; do not depend on Figma-hosted images at runtime.
- Keep the watch focused on glanceable rally context and navigation. The iPhone owns deeper discovery and reservation.
- Keep generated notes, research drafts, and throwaway experiments out of commits unless they are intentionally product-facing.

Run this before pushing code changes:

```sh
xcodebuild -project ReServeApp.xcodeproj -scheme ReServeApp -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/ReServeAppVerify build
```

## Extension points

### Reservations and payments

`BookingCheckoutServicing` is the app-side boundary for reservation and payment adapters. The checked-in implementation is `LocalReservationCheckoutService`, which creates local prototype state only. Future live providers should implement the same protocol and be injected from `ReServeApp.swift`.

Live payment adapters must be backend-backed. The app should request a reservation or checkout session from a trusted server, return only the minimum client-safe data needed to continue, and confirm the booking after server-side verification.

### RallyAI search and voice

`HomeView.swift` contains a local RallyAI search engine for prompt chips, voice-style intent simulation, and court ranking. It is intentionally local for the prototype. A production AI or speech service should replace that boundary without changing the surrounding SwiftUI layout.

## Security posture

- This build contains no payment secret keys, AI service keys, webhook secrets, or live payment credentials.
- The reservation flow is local-only and uses `LocalReservationCheckoutService` for prototype state changes.
- Do not add secret keys to source files, asset catalogs, README examples, or Xcode build settings.
- Live payments must go through a backend that creates payment sessions, verifies webhooks, and confirms reservations server-side.
- Client logs should never include credentials, tokens, webhook payloads, or personally sensitive payment details.
- Apple Watch should not initiate payments in the current architecture.
