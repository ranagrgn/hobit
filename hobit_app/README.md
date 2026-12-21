# hobit — Habit Tracking and Reminder App

**MTM4681 Mobile Programming · Fall 2026 · Team # _(fill in)_**

| | Link |
|---|---|
| GitHub repository | _(paste the repo URL)_ |
| Demo video (~5 min) | _(Google Drive / OneDrive link, "anyone with the link can view")_ |
| Android APK | _(Drive link or GitHub Release)_ |
| Figma (wireframes, mockups, prototype) | _(Figma link)_ |

### Team and responsibilities

| Member | Platform | Responsibility |
|---|---|---|
| Rana Girgin | iOS / macOS | UI, navigation, calendar & statistics screens |
| Leyla Gülnur Gür | iOS / macOS | Firebase Auth, Firestore sync, duo streaks backend |
| Duygu Eroğlu | Windows / Android | Habit completion logic, notifications, permissions, reminder settings, Android tests |

hobit helps university students build small, recurring habits: create a habit,
schedule reminders, check it off every day and watch the progress add up.
It works fully **offline** (local SQLite) and **synchronises** to Cloud Firestore
when a connection is available.

## Features

| Feature | Details | Course topics |
|---|---|---|
| Accounts | Email/password sign-up & login, Google sign-in, password reset | Firebase Auth, async, error handling |
| Habit management | Two-step creation (name, priority, start date → frequency, reminder), edit, delete (swipe or menu, with undo) | Forms, validation, navigation, MVVM |
| Priorities | Low / Medium / High per habit; important habits are listed first | Model, sorting |
| Duo streaks | Invite a friend by email to a shared habit; both check in daily to grow a shared streak; invitations accepted on Home | Firestore real-time streams, security rules |
| Daily completion | Check / un-check habits per day, week strip, daily progress card | Provider, local DB |
| Reminders | Weekly repeating local notifications per selected weekday, weekly summary, test notification | Local notifications, permissions |
| Calendar | Month view of fully / partly completed days, perfect-day counter | Widgets, local queries |
| Progress | Weekly completion %, bar chart, current & best streak | State management, custom chart, animation |
| Sync | Offline-first; pending changes pushed to Firestore, last-write-wins merge on login / "Sync now" | Firestore, JSON |

## Screens

Login → Home → Add Habit (Step 1 / Step 2) · Calendar · Progress · Settings
(designs: Figma file “hobit – Wireframes / Mockups / Prototype”).

_Add screenshots here before the final submission:_
`docs/screenshots/login.png`, `home.png`, `add_habit_1.png`, `add_habit_2.png`, `calendar.png`, `progress.png`, `settings.png`

## Architecture (MVVM + Provider)

```
View (Flutter widgets)  ──user action──▶  ViewModel (ChangeNotifier)
        ▲                                        │
        └──────── notifyListeners() ◀────────────┤
                                                 ▼
                                    Repository (HabitRepository, AuthRepository, SettingsRepository)
                                       │                 │                    │
                              LocalDatabase (sqflite)  FirestoreService   NotificationService
```

* **Views** only display state and forward user actions.
* **ViewModels** hold screen state, validation, loading and error messages.
* **HabitRepository** is the single source of truth: writes go to SQLite first
  (offline-first), are flagged `pendingSync`, then pushed to Firestore.
  On sign-in / "Sync now" remote records are pulled and merged by `updatedAt`.
* **NotificationService** schedules/cancels reminders; no scheduling logic in screens.

```
lib/
├── core/            theme, colours, date helpers, HabitStats (pure logic)
├── models/          Habit, Completion, AppUser
├── data/
│   ├── local/       LocalDatabase (sqflite)
│   ├── remote/      FirestoreService
│   └── repositories/ AuthRepository, HabitRepository, SettingsRepository
├── services/        NotificationService
├── viewmodels/      Auth, Home, AddHabit, Calendar, Progress, Settings
└── views/           screens + widgets
```

## Data model

| Entity | Fields |
|---|---|
| User | uid, email, displayName |
| Habit | habitId, ownerId, title, category, priority, targetValue, repeatDays, reminderTime, reminderEnabled, startDate, updatedAt, isArchived, isDeleted, buddyId |
| Buddy (duo streak) | buddyId, members, memberNames, habitTitle, repeatDays, status (pending / active / declined / ended), invitedBy, checkins |
| Completion | completionId (`habitId_yyyy-MM-dd`), habitId, localDate, achievedValue, completedAt, isDeleted, updatedAt |
| Sync metadata | `pendingSync` flag per record, `lastSyncedAt` per user |

Firestore layout: `users/{uid}`, `users/{uid}/habits/{habitId}`,
`users/{uid}/completions/{completionId}`, `userLookup/{email}` (find friends by email),
`buddies/{buddyId}` (duo streaks: members, habit title, daily check-ins) — protected by
`firestore.rules` (each user can only access their own data; a duo streak only by its two members).

## Setup

Requirements: Flutter (stable), Android SDK, a Firebase project.

```bash
flutter pub get
dart pub global activate flutterfire_cli
flutterfire configure            # generates lib/firebase_options.dart
flutter run
```

Firebase console: enable **Email/Password** and **Google** sign-in, create a
**Firestore** database and publish `firestore.rules`. For Google sign-in on
Android add the debug SHA-1 (`cd android && ./gradlew signingReport`).
Detailed step-by-step guide (Turkish): [KURULUM.md](KURULUM.md).

## Tests

```bash
flutter test      # date helpers, habit scheduling, streaks, duo streaks, priorities
flutter analyze
```

## Build

```bash
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```
