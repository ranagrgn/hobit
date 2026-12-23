# hobit: Habits, Payments and Appointments in One Place

**[Watch the hobit video on YouTube](https://youtu.be/KgtEZD_Voew)**

**GitHub repository:** https://github.com/ranagrgn/hobit

**Apple Watch preview (untested, separate branch):** https://github.com/ranagrgn/hobit/tree/apple-watch

hobit is a mobile app for everything you want to remember, from daily habits to monthly payments and one-time reservations. It is designed for university students who want their routines and important dates in one simple list. You choose when something is due, get a reminder, check it off and watch your progress grow. You can also keep a habit together with a friend.

| What you want to remember | How hobit helps |
| --- | --- |
| **Daily and weekly habits** | Drink 10 glasses of water a day, or go to the gym three days a week |
| **Monthly payments** | Get a reminder to pay your credit card bill on the 20th of every month |
| **Reservations and appointments** | Get a reminder on the day of a dinner reservation or a doctor's appointment |

hobit reminds you about payments and reservations. It does not make payments or bookings.

The app works without an internet connection and syncs with the cloud when you are back online.

**Course:** MTM4681 Mobile Programming · **Team 23**

## Features

### Payments, reservations and other dates

- **Every month:** choose a day of the month for bills, rent or subscriptions. If a month is too short, the last day is used, so a payment on the 31st is not skipped.
- **One time:** choose a single date for a reservation, an appointment or a deadline.
- **Coming up:** see what is waiting on the Home screen, soonest first.
- **Reminder time:** set the time of the notification with a scrolling time wheel.

### Habits

- **Two-step creation:** name, priority, times per day and start date first, then the schedule and reminder.
- **Flexible schedules:** every day, weekdays or only the days you choose.
- **Daily counter:** goals from 1 to 99 times a day, for example 10 glasses of water. Each tap adds one, and the minus button takes one back.
- **Priorities:** low, medium or high. Important habits are listed first, and finished ones move to the bottom.
- **Edit and delete:** swipe left or use the menu. A deleted habit can be restored with Undo.

### Friends

- **Friend search:** find people by name, @nickname or email address.
- **Duo streaks:** invite a friend to share a weekly habit. The streak grows on the days you both complete it.
- **Invite link:** share a message with friends who do not have an account yet.
- **Avatars:** build an animated character that your duo friends can see.

### Progress

- **Home:** week strip, daily progress ring and a quote of the day from a web API.
- **Calendar:** month view of fully and partly completed days.
- **Progress:** weekly completion rate, bar chart, current streak and best streak.

### Reminders

- Local notifications at the time you choose for each habit, payment or date.
- Optional weekly summary on Sundays at 8 PM.
- Reminder settings and a test notification in Settings.

### Account

- Sign-up and login with email and password, or with Google.
- Email verification, password reset and password change.
- **Delete account:** permanently removes your account and its data from the cloud and from the phone, after asking for your password or Google account again. Friends keep their own habits, but shared streaks end.

### Design and ease of use

- **First-use guide:** three short steps with a practice habit. You can open it again under **Settings > How hobit works**.
- **Dark mode:** choose System, Light or Dark in Settings.
- Animated intro, completion animations and confetti when the day is complete.
- Portrait and landscape layouts.
- Animations are reduced when Reduce Motion is on in the iPhone settings.

## Technology

| Technology | Used for |
| --- | --- |
| Flutter and Dart | Application framework and language |
| Provider and ChangeNotifier | State management |
| SQLite (`sqflite`) | Local storage and offline use |
| Firebase Authentication | Email/password and Google accounts |
| Cloud Firestore | Cloud sync, friend search and duo streaks |
| `flutter_local_notifications` | Scheduled reminders |
| `http` and the [DummyJSON](https://dummyjson.com) API | Quote of the day |
| `share_plus` | Sharing the invite message |

## Architecture

hobit follows the **Model-View-ViewModel (MVVM)** pattern.

```mermaid
flowchart TD
    V[Views: screens and widgets] -->|user actions| VM[ViewModels: ChangeNotifier]
    VM -->|state changes| V
    VM --> R[Repositories]
    VM --> Q[QuoteService: web API]
    R --> L[(SQLite on the phone)]
    R --> F[(Cloud Firestore)]
    R --> N[NotificationService]
```

- **Views** show the state and pass on user actions.
- **ViewModels** hold screen state, validation, loading and error messages.
- **Repositories** coordinate local storage, the cloud and notifications.

**Offline first:** habits and completions are saved to SQLite first and marked as waiting for sync. They are then sent to Firestore. When you log in or tap **Sync now**, cloud records are merged and the most recent change wins. Friend search and invitations need a connection.

```
hobit_app/
├── lib/
│   ├── core/          theme, colours, dates, statistics, password rules
│   ├── models/        Habit, Completion, Buddy, Friend, Avatar, Quote, AppUser
│   ├── data/
│   │   ├── local/         SQLite database
│   │   ├── remote/        Firestore services
│   │   └── repositories/  auth, account deletion, habits, duo streaks, avatar, settings
│   ├── services/      notifications, quote of the day
│   ├── viewmodels/    screen state and logic
│   └── views/         screens and widgets
├── test/              unit and widget tests
└── firestore.rules    Firestore security rules
```

## Data model

| Entity | Stored in | Main contents |
| --- | --- | --- |
| Habit | SQLite, `users/{uid}/habits` | Title, priority, daily goal, schedule, reminder, start date |
| Completion | SQLite, `users/{uid}/completions` | Habit, date and number of times done |
| User | `users/{uid}` | Email, display name and avatar |
| Public profile | `profiles/{uid}`, `nicknames/{nickname}` | Name and unique nickname, without the email address |
| Email lookup | `userLookup/{email}` | Lets a signed-in user find a friend by email address |
| Duo streak | `buddies/{buddyId}` | Two members, shared habit, status and daily check-ins |
| Settings | SQLite | Reminder preferences, appearance and last sync time |

The [security rules](hobit_app/firestore.rules) let each user read and change only their own habits and completions. A duo streak is open only to its two members.

## Getting started

hobit is developed for and tested on **iPhone** (iOS 15 or later). The repository also contains an Android project, but the current version has not been verified on Android.

You need a Mac with Xcode and a Flutter version that includes Dart 3.13.5 or later.

1. Clone the repository and install the packages:

   ```bash
   git clone https://github.com/ranagrgn/hobit.git
   cd hobit/hobit_app
   flutter pub get
   ```

2. Open `ios/Runner.xcworkspace` in Xcode. Under **Runner > Signing & Capabilities**, choose your own team. If Xcode does not accept the bundle identifier, enter a unique one. Google sign-in then works only after that identifier is registered in the Firebase project. Email login is not affected.

3. Connect your iPhone and start the app:

   ```bash
   flutter run --release
   ```

The Firebase configuration is already in the repository. To use your own Firebase project, run `flutterfire configure`, turn on Email/Password and Google sign-in, create a Firestore database and publish `firestore.rules`.

## Tests

The tests cover schedules, streaks, counters, reminders, friend search, avatars, account screens, account deletion, dark mode, the first-use guide and layouts. Run them in the `hobit_app` folder:

```bash
flutter test
flutter analyze
```

## Design and documents

- [Wireframes and mockups in Figma](https://www.figma.com/design/kRzndoG4m3cEAJG7Kzudgz/Untitled?node-id=0-1&p=f&t=PKOoVD4r48VvKteB-0)
- [Interactive prototype in Figma](https://www.figma.com/proto/kRzndoG4m3cEAJG7Kzudgz/Untitled?node-id=2-752&p=f&t=PKOoVD4r48VvKteB-0&scaling=min-zoom&content-scaling=fixed&page-id=0%3A1&starting-point-node-id=2%3A752&show-proto-sidebar=1)
- [Architecture and protocols](Hobit_Architecture_and_Protocols.pdf)
- [Design justification](Design_Justification.pdf)
- [User flow](hobit_User_Flow.pdf)

These show the original design. The colours and some screens changed during development.

## Team

| Member | Main responsibilities |
| --- | --- |
| Rana Girgin | Flutter interface, navigation, forms, calendar and statistics |
| Leyla Gülnur Gür | Data models, local database, Firebase authentication, Firestore synchronization and iOS integration |
| Duygu Eroğlu | Habit completion logic, notification scheduling, notification permissions and reminder settings |

## License

This project was developed for academic purposes as part of the MTM4681 Mobile Programming course.
