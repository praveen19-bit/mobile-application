# Used Craft Track

An offline-first Flutter mobile application (with Web fallback) for tracking used/leftover craft supplies, material conditions, storage locations, stock levels, craft projects, and usage history.

## Features

- **Home Studio Dashboard** — Overview of total stash items, total units, estimated value, active & completed projects, low-stock alerts with one-tap restock, category breakdown bars, and recent activity.
- **Inventory & Stash Management** — Full CRUD for craft supplies with category, quantity, unit, condition (`New`, `Like New`, `Good`, `Fair`, `Leftover`), storage location, source, unit value, low-stock threshold, search, filtering, sorting, and quick `-` / `+` stock steppers.
- **Projects & Material Linking** — Track `Planned`, `In Progress`, and `Completed` craft projects; link stash items to projects with transactional stock deduction and one-tap return-to-stock.
- **Activity Ledger** — Immutable chronological audit log recording every add, use, restock, adjustment, and removal with signed quantity deltas.
- **Settings & Categories** — Light / Dark / System theme persistence, custom category creation/deletion, JSON snapshot export (copy to clipboard), sample data seeding, and full reset.

## Technology Stack

- **Flutter** (`>=3.47.0`) / **Dart** (`>=3.14.3`)
- **UI:** `material_ui: ^1.14.0` (Material 3, warm terracotta & sage palette)
- **State Management:** `provider: ^6.1.6` (`ChangeNotifier`)
- **Local Database (Android/iOS/Desktop):** `sqflite: ^2.4.8` + `path: ^1.9.1` (`used_craft_track.db`, 5 normalized tables with foreign keys & indexes)
- **Web Fallback & Preferences:** `shared_preferences: ^2.5.3`

## Database Schema (`used_craft_track.db`)

- `categories` — Item categories with icon key and color
- `craft_items` — Used craft supplies with stock, condition, location, source, value, and low-stock threshold
- `projects` — Upcycling / craft projects with status and optional due date
- `project_materials` — Join table linking items used in each project
- `usage_logs` — Immutable movement ledger preserving denormalized item/project names

## Project Structure

```text
.
├── Source-Code/
│   ├── lib/
│   │   ├── app.dart                 # Root MaterialApp & 4-tab NavigationBar shell
│   │   ├── main.dart                # Application entry point
│   │   ├── core/                    # Constants, enums, formatters
│   │   ├── theme/                   # Material 3 light & dark themes
│   │   ├── models/                  # Category, Item, Project, Link, Log, Stats
│   │   ├── services/                # SQLite DB helper, repositories & seed data
│   │   ├── providers/               # CraftProvider state & filters
│   │   ├── widgets/                 # Reusable badges, cards, sheets, dialogs
│   │   └── screens/                 # Dashboard, Inventory, Detail, Projects, Activity, Settings
│   ├── test/                        # Widget & repository unit tests
│   ├── android/                     # Android configuration (com.example.used_craft_track)
│   ├── web/                         # Web configuration & manifest
│   └── pubspec.yaml
├── assets/
├── apk/
└── setup/
```

## Getting Started

Run all Flutter commands from inside `Source-Code/`:

```powershell
cd Source-Code
flutter pub get
flutter run                             # Android device or emulator
flutter run -d chrome --web-port=8080   # Web (uses SharedPreferences fallback)
```

### Run Analysis & Tests

```powershell
cd Source-Code
flutter analyze
flutter test
```

### Build Release APK

```powershell
cd Source-Code
flutter build apk --release
```
