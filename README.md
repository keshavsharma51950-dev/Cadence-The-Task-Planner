# Cadence — Flutter Task Planner with Gemini AI

An adaptive Material 3 task planner built purely in **Flutter & Dart**, using the official [`google_generative_ai`](https://pub.dev/packages/google_generative_ai) package from pub.dev for direct Gemini AI task suggestions, step-by-step task breakdowns, and daily time-block scheduling.

## Features

- **Adaptive Material 3 Layout**: `NavigationRail` on tablet/desktop (`>= 960px`) with a side-by-side AI Planner panel (`>= 1200px`), and `NavigationBar` + bottom sheets on mobile.
- **Task Management**: Quick-add bar, full task editor modal (`TaskEditorSheet`), subtasks checklist, 7-day horizontal `DateStrip`, live search, project & priority filters, and Light/Dark Material 3 themes.
- **Local Persistence**: Tasks and theme preference persist across restarts via `shared_preferences`.
- **Gemini AI Suggestions (`google_generative_ai`)**:
  - **Suggest tasks**: Generates 3–4 non-duplicate tasks tailored to your open list, energy cadence (`Deep focus`, `Steady`, `Light`), and optional focus goal using structured JSON (`responseSchema`).
  - **Break down task**: Decomposes any open task into 3–5 concrete checklist steps with minute estimates.
  - **Schedule day**: Assigns non-overlapping 24-hour time blocks to your open tasks and applies them in one tap.

## Project Structure

```text
├── pubspec.yaml                              # Flutter & pub.dev dependencies
├── analysis_options.yaml                     # Dart/Flutter lint configuration
├── lib/
│   ├── main.dart                             # MaterialApp & Light/Dark Material 3 themes
│   ├── models/
│   │   └── task.dart                         # PlannerTask, SubTask, AISuggestionItem, DailySchedulePlan
│   ├── services/
│   │   └── gemini_planner_service.dart       # Direct google_generative_ai client & JSON schemas
│   ├── state/
│   │   └── planner_controller.dart           # ChangeNotifier state & SharedPreferences persistence
│   ├── screens/
│   │   └── planner_home_screen.dart          # Responsive Material 3 home & navigation
│   └── widgets/
│       ├── ai_suggestions_sheet.dart         # AI Planner panel (suggestions & day scheduling)
│       ├── date_strip.dart                   # 7-day horizontal date selector
│       ├── task_editor_sheet.dart            # Modal bottom sheet task composer/editor
│       └── task_tile.dart                    # Tactile task card with subtasks & AI breakdown
├── test/
│   ├── widget_test.dart                      # App smoke test
│   └── planner_controller_test.dart          # Model serialization & controller unit tests
├── android/app/src/main/AndroidManifest.xml  # Android manifest with INTERNET permission
└── web/                                      # Flutter Web runner entry & manifest
```

## Prerequisites

- **Flutter SDK** `>= 3.27.0` (Dart SDK `>= 3.6.0 < 4.0.0`)
- A **Gemini API key** from Google AI Studio

Verify your Flutter environment:

```bash
flutter doctor
```

## Setup & Run

1. **Generate native platform runner files** (if running on Android, iOS, macOS, Linux, or Windows from a fresh checkout — this preserves `lib/`, `test/`, and `pubspec.yaml`):

   ```bash
   flutter create .
   ```

2. **Install pub.dev dependencies**:

   ```bash
   flutter pub get
   ```

3. **Run the app with your Gemini API key** via `--dart-define` (never hardcode keys in source code):

   ```bash
   flutter run --dart-define=GEMINI_API_KEY=your_gemini_api_key_here
   ```

   To target a specific device (for example Chrome, Android emulator, or iOS simulator):

   ```bash
   flutter devices
   flutter run -d chrome --dart-define=GEMINI_API_KEY=your_gemini_api_key_here
   ```

## Running Tests & Static Analysis

```bash
flutter analyze
flutter test
```

## Building for Release

- **Android APK**:

  ```bash
  flutter build apk --release --dart-define=GEMINI_API_KEY=your_gemini_api_key_here
  ```

- **iOS**:

  ```bash
  flutter build ios --release --dart-define=GEMINI_API_KEY=your_gemini_api_key_here
  ```

- **Flutter Web**:

  ```bash
  flutter build web --release --dart-define=GEMINI_API_KEY=your_gemini_api_key_here
  ```
