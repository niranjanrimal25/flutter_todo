# Niranjan Todo

A beautiful todo app with reminders, alarms and a timer, built with Flutter.

## Features

- ✅ Create, edit, delete, and complete tasks
- 🖼️ Optional task image attachments from the camera or gallery, with preview, replace, remove, and persistent local storage
- ☑️ Subtasks / checklists with add, edit, delete, completion toggles, and progress tracking
- 🎵 Built-in and custom alarm tones with five-second previews and persistent device-file imports
- 🚀 Native `flutter_native_splash` launch screen followed by a short, static branded hand-off while local data loads
- 🎨 Branded launcher icon setup for Android adaptive icons and iOS using `flutter_launcher_icons`
- ✅ Reusable in-app SnackBar confirmations for task, alarm, and timer actions
- 🔔 **Recurring task reminders** — optional per-task ON/OFF reminders every 1–24 hours, with due-time anchoring, stable notification IDs, reboot/process-death recovery, and notification deep links back to the task
- ⏰ **Alarm section** — set one-time, everyday, or custom day-wise alarms with labels and bundled/custom tones; they **ring exactly on time** — looping sound + continuous vibration from a foreground service, full-screen alert over the lock screen, Stop/Snooze on the notification and the ring screen — even when the app is killed or the phone was rebooted (alarms reschedule automatically at boot)
- ⏱️ **Timer section** — countdown timer with presets (up to 2 hours) plus a **custom hours/minutes** option; a **live countdown stays in the notification** when the app is closed, and it **rings** the same way as an alarm when finished
- 📅 **Nepali (Bikram Sambat) calendar** — pick due dates with the Nepali date picker
- 🇳🇵 Nepali dates shown in Devanagari digits and month names
- 🏷️ Priorities (Low / Medium / High), categories, and search
- 🔎 Filter tasks: All / Today / Completed / Pending
- 🧩 Kanban board with To Do / In Progress / Done columns and native long-press drag-and-drop
- 🌱 Habits section with streaks, 14-day heatmaps, monthly history, and daily reminders
- 🌙 Quiet Hours for repeating task reminders, including midnight-crossing windows
- 🎙️ Private in-app voice commands with live transcript, rule-based parsing, and review-before-save for tasks and habits
- 🎙️ Android 2x1 “Voice Add” home-screen widget that opens directly into listening mode
- 🌙 Light & dark themes (dark mode covers cards, chips, dialogs, pickers, and system surfaces)
- 🖤 Classic paper-and-ink design system: warm paper background, white surfaces, 1px hairlines instead of drop shadows, one muted slate accent
- 🔔 Alarms & timer ring a custom alarm tone even when the app is closed
- 💾 Local persistence with SQLite (`sqflite`)
- ☁️ Optional private Firebase sync between Android and iPhone using the same account

## Getting Started

```bash
flutter pub get
flutter run
```

Run the tests:

```bash
flutter test
```

### If `flutter run` fails in `:alarm:compileDebugKotlin`

Expect errors like `Unresolved reference 'AlarmStorage'` /
`'WarningNotificationState'` inside `alarm-5.15.0`. That is a bad combination of
plugin version and toolchain, not the app code:

- `pubspec.yaml` pins `alarm: 5.12.0` on purpose. It is the version this
  `pubspec.lock` was generated with. Do not widen it to `^5.11.0` unless you are
  ready to rebuild the Android toolchain (see below).
- If the pub cache still holds a half-built copy, clear it once:

  ```bash
  cd android && ./gradlew --stop && cd ..
  flutter clean
  rm -rf ~/.pub-cache/hosted/pub.dev/alarm-5.15.0
  flutter pub get
  flutter run
  ```

- Widening to `^5.11.0` again only works after the toolchain is aligned with
  what the plugin's own `android/build.gradle` expects (AGP 8.7 / Kotlin 2.2):
  lower `com.android.application` to `8.9.x` and `org.jetbrains.kotlin.android`
  to `2.2.20` in `android/settings.gradle.kts` (and Gradle to 8.x in
  `android/gradle/wrapper/gradle-wrapper.properties`), or move the whole project
  to AGP 9 built-in Kotlin and drop the explicit Kotlin plugin.

## Project structure

- `lib/models/` — `todo.dart`, `subtask.dart`, `habit.dart`, `habit_log.dart`, and `alarm.dart` with SQLite (de)serialization
- `lib/providers/` — `TodoProvider`, `HabitProvider`, `AlarmProvider`, `ThemeProvider`
- `lib/screens/` — `main_shell.dart` (bottom nav), `home_screen.dart`, `habits_screen.dart`, `voice_input_screen.dart`, `voice_review_screen.dart`, `add_edit_todo_screen.dart`, `alarm_timer_screen.dart`
- `lib/services/` — `storage_service.dart` (sqflite), `firebase_sync_service.dart`, `voice_command_parser.dart`, `image_storage_service.dart`, `notification_service.dart`
- `lib/widgets/` — todo cards, Kanban view, Nepali calendar widget, Nepali date picker dialog, empty state
- `lib/utils/` — theme and shared constants

## Design system & performance

### Colour and layout
![Design system](docs/design-system.png)

`lib/utils/constants.dart` holds every colour; `lib/utils/theme.dart` turns
them into two cached `ThemeData` objects (light and dark). The palette is
intentionally small:

| Token | Light | Dark | Used for |
| --- | --- | --- | --- |
| `background` | `#F6F5F1` | `#121213` | app canvas |
| `cardWhite` | `#FFFFFF` | `#1B1B1D` | cards, sheets, dialogs |
| `border` | `#E5E2DA` | `#2C2C2F` | 1px hairlines |
| `textDark` | `#1B1B1A` | `#F3F2EF` | primary text |
| `textGrey` | `#6A6A66` | `#9C9B96` | secondary text |
| `primary` | `#3D4A57` | light slate | accent / selection / FAB |
| `success` / `warning` / `danger` | muted green / amber / brick | | meaning only |

Rules that keep it minimal: structure comes from spacing and hairlines, cards
are flat (`elevation: 0` + 1px border), one accent carries interaction, and
colour is only used semantically (priority, overdue, success, danger).

### Why the app used to feel laggy
The stutter was not one bug — it was a pile of small, compounding costs on the
UI thread:

1. **Everything was built at startup.** `IndexedStack` builds *all* children,
   so the first frame constructed the Tasks, Alarm/Timer and Habits screens
   together with their controllers, timers and lists. Tabs are now built on
   first visit and kept alive afterwards.
2. **An 850 ms artificial splash delay**, with three repeating animation
   controllers and two full-screen opacity layers, ran even when the local
   SQLite read finished in a few milliseconds. The splash is now static, has a
   240 ms minimum, and fades out in 220 ms.
3. **Fonts were downloaded at runtime.** `google_fonts` laid out text with a
   fallback, fetched Poppins, then re-laid-out every visible string (a visible
   hitch on first launch, and again offline). The app now uses the system UI
   font — instantly available and sharper at small sizes.
4. **The theme was rebuilt on every notify.** `AppTheme.lightTheme` was a
   getter that re-created the whole `ThemeData`, re-ran Google Fonts lookups
   and invalidated inherited theme lookups for the tree. Both themes are now
   built once as static finals.
5. **Whole-list cross-fades.** The task list sat inside an `AnimatedSwitcher`
   keyed by the active filter, so every filter/search change rebuilt and
   rasterised every visible card. Rows are now plain, lazily built and wrapped
   in a `RepaintBoundary`.
6. **Per-card shadows and per-frame animations.** Elevated cards with blurred
   shadows are expensive to raster on scrolling; nine `AnimatedContainer`s in
   the voice meter each started their own implicit animation every frame. Cards
   are flat now, and the voice meter is a single `CustomPaint`.
7. **Coarse rebuild scopes.** Screens watched whole providers, so any change
   rebuilt every row. `Selector` now scopes rebuilds to the rows that changed,
   and habit day lookups use a pre-computed set instead of re-scanning logs.
8. **Ripple shader compilation.** `InkSparkle` compiles a fragment shader on
   the first tap; the theme uses the plain ink ripple instead.

### If it still feels slow on your device
- Always judge smoothness on a **release build**:
  `flutter build apk --release` (debug builds run uncompiled Dart and are
  expected to jank).
- Profile with `flutter run --profile` and DevTools → *Performance*; the frame
  chart should stay under the 16 ms budget (8 ms for 120 Hz displays).
- On a few older Android GPUs the Impeller renderer can be slower than Skia.
  A/B test it with `flutter run --profile --no-enable-impeller` before
  changing anything in code.

## Notes

- Notifications are scheduled for the `Asia/Kathmandu` timezone.
- Image attachments are copied from `image_picker`'s temporary cache into the
  app's documents directory (`todo_images/`). The todo stores that stable
  `imagePath` reference; replacing, removing, or deleting a task cleans up
  app-owned old files without deleting originals from the user's gallery.
- Subtasks are stored as JSON in the todo row so existing installations can
  migrate in place. A task card shows checklist progress, while the add/edit
  screen provides add, edit, delete, and completion controls.
- Habits are intentionally separate from tasks and alarms. SQLite schema
  version 12 adds the richer reminder window fields while preserving older
  habit reminder data. The Habits tab provides quick today toggles, a 14-day
  heatmap, current and longest streaks, all-time completion totals, and a full
  tappable `table_calendar` month grid. Marking a day is optimistic for an
  instant UI update and rolls back if the local write fails.
- Habit reminders can repeat every 1–24 hours between a start and end time.
  They use repeating OS notification schedules, survive app close/reboot, and
  continue after a habit is marked done (appropriate for repeatable habits such
  as drinking water). Quiet Hours is applied to blocked times using the same
  push-at-window-end behavior as task reminders. Reminders are local to each
  device and do not require cloud sync.
- Quiet Hours is a global local setting for repeating task reminders only. It
  defaults to 10:00 PM–7:00 AM when enabled, correctly handles windows that
  cross midnight, and uses the selected push-at-end behavior: a blocked
  two-hour occurrence is moved to the quiet-hours end before the next interval
  is calculated. Explicit alarms and timers never pass through this filter.
- Voice commands use the on-device `speech_to_text` package. The mic screen
  shows a live transcript and a waveform, then opens a review form before any
  task or habit is saved. The parser recognizes task/habit/reminder prefixes,
  today/tomorrow/weekday/month dates, times, priorities, categories, simple
  descriptions, intervals, and comma/and-separated subtasks. Android and iOS
  microphone/speech permissions are declared in their platform manifests.
  The Voice Add screen also contains an editable command field, so Android
  Gboard or iPhone Dictation can be used by tapping the keyboard microphone;
  the same Review command parser handles that text. A normal “Hey Google, open
  NS TODO” launch is indistinguishable from a regular launcher tap to Flutter,
  so the app cannot safely auto-start the mic for that phrase; use the Home
  microphone button or Voice Add widget for the explicit flow.
- Voice recognition prefers online platform recognition (`onDevice: false`)
  for better command vocabulary accuracy and retries on-device if recognition
  fails. The speech plugin does not expose Android `EXTRA_BIASING_STRINGS`, so
  the app uses local fuzzy command matching (including common “tox” → “task”
  errors) as the privacy-safe safety net instead of a cloud NLP service. The
  voice screen shows the active locale and lets the user choose another
  installed locale.
- The Android `Voice Add` home-screen widget uses the native AppWidget system
  through `home_widget`. It is a 2x1 widget with light/dark resources and a
  `todo_app://voice` launch URI. Add it after installing by long-pressing the
  Android launcher home screen, choosing **Widgets**, finding **NS TODO**, and
  dragging **Voice Add** onto the home screen. Tapping it opens the voice
  screen and starts listening after the microphone permission is granted.
- The Home app-bar view button opens the List / Kanban selector. Kanban uses
  Flutter's native `LongPressDraggable` and `DragTarget` widgets,
  so it does not add a board package or a second ordering system. Columns group
  by `TodoStatus` while each column keeps the existing priority/newest order;
  List view continues to use priority sorting independently. Dropping a task
  into Done sets the existing `isCompleted` flag, and moving it back to To Do
  or In Progress clears that flag. Each drop is written to SQLite immediately.
- `Todo.status` is intentionally separate from `isCompleted`: In Progress is
  useful for active work, while the legacy boolean remains available to the
  existing filters and reminder code. SQLite schema version 9 adds the
  `status` column, version 10 adds stable sync identity/timestamps, and
  version 12 adds the habit reminder window fields. During migration, existing
  rows with `isCompleted = 1` become Done and all other rows become To Do; no
  saved tasks are discarded.
- Firebase sync is optional and keeps SQLite as the offline-first source for
  the UI. To enable private Android/iPhone sync, create a Firebase project,
  add the Android package `com.example.todo_app` and the iOS bundle id
  `com.example.todoApp`, enable Email/Password Authentication, and run:

  ```bash
  dart pub global activate flutterfire_cli
  flutterfire configure
  flutter pub get
  ```

  The Firebase native configuration files are project-specific and should not
  be copied from another project. After selecting the Firebase project in the
  Firebase CLI, deploy the included rules with
  `firebase deploy --only firestore:rules`, or paste `firestore.rules` into the
  Firestore Rules editor. On both phones,
  tap the cloud button in Home and sign in with the same email/password. New
  and edited tasks sync automatically, existing sessions sync on startup, and
  open apps receive remote task changes in real time. Cloud writes use a
  per-task `syncId` and last-updated timestamp, so local SQLite ids never
  collide between devices.
- The cloud sync intentionally shares task fields, priorities, due dates,
  status, completion, reminders, categories, and subtasks. Image attachments
  and imported custom reminder-tone files remain device-local because their
  filesystem paths are not valid on the other phone; built-in reminder tones
  do sync. Firebase Storage can be added later if cross-device attachments
  are needed.
- `flutter_native_splash` is configured in `pubspec.yaml` with the branded
  purple background and logo. If native files need to be regenerated after a
  splash configuration change, run:

  ```bash
  dart run flutter_native_splash:create
  ```

  Flutter then shows the existing animated branded loading screen while both
  SQLite todos and alarms load, with a short minimum display time for a smooth
  transition into the task list.
- `flutter_launcher_icons` is configured to generate the branded launcher icon
  for Android and iOS. It reuses the existing checklist mark in two prepared
  1024x1024 PNGs: `assets/images/app_icon.png` is the opaque iOS/fallback
  source, and `assets/images/app_icon_foreground.png` is the transparent
  adaptive foreground (also used for Android 13+ themed monochrome icons).
  Regenerate after `flutter pub get` with:

  ```bash
  dart run flutter_launcher_icons
  ```

  For a future logo upload, provide an sRGB PNG at 1024x1024 pixels. Keep an
  iOS source opaque and full-bleed because Apple applies its own rounded mask.
  For Android adaptive icons, provide a transparent 1024x1024 foreground and
  keep important artwork inside the central 66x66 dp safe zone of Android's
  108x108 dp adaptive canvas (roughly a 626px diameter centered area); leave
  the outer area transparent and use a separate solid background color or
  layer. Avoid text and fine details near the edge because launchers apply
  different masks and scaling.
- Runtime alternate launcher-icon switching is intentionally not enabled yet.
  iOS requires `setAlternateIconName` plus alternate `AppIcon` asset
  definitions, while Android requires multiple disabled/enabled
  `activity-alias` launcher entries and native component toggling. The app
  currently has one reliable cross-platform default rather than exposing a
  Settings control that would work on only one platform or risk duplicate
  launcher entries. Alternate static icon sources can be added later without
  changing the primary app icon configuration.
- Camera access is requested only when Capture from camera is selected. iOS
  requests Photos access (including limited-library access) for the gallery;
  Android uses its system Photo Picker for gallery selection and does not ask
  for broad storage access. Camera and photo usage descriptions are declared
  in the platform manifests.
- A task's nullable `reminderTime` is its Reminder ON/OFF state. While it is
  on, `reminderIntervalHours` controls a one-to-24-hour cadence and
  `reminderTone` controls the alarm sound. If the task has a due date and time,
  that is the first cadence anchor; otherwise the reminder start time is used.
  Editing the task re-arms the schedule, while completing, deleting, or
  turning the toggle off cancels it.
- Alarms store `AlarmRepeat.once`, `AlarmRepeat.everyday`, or
  `AlarmRepeat.custom` plus ISO weekdays (Monday = 1 through Sunday = 7).
  Repeating alarms are re-scheduled from the ring screen and repaired from
  SQLite at app startup; one-time alarms persist their next occurrence and
  are consumed after they ring.
- Alarm tones are previewed with `audioplayers`. Built-in choices include
  Classic Beep, Chime, Siren, Bell, Digital, and Pulse; imported audio files
  are copied to the app's documents directory by `ToneStorageService`. The
  alarm stores the resulting path, so the alarm plugin can play a custom tone
  from native code even when Flutter is not running. File/document pickers use
  user-selected file access and do not require broad storage permission; the
  audio file itself is validated and copied into app storage.
- `AppFeedback` is the shared short-lived in-app SnackBar helper. CRUD and
  timer messages use it; these confirmations are deliberately not system
  notifications.
- **Android recurring reminders use the same `alarm` plugin path as alarms.**
  Each task reminder is an `AlarmSettings` entry backed by the plugin's exact
  `AlarmManager` schedule and foreground service, with the same bundled
  looping ringtone, repeating vibration, full-screen intent, Stop button, and
  Snooze button. The plugin owns the native schedule, so it continues through
  Flutter process death and restores pending schedules after boot. A native
  recurrence companion arms the next per-task occurrence through the plugin
  without waiting for Dart, while the Flutter ring screen also validates the
  task before re-arming after Stop. If exact-alarm special access is denied,
  the plugin falls back to its allow-while-idle inexact path.
- This is intentionally not a basic `flutter_local_notifications` call: that
  API is still used for soft reminders and the timer chronometer, but task
  reminders go through `AlarmRingScheduler` so they do not auto-dismiss or
  fall back to the short notification ping. A server/OS scheduler would still
  be needed to recover a future recurrence after a user stops an alarm from a
  native notification action without reopening the app.
- **iOS limitation:** the same alarm plugin can provide the ringing behavior
  while iOS allows the app/background audio session to run, but iOS cannot
  guarantee arbitrary code or indefinite alarm audio after the app is force
  terminated. The plugin's warning/notification behavior is therefore the
  platform-correct fallback on iOS.
- Android requires **POST_NOTIFICATIONS** (Android 13+) and
  **SCHEDULE_EXACT_ALARM / Alarms & reminders** access for the precise chain.
  The app requests notification/exact-alarm access at startup. When a user
  enables a recurring reminder it also offers Android's battery-optimization
  exemption prompt; the Alarm tab provides a way to revisit exact-alarm and
  Doze access later. OEM auto-start/battery controls may still need manual
  whitelisting.
- Recurring task alarms use the stable `600000 + taskId` namespace, separate
  from regular alarm IDs, the timer alarm, and legacy notification ranges.
  Tapping the full-screen task reminder opens the task's edit/details screen,
  including from a cold start.
- Alarms/timers use the [`alarm`](https://pub.dev/packages/alarm) plugin
  (AlarmManager + a foreground service). Exact firing requires the user to
  grant **"Alarms & reminders"** access on Android 12+; the Alarm tab shows
  the status with a Grant button. For maximum reliability, also exempt the
  app from **battery optimization** (Doze) — the Alarm tab offers that too.
- Full-screen alerts over the lock screen are granted automatically on
  Android 14+ when the app has exact-alarm access.
- **iOS limitations:** iOS does not allow apps to run arbitrary code or loop
  audio in the background. Alarms on iOS are delivered as local
  notifications (background fetch may re-check pending alarms, and audio
  background mode is enabled), but there is no guaranteed-to-the-second
  delivery, no looping ring, and no lock-screen takeover like Android. This
  is a platform constraint, not an app bug.
- Some OEMs (Xiaomi, Oppo, Samsung, …) aggressively kill background apps —
  see [dontkillmyapp.com](https://dontkillmyapp.com/) for how to whitelist
  the app (Auto-start / battery exemption).
