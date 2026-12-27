# rideapp

Cross-platform Flutter app connected to **Firebase Authentication** and **Cloud Firestore** (no Cloud Storage).

## Firebase Backend

| Setting | Value |
| --- | --- |
| **Firebase Project** | `rideapp` (`rideapp-mmoscoso`) |
| **Authentication Providers** | Email/Password, Google Sign-In, Anonymous |
| **Database** | Cloud Firestore — `(default)` Standard edition (`us-central1`) |
| **File Storage** | Disabled (not provisioned) |
| **Security Rules** | [`firestore.rules`](firestore.rules) (owner-only `users/{userId}`, auth-read/owner-write `contents/{contentId}`, default-deny) |

### Key Files
- `lib/firebase_options.dart` — FlutterFire configuration (Android, iOS, macOS, Web, Windows)
- `lib/services/auth_service.dart` — Email/Password, Google Sign-In (`google_sign_in` 7.x), and Anonymous authentication
- `lib/services/firestore_service.dart` — Type-safe `UserProfile` & `ContentDocument` models and real-time Firestore streams
- `lib/screen/auth_gate.dart` & `lib/screen/auth_screen.dart` — Auth state router and Sign In / Create Account UI
- `lib/screen/profile.dart` — Live Firestore-synced user profile with edit & sign-out controls

## Running Locally

```bash
flutter pub get
flutter run
```

Deploy Firestore rules/indexes or Auth config via Firebase CLI:

```bash
npx -y firebase-tools@latest deploy --only firestore
npx -y firebase-tools@latest deploy --only auth
```

## Email/Password Happy Path (Android Emulator Verification)

Verified end-to-end on the `Pixel_10` Android emulator against `rideapp-mmoscoso`:

1. **Auth Screen (Sign In default)** — Unauthenticated users are routed to the Email/Password screen (with Google and Guest alternatives).
2. **Create Account** — Registering with Full Name, Email, and Password creates the Firebase Auth user and writes `users/{uid}` to Cloud Firestore.
3. **Home Screen** — Successful authentication transitions directly to the Rideapp dashboard.
4. **Profile Synced with Cloud Firestore** — Opening User Profile streams live user data from `users/{uid}` (`Synced with Cloud Firestore`).
5. **Sign Out & Sign In** — Signing out returns to the Auth screen; signing back in with the registered email/password restores access to Home.

| 1. Auth Screen | 2. Create Account | 3. Signed-In Home |
| :---: | :---: | :---: |
| <img src="docs/01_auth_sign_in.png" alt="Auth Screen" width="240" /> | <img src="docs/02_auth_register.png" alt="Create Account" width="240" /> | <img src="docs/03_home_signed_in.png" alt="Home Screen" width="240" /> |

| 4. Profile (Cloud Firestore Sync) | 5. Sign In (Existing Account) |
| :---: | :---: |
| <img src="docs/04_profile_firestore.png" alt="Firestore Profile" width="240" /> | <img src="docs/05_auth_sign_in_happy_path.png" alt="Sign In Happy Path" width="240" /> |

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
