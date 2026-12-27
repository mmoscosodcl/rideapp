# rideapp

Cross-platform Flutter application built with **Clean Architecture**, **BLoC**, **GoRouter**, **i18n (`en` / `es`)**, and **Firebase** (`rideapp-mmoscoso`).

## Firebase Backend

| Setting | Value |
| --- | --- |
| **Firebase Project** | `rideapp` (`rideapp-mmoscoso`) |
| **Authentication Providers** | Email/Password, Google Sign-In, Anonymous |
| **Database** | Cloud Firestore — `(default)` Standard edition (`us-central1`, offline persistence enabled) |
| **Security Rules** | [`firestore.rules`](firestore.rules) (owner-only PII protection on `users/{uid}`, zero-hard-delete, server-managed social counters, default-deny) |

## Architecture (Clean Architecture + Feature-First)

```text
lib/
├── core/
│   ├── constants/         # Shared constants (supported locales, currencies, Hive boxes)
│   ├── errors/            # Domain failure classes
│   ├── l10n/              # Typed ARB localization (app_en.arb, app_es.arb)
│   ├── presentation/      # 5-tab Material 3 AppShell
│   ├── router/            # GoRouter declarative routes & AuthBloc redirect guards
│   └── theme/             # Material 3 light/dark themes
├── features/
│   └── auth/              # Sprint 1: Domain / Data / Presentation (AuthBloc, LocaleCubit, AuthScreen, ProfileScreen)
├── firebase_options.dart
└── main.dart
```

## Running Locally & Testing

```bash
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run
```

Deploy Firestore rules/indexes or Auth config via Firebase CLI:

```bash
npx -y firebase-tools@latest deploy --only firestore:rules
npx -y firebase-tools@latest deploy --only auth
```

## Sprint Progress & Happy-Path Screenshots

### Sprint 1 — Core Foundation, BLoC, GoRouter, Auth & Localization (`en`/`es`)
- Clean Architecture refactor replacing legacy prototype screens with the 5-tab Blueprint shell (`Workspaces`, `Notes`, `Budgets`, `Scores`, `Profile`).
- `AuthBloc` + `FirebaseAuthRepository` + `LocaleCubit` (Hive + Firestore `users/{uid}.preferences` sync).
- Hardened Blueprint `users/{uid}` schema (`uid`, `email`, `displayName`, `photoUrl`, `fcmTokens`, `preferences`, `followingCount`, `followersCount`, timestamps) deployed to `firestore.rules`.
- **Verification:** `flutter analyze` (0 issues), `flutter test` (12/12 unit, BLoC, and widget tests passed), live Android emulator (`Pixel_10`) happy path verified.

| 1. Auth Screen (`EN`) | 2. Blueprint Shell (`/workspaces`) | 3. Profile (`EN` + Firestore Sync) | 4. Preferences (`ES` Saved to Firestore) |
| :---: | :---: | :---: | :---: |
| <img src="docs/sprint-01/01_auth_en.png" alt="Auth Screen EN" width="210" /> | <img src="docs/sprint-01/02_signed_in_shell.png" alt="Workspaces Shell" width="210" /> | <img src="docs/sprint-01/03_profile_preferences_en.png" alt="Profile EN" width="210" /> | <img src="docs/sprint-01/04_profile_preferences_es.png" alt="Preferences ES" width="210" /> |

### Initial Firebase Bootstrap Verification (`docs/`)

| Auth Screen | Create Account | Signed-In Home | Firestore Profile | Sign In |
| :---: | :---: | :---: | :---: | :---: |
| <img src="docs/01_auth_sign_in.png" alt="Auth Screen" width="170" /> | <img src="docs/02_auth_register.png" alt="Create Account" width="170" /> | <img src="docs/03_home_signed_in.png" alt="Home Screen" width="170" /> | <img src="docs/04_profile_firestore.png" alt="Firestore Profile" width="170" /> | <img src="docs/05_auth_sign_in_happy_path.png" alt="Sign In Happy Path" width="170" /> |

## App Structure Mindmap

```mermaid
mindmap
  root((rideapp))
    A[Profile]
      A1[Personal information]
      A2[App's settings]
    B[Home]
      B1[KPI]
      B2[Relevant activities]
      B3[News]
      B4[Friends]
    C[Route]
      B1[My Routes]
      B2[Shared]
      B3[Public Routes]
```

## Diagrama de Entidad Relación

```mermaid
erDiagram
    DRIVER ||--o{ ROUTE : places
    DRIVER {
        string name
        string driverNumber
        string email
    }
    ROUTE ||--|{ ITEM : contains
    ROUTE {
        int routeNumber
        string name
    }
    ITEM {
        string code
        int quantity
        int score
    }
    TYPE ||--|{ ROUTE : define
    TYPE {
        int typeNumber
        type name
    }
```
