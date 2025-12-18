gpa_mobile_app
===============

GPA Mobile App — a Flutter application to compute GPA/CGPA, predict required GPA or CGPA, and simulate grade combinations.

Features
- Manual GPA calculation per semester
- CGPA calculation (quick mode by semester GPA + CU, and detailed per-course mode)
- Predict how an upcoming semester affects CGPA
- Simulate grade combinations to reach a target semester GPA
- Save/load semester data (vault) — requires authentication

Quick start

Prerequisites
- Flutter SDK (stable)
- Android Studio / Xcode if targeting device builds

Run locally
```bash
flutter pub get
flutter analyze
flutter run
```

Project structure (important files)
- `lib/main.dart` — app entry and route map
- `lib/screens/` — UI screens (gpa_screen.dart, cgpa_screen.dart, cgpa_prediction_screen.dart, simulate_screen.dart, selection_screen.dart, etc.)
- `lib/calculators/` — business logic for GPA/CGPA/simulation
- `lib/providers/` — state providers (authentication)
- `lib/services/` — persistence and vault logic

Notes
- Vault operations require login; when an unauthenticated user taps "Load from vault" the app will prompt to login and optionally redirect to the login screen.
- The app uses `SystemNavigator.pop()` for "Exit" actions to close the app on supported platforms.

Testing & formatting
- Run `flutter analyze` to check for analyzer issues.
- Format code with:
```bash
dart format .
```

Routes
- `/` — landing
- `/select` — selection screen
- `/gpa` — manual GPA
- `/predict_gpa` — predict GPA
- `/cgpa` — CGPA tools
- `/cgpa_predict` — predict CGPA
- `/simulate` — simulator
- `/history` — saved semesters
- `/login` — login/register

Contributing
See CONTRIBUTING.md for guidelines.

Contact
Denis Junior — denisjunior3743@gmail.com

Add a LICENSE file if you intend to open-source this project.
