# Spark Pulse — iOS Focus App

An iOS focus and productivity app built around a state-detection engine instead of a task list. Instead of asking "what's on your to-do list," the app asks how your brain is running right now (Locked In, Scattered, Flat, or Overloaded) and routes you to a focus sprint, a recovery protocol, or a single next action based on that state.

Native SwiftUI app with a home-screen widget extension, Firebase backend, and StoreKit subscriptions.

## Tech Stack

- **Swift / SwiftUI** — app target, widget extension
- **WidgetKit + App Intents** — interactive home-screen widget (Live Activities-style timer, hydration tracker, schedule)
- **Firebase** — Firestore (sync), Auth (Sign in with Apple)
- **StoreKit 2** — subscription/premium gating
- **App Groups** — shared state between the main app and the widget extension
- **UserNotifications** — local reminders and session alerts

## Features

- **State Engine check-in** — a 3-second prompt (Locked In / Scattered / Flat / Overloaded) instead of a mood tracker, with micro-state refinement for ambiguous states
- **Recovery Ecosystem** — state-specific protocols with prescriptive steps, a "why" explanation, and curated app suggestions per state
- **Focus Sessions** — animated timer linked to a specific task, with sub-step tracking and a completion reward moment
- **Adaptive Planning** — task list filtered by current state/capacity instead of showing everything at once; movement reminders at fixed intervals
- **Hydration tracking** — time-of-day-paced water goal, synced to the home-screen widget
- **Home-screen widget** — live schedule (now/next), hydration progress, active task, and a rotating encouragement/fact line, built with WidgetKit and App Intents
- **Daily check-ins** — morning, midday, and evening, each under a minute, feeding a pattern-detection insight card
- **Cloud sync** — Firestore-backed sync so state, tasks, and check-in history carry across devices
- **Subscription gating** — StoreKit 2 for premium features

## Architecture Overview

```
SwiftUI Views (Features/*)
        │
        ▼
ViewModels / Services  ──────►  AppEnvironment (shared app state)
        │                              │
        ▼                              ▼
Firestore (CloudSyncManager,    StoreKitService (subscriptions)
FirestoreService, AuthService)
        │
        ▼
App Group (shared UserDefaults)
        │
        ▼
WidgetKit Extension (FocusLockWidget) — timeline provider reads
shared state, renders schedule / hydration / active task
```

Each feature lives under `PomodoroBlocker/Features/<name>/` (Timer, Dashboard, Calendar, Settings, Account, Stats, Profile, Ideas) with its own views and view models; cross-cutting services (sync, notifications, auth, gamification) live under `PomodoroBlocker/Services/`.

> Note: `GoogleService-Info.plist` is excluded from this repo (see `.gitignore`). A placeholder, `GoogleService-Info.example.plist`, shows the expected structure — drop in your own Firebase config to build.

## Screenshots

_Add screenshots of the state check-in, recovery view, dashboard, and widget here._
