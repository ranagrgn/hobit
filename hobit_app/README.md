# hobit — Habit Tracking and Reminder App

**MTM4681 Mobile Programming · Fall 2026**
Team: Duygu Eroğlu · Leyla Gülnur Gür · Rana Girgin

hobit helps university students build small, recurring habits: create a habit,
schedule reminders, check it off every day and watch the progress add up.
It works fully **offline** (local SQLite) and **synchronises** to Cloud Firestore
when a connection is available.

## Features

| Feature | Details | Course topics |
|---|---|---|
| Accounts | Email/password sign-up & login, Google sign-in, password reset | Firebase Auth, async, error handling |
| Habit management | Two-step creation (name + start date → frequency + reminder), edit, archive | Forms, validation, navigation, MVVM |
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
| Habit | habitId, ownerId, title, category, targetValue, repeatDays, reminderTime, reminderEnabled, startDate, updatedAt, isArchived |
| Completion | completionId (`habitId_yyyy-MM-dd`), habitId, localDate, achievedValue, completedAt, isDeleted, updatedAt |
| Sync metadata | `pendingSync` flag per record, `lastSyncedAt` per user |

Firestore layout: `users/{uid}`, `users/{uid}/habits/{habitId}`,
`users/{uid}/completions/{completionId}` — protected by `firestore.rules`
(each user can only access their own data).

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
flutter test      # date helpers, habit scheduling, streak calculation
flutter analyze
```

## Build

```bash
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```
